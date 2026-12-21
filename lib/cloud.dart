import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import 'alarm_store.dart';
import 'firebase_options.dart';
import 'models.dart';

/// Someone you are linked with.
class Connection {
  Connection({
    required this.id,
    required this.otherUid,
    required this.otherName,
    required this.otherEmail,
    required this.accepted,
    required this.requestedByMe,
    required this.iAllow,
    required this.theyAllow,
  });

  final String id;
  final String otherUid;
  final String otherName;
  final String otherEmail;
  final bool accepted;
  final bool requestedByMe;

  /// I let them set alarms on my phone.
  final bool iAllow;

  /// They let me set alarms on their phone.
  final bool theyAllow;
}

/// An alarm I set for someone else, with what happened to it.
class SharedAlarm {
  SharedAlarm({
    required this.alarm,
    required this.turnedOffByOwner,
    required this.lastSolvedAt,
  });

  final WakeAlarm alarm;
  final bool turnedOffByOwner;
  final DateTime? lastSolvedAt;
}

/// Runs when a push arrives while the app is closed: fetch the alarms other
/// people set for me and schedule them on this phone.
@pragma('vm:entry-point')
Future<void> cloudBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Alarm.init();
    await AlarmStore.instance.load();
    await Cloud.init(background: true);
    await Cloud.syncOnce();
  } catch (e) {
    debugPrint('Background sync failed: $e');
  }
}

/// Everything that talks to Firebase: sign-in, people, shared alarms.
class Cloud {
  Cloud._();

  /// False until Firebase is configured (see FIREBASE_SETUP.md).
  static bool ready = false;

  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  static CollectionReference<Map<String, dynamic>> get _connections =>
      _db.collection('connections');
  static CollectionReference<Map<String, dynamic>> get _shared =>
      _db.collection('sharedAlarms');

  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _mineSub;
  static StreamSubscription<String>? _tokenSub;

  static User? get user => ready ? _auth.currentUser : null;

  static Stream<User?> get userChanges => _auth.authStateChanges();

  static String get myName {
    final u = user;
    if (u == null) return '';
    final name = u.displayName ?? '';
    return name.isNotEmpty ? name : (u.email ?? 'Someone');
  }

  // ---------------------------------------------------------------- start-up

  static Future<void> init({bool background = false}) async {
    if (!ready) {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        ready = true;
      } catch (e) {
        debugPrint('Partner alarms are off: $e');
        return;
      }
    }
    AlarmStore.instance.onRemoteToggled = _ownerToggled;
    AlarmStore.instance.onRemoteSolved = _ownerSolved;
    if (background) return;

