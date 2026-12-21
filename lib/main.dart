import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'alarm_store.dart';
import 'cloud.dart';
import 'home_screen.dart';
import 'ring_screen.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Alarm.init();
  await AlarmStore.instance.load();
  await Cloud.init();
  runApp(const WakeyApp());
}

class WakeyApp extends StatefulWidget {
  const WakeyApp({super.key});

  @override
  State<WakeyApp> createState() => _WakeyAppState();
}

class _WakeyAppState extends State<WakeyApp> with WidgetsBindingObserver {
  StreamSubscription<AlarmSet>? _ringSub;
  final Set<int> _showing = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _askPermissions();
      _ringSub = Alarm.ringing.listen(_onRinging);
    });
  }

  Future<void> _askPermissions() async {
    try {
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
      if (Alarm.android && await Permission.scheduleExactAlarm.isDenied) {
        await Permission.scheduleExactAlarm.request();
      }
    } catch (e) {
      debugPrint('Permission request failed: $e');
    }
  }

  void _onRinging(AlarmSet set) {
    for (final ringing in set.alarms) {
      if (_showing.contains(ringing.id)) continue;
      _showing.add(ringing.id);
      navigatorKey.currentState
          ?.push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => RingScreen(alarmId: ringing.id),
            ),
          )
          .then((_) => _showing.remove(ringing.id));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Pick up anything that changed while the app was in the background.
    AlarmStore.instance.load().then((_) => Cloud.syncOnce());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ringSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wakey',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFB300),
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
