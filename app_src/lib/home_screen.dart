import 'package:flutter/material.dart';

import 'alarm_store.dart';
import 'edit_screen.dart';
import 'models.dart';
import 'people_screen.dart';
import 'theme.dart';

/// The only main screen: a list of alarms and a + button.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, WakeAlarm alarm, {required bool isNew}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditScreen(alarm: alarm.copy(), isNew: isNew),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AlarmStore.instance;
    return Scaffold(
      floatingActionButton: SizedBox(
        width: 76,
        height: 76,
        child: FloatingActionButton(
          backgroundColor: Cute.pink,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: const CircleBorder(),
          onPressed: () => _open(context, store.draft(), isNew: true),
          child: const Icon(Icons.add_rounded, size: 40),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 12, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('rise n shine ✨', style: Cute.title),
                        SizedBox(height: 2),
                        Text(
                          'no snooze, only puzzles',
                          style: TextStyle(
                            color: Cute.soft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'People',
                    iconSize: 28,
                    icon: const Text('👯', style: TextStyle(fontSize: 26)),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PeopleScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  if (store.alarms.isEmpty) return const _Empty();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
                    itemCount: store.alarms.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, i) => _AlarmCard(
                      alarm: store.alarms[i],
                      color: Cute.pastel(i),
                      onOpen: () =>
                          _open(context, store.alarms[i], isNew: false),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('😴', style: TextStyle(fontSize: 72)),
            SizedBox(height: 12),
            Text('no alarms yet', style: Cute.title),
            SizedBox(height: 6),
            Text(
              'living dangerously? tap + to add one',
              style: TextStyle(color: Cute.soft, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.alarm,
    required this.color,
    required this.onOpen,
  });

  final WakeAlarm alarm;
  final Color color;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final store = AlarmStore.instance;
    final emoji = puzzleEmoji[alarm.puzzle.index];
    return Dismissible(
      key: ValueKey(alarm.id),
      direction: alarm.fromPartner
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 28),
        decoration: BoxDecoration(
          color: const Color(0xFFFFD6D6),
          borderRadius: BorderRadius.circular(32),
        ),
        child: const Text('🗑️', style: TextStyle(fontSize: 28)),
      ),
      onDismissed: (_) => store.delete(alarm),
      child: Material(
        color: alarm.enabled ? color : Cute.cloud,
        borderRadius: BorderRadius.circular(32),
        child: InkWell(
          borderRadius: BorderRadius.circular(32),
          onTap: () {
            if (!alarm.fromPartner) {
              onOpen();
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Only ${alarm.fromName} can change this alarm. '
                  'You can switch it off.',
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 14, 18),
            child: Row(
              children: [
                Expanded(
                  child: Opacity(
                    opacity: alarm.enabled ? 1.0 : 0.45,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (alarm.fromPartner)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '💌 from ${alarm.fromName}',
                              style: const TextStyle(
                                color: Cute.pink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              alarm.timeText,
                              style: const TextStyle(
                                fontSize: 46,
                                height: 1.05,
                                fontWeight: FontWeight.w900,
                                color: Cute.ink,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              alarm.amPm,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Cute.ink,
                              ),
                            ),
                          ],
                        ),
                        if (alarm.label.isNotEmpty)
                          Text(
                            alarm.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Cute.ink,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          '$emoji ${alarm.summary}',
                          style: const TextStyle(
                            color: Cute.soft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Switch(
                  value: alarm.enabled,
                  activeTrackColor: Cute.pink,
                  onChanged: (v) => store.setEnabled(alarm, v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
