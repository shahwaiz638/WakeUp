import 'package:flutter/material.dart';

import 'alarm_store.dart';
import 'edit_screen.dart';
import 'models.dart';
import 'people_screen.dart';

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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarms'),
        actions: [
          IconButton(
            tooltip: 'People',
            icon: const Icon(Icons.group_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PeopleScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.large(
        onPressed: () => _open(context, store.draft(), isNew: true),
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.alarms.isEmpty) {
            return Center(
              child: Text(
                'No alarms yet.\nTap + to add one.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
            itemCount: store.alarms.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final alarm = store.alarms[i];
              final faded = alarm.enabled ? 1.0 : 0.45;
              return Dismissible(
                key: ValueKey(alarm.id),
                direction: alarm.fromPartner
                    ? DismissDirection.none
                    : DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(Icons.delete, color: scheme.onErrorContainer),
                ),
                onDismissed: (_) => store.delete(alarm),
                child: Material(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      if (!alarm.fromPartner) {
                        _open(context, alarm, isNew: false);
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
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Opacity(
                              opacity: faded,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        alarm.timeText,
                                        style: const TextStyle(
                                          fontSize: 44,
                                          fontWeight: FontWeight.w300,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(alarm.amPm),
                                    ],
                                  ),
                                  if (alarm.fromPartner)
                                    Text(
                                      'From ${alarm.fromName}',
                                      style: TextStyle(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  if (alarm.label.isNotEmpty)
                                    Text(
                                      alarm.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  const SizedBox(height: 2),
                                  Text(
                                    alarm.summary,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Switch(
                            value: alarm.enabled,
                            onChanged: (v) => store.setEnabled(alarm, v),
                          ),
                        ],
                      ),
                    ),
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
