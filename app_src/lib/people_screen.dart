import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'cloud.dart';
import 'partner_alarms_screen.dart';

/// Sign in, link with people, and choose who may set alarms for you.
class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Cloud.ready) {
      return Scaffold(
        appBar: AppBar(title: const Text('People')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Partner alarms are not set up yet.\n'
              'Follow FIREBASE_SETUP.md to switch them on.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return StreamBuilder<User?>(
      stream: Cloud.userChanges,
      initialData: Cloud.user,
      builder: (context, snap) =>
          snap.data == null ? const _SignIn() : const _People(),
    );
  }
}

class _SignIn extends StatefulWidget {
  const _SignIn();

  @override
  State<_SignIn> createState() => _SignInState();
}

class _SignInState extends State<_SignIn> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      _error = e.message ?? 'Sign-in failed.';
    } catch (e) {
      _error = 'Something went wrong. Check your connection and try again.';
    }
    if (mounted) setState(() => _busy = false);
  }

  void _submit() {
    if (_creating && _name.text.trim().isEmpty) {
      setState(() => _error = 'Enter your name.');
      return;
    }
    _run(
      () => _creating
          ? Cloud.register(_name.text, _email.text, _password.text)
          : Cloud.signIn(_email.text, _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(title: const Text('People')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Sign in so people you choose can set alarms for you, '
            'and you for them.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 20),
          if (_creating) ...[
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Your name',
                border: OutlineInputBorder(),
              ),
            ),
            gap,
          ],
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
          ),
          gap,
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Password',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            gap,
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(_creating ? 'Create account' : 'Sign in'),
          ),
          gap,
          OutlinedButton(
            onPressed: _busy ? null : () => _run(Cloud.signInWithGoogle),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Continue with Google'),
          ),
          gap,
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _creating = !_creating;
                      _error = null;
                    }),
            child: Text(
              _creating
                  ? 'I already have an account'
                  : 'New here? Create an account',
            ),
          ),
        ],
      ),
    );
  }
}

class _People extends StatelessWidget {
  const _People();

  Future<void> _add(BuildContext context) async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add a person'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Their email',
            helperText: 'They need to have signed in to Wakey once.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Send request'),
          ),
        ],
      ),
    );
    if (email == null) return;
    String? problem;
    try {
      problem = await Cloud.addPerson(email);
    } catch (e) {
      problem = 'Could not send the request. Check your connection.';
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(problem ?? 'Request sent.')),
    );
  }

  Future<void> _guard(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That did not work. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('People'),
        actions: [
          TextButton(onPressed: Cloud.signOut, child: const Text('Sign out')),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add person'),
      ),
      body: StreamBuilder<List<Connection>>(
        stream: Cloud.connections(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load your people.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final people = snap.data!;
          if (people.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nobody yet.\nAdd your partner, family or a friend by email.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            itemCount: people.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final c = people[i];
              return Material(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.otherName,
                                  style:
                                      Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  c.otherEmail,
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove',
                            icon: const Icon(Icons.close),
                            onPressed: () => _guard(
                              context,
                              () => Cloud.removePerson(c),
                            ),
                          ),
                        ],
                      ),
                      if (!c.accepted && c.requestedByMe)
                        const Padding(
                          padding: EdgeInsets.only(top: 8, bottom: 6),
                          child: Text('Waiting for them to accept'),
                        ),
                      if (!c.accepted && !c.requestedByMe)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: FilledButton(
                            onPressed: () =>
                                _guard(context, () => Cloud.accept(c)),
                            child: const Text('Accept request'),
                          ),
                        ),
                      if (c.accepted) ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Can set alarms for me'),
                          value: c.iAllow,
                          onChanged: (v) =>
                              _guard(context, () => Cloud.setAllow(c, v)),
                        ),
                        if (c.theyAllow)
                          FilledButton.tonalIcon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    PartnerAlarmsScreen(connection: c),
                              ),
                            ),
                            icon: const Icon(Icons.alarm_add),
                            label: Text('Alarms for ${c.otherName}'),
                          )
                        else
                          Text(
                            '${c.otherName} has not allowed you to set '
                            'alarms for them.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