    FirebaseMessaging.onBackgroundMessage(cloudBackgroundHandler);
    FirebaseMessaging.onMessage.listen((_) => syncOnce());
    _auth.authStateChanges().listen(_onUser);
  }

  static Future<void> _onUser(User? u) async {
    await _mineSub?.cancel();
    await _tokenSub?.cancel();
    _mineSub = null;
    _tokenSub = null;
    if (u == null) {
      // Signed out: alarms other people set for me no longer apply.
      await AlarmStore.instance.applyRemote([]);
      return;
    }
    try {
      final name = u.displayName ?? '';
      await _users.doc(u.uid).set(
        {
          // A brand-new account gets its name a moment later, in register().
          if (name.isNotEmpty) 'name': name,
          'email': (u.email ?? '').toLowerCase(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Could not save profile: $e');
    }
    unawaited(_registerForPush(u.uid));
    _mineSub = _shared.where('ownerUid', isEqualTo: u.uid).snapshots().listen(
      (snap) {
        // An empty answer from the offline cache proves nothing.
        if (snap.metadata.isFromCache && snap.docs.isEmpty) return;
        AlarmStore.instance.applyRemote(snap.docs.map(_toLocal).toList());
      },
      onError: (Object e) => debugPrint('Shared alarm listener: $e'),
    );
  }

  static Future<void> _registerForPush(String uid) async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      Future<void> store(String token) => _users.doc(uid).set(
            {
              'fcmTokens': FieldValue.arrayUnion([token]),
            },
            SetOptions(merge: true),
          );
      final token = await messaging.getToken();
      if (token != null) await store(token);
      _tokenSub = messaging.onTokenRefresh.listen(store);
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  /// One-off refresh of the alarms other people set for me.
  static Future<void> syncOnce() async {
    if (!ready) return;
    try {
      final u = await _auth.authStateChanges().first;
      if (u == null) return;
      final snap = await _shared
          .where('ownerUid', isEqualTo: u.uid)
          .get(const GetOptions(source: Source.server));
      await AlarmStore.instance.applyRemote(snap.docs.map(_toLocal).toList());
    } catch (e) {
      debugPrint('Sync failed (probably offline): $e');
    }
  }

  // ------------------------------------------------------------------ sign-in

  static Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  static Future<void> register(
    String name,
    String email,
    String password,
  ) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
    await _users.doc(cred.user!.uid).set(
      {'name': name.trim(), 'email': email.trim().toLowerCase()},
      SetOptions(merge: true),
    );
  }

  static Future<void> signInWithGoogle() =>
      _auth.signInWithProvider(GoogleAuthProvider());

  static Future<void> signOut() async {
    final u = user;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (u != null && token != null) {
        await _users.doc(u.uid).update({
          'fcmTokens': FieldValue.arrayRemove([token]),
        });
      }
    } catch (_) {}
    await _auth.signOut();
  }

  // ------------------------------------------------------------------- people

  static String _connectionId(String a, String b) =>
      a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

  static Stream<List<Connection>> connections() {
    final me = user!.uid;
    return _connections.where('members', arrayContains: me).snapshots().map(
      (snap) {
        final list = <Connection>[];
        for (final doc in snap.docs) {
          final d = doc.data();
          final members = List<String>.from(d['members'] as List);
          final other = members.firstWhere((m) => m != me, orElse: () => '');
          if (other.isEmpty) continue;
          final names = Map<String, dynamic>.from(d['names'] as Map? ?? {});
          final emails = Map<String, dynamic>.from(d['emails'] as Map? ?? {});
          final allow = Map<String, dynamic>.from(d['allow'] as Map? ?? {});
          list.add(
            Connection(
              id: doc.id,
              otherUid: other,
              otherName: (names[other] as String?) ?? 'Someone',
              otherEmail: (emails[other] as String?) ?? '',
              accepted: d['status'] == 'accepted',
              requestedByMe: d['requestedBy'] == me,
              iAllow: allow[me] == true,
              theyAllow: allow[other] == true,
            ),
          );
        }
        list.sort((a, b) => a.otherName.compareTo(b.otherName));
        return list;
      },
    );
  }

  /// Sends a link request. Returns a message to show if it could not be sent.
  static Future<String?> addPerson(String email) async {
    final u = user!;
    final wanted = email.trim().toLowerCase();
    if (wanted.isEmpty) return 'Enter an email address.';
    if (wanted == (u.email ?? '').toLowerCase()) {
      return 'That is your own email.';
    }
    final found =
        await _users.where('email', isEqualTo: wanted).limit(1).get();
    if (found.docs.isEmpty) {
      return 'Nobody has signed in to Wakey with that email yet.';
    }
    final other = found.docs.first;
    final ref = _connections.doc(_connectionId(u.uid, other.id));
    if ((await ref.get()).exists) {
      return 'You are already linked, or a request is waiting.';
    }
    await ref.set({
      'members': [u.uid, other.id],
      'names': {
        u.uid: myName,
        other.id: (other.data()['name'] as String?) ?? wanted,
      },
      'emails': {u.uid: (u.email ?? '').toLowerCase(), other.id: wanted},
      'requestedBy': u.uid,
      'status': 'pending',
      'allow': {u.uid: false, other.id: false},
      'createdAt': FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Future<void> accept(Connection c) =>
      _connections.doc(c.id).update({'status': 'accepted'});

  /// Lets (or stops letting) this person set alarms on my phone.
  static Future<void> setAllow(Connection c, bool allow) async {
    final me = user!.uid;
    await _connections.doc(c.id).update({'allow.$me': allow});
    if (!allow) await _deleteShared(ownerUid: me, setterUid: c.otherUid);
  }

  /// Unlinks, and removes the alarms set in both directions.
  static Future<void> removePerson(Connection c) async {
    final me = user!.uid;
    await _deleteShared(ownerUid: me, setterUid: c.otherUid);
    await _deleteShared(ownerUid: c.otherUid, setterUid: me);
    await _connections.doc(c.id).delete();
  }

  static Future<void> _deleteShared({
    required String ownerUid,
    required String setterUid,
  }) async {
    final snap = await _shared
        .where('ownerUid', isEqualTo: ownerUid)
        .where('setterUid', isEqualTo: setterUid)
        .get();
    for (final doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  // ------------------------------------------- alarms I set for someone else

  static Stream<List<SharedAlarm>> alarmsISetFor(Connection c) {
    return _shared
        .where('setterUid', isEqualTo: user!.uid)
        .where('ownerUid', isEqualTo: c.otherUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) {
        final d = doc.data();
        return SharedAlarm(
          alarm: _toLocal(doc),
          turnedOffByOwner: d['turnedOffByOwner'] == true,
          lastSolvedAt: (d['lastSolvedAt'] as Timestamp?)?.toDate(),
        );
      }).toList();
      list.sort(
        (a, b) => (a.alarm.hour * 60 + a.alarm.minute)
            .compareTo(b.alarm.hour * 60 + b.alarm.minute),
      );
      return list;
    });
  }

  static Future<void> saveFor(Connection c, WakeAlarm a) async {
    final data = <String, dynamic>{
      'ownerUid': c.otherUid,
      'setterUid': user!.uid,
      'setterName': myName,
      'connId': c.id,
      'hour': a.hour,
      'minute': a.minute,
      'days': a.days.toList()..sort(),
      'label': a.label,
      'puzzle': a.puzzle.name,
      'difficulty': a.difficulty.name,
      'enabled': true,
      'turnedOffByOwner': false,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final id = a.remoteId;
    if (id == null) {
      await _shared.add(data);
    } else {
      await _shared.doc(id).update(data);
    }
  }

  static Future<void> deleteShared(WakeAlarm a) async {
    final id = a.remoteId;
    if (id != null) await _shared.doc(id).delete();
  }

  // ------------------------------------- alarms someone else set for me

  static WakeAlarm _toLocal(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return WakeAlarm(
      id: 0, // the real phone-side id is chosen by AlarmStore
      hour: (d['hour'] as num?)?.toInt() ?? 7,
      minute: (d['minute'] as num?)?.toInt() ?? 0,
      days: ((d['days'] as List?) ?? const [])
          .map((e) => (e as num).toInt())
          .toSet(),
      label: (d['label'] as String?) ?? '',
      puzzle: PuzzleType.values.firstWhere(
        (p) => p.name == d['puzzle'],
        orElse: () => PuzzleType.math,
      ),
      difficulty: Difficulty.values.firstWhere(
        (x) => x.name == d['difficulty'],
        orElse: () => Difficulty.easy,
      ),
      enabled: d['enabled'] != false,
      remoteId: doc.id,
      fromName: (d['setterName'] as String?) ?? 'Someone',
    );
  }

  /// I switched an alarm someone set for me on or off: let them know.
  static void _ownerToggled(String remoteId, bool enabled) {
    if (user == null) return;
    _shared.doc(remoteId).update({
      'enabled': enabled,
      'turnedOffByOwner': !enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    }).catchError((Object e) => debugPrint('Could not report toggle: $e'));
  }

  /// I solved the puzzle: record when, so the person who set it can see.
  static void _ownerSolved(String remoteId, bool stillEnabled) {
    if (user == null) return;
    _shared.doc(remoteId).update({
      'enabled': stillEnabled,
      'lastSolvedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }).catchError((Object e) => debugPrint('Could not report wake-up: $e'));
  }
}
