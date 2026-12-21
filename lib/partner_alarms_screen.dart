import 'package:flutter/material.dart';

import 'cloud.dart';
import 'edit_screen.dart';
import 'models.dart';

/// The alarms I have set on someone else's phone.
class PartnerAlarmsScreen extends StatelessWidget {
  const PartnerAlarmsScreen({super.key, required this.connection});

  final Connection connection;

  void _open(BuildContext context, WakeAlarm alarm, {required bool isNew}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditScreen(
          alarm: alarm.copy(),
          isNew: isNew,
          heading: 'Alarm for ${connection.otherName}',
          onSave: (a) => Cloud.saveFor(connection, a),
          onDelete: Cloud.deleteShared,
        ),
      ),
    );
  }

  String _when(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '${dayShort[t.weekday - 1]} $h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = connection.otherName;
    return Scaffold(
      appBar: AppBar(title: Text('Alarms for $name')),
      floatingActionButton: FloatingActionButton.large(
        onPressed: () => _open(
          context,
          WakeAlarm(id: 0, hour: 7, minute: 0),
          isNew: true,
        ),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<SharedAlarm>>(
        stream: Cloud.alarmsISetFor(connection),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load the alarms.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          if (list.isEmpty) {
            return Center(
              child: Text(
                'No alarms for $name yet.\nTap + to set one.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final shared = list[i];
              final alarm = shared.alarm;
              final solved = shared.lastSolvedAt;
              final String? status = shared.turnedOffByOwner
                  ? '$name turned this off'
                  : (solved != null ? 'Last woke up: ${_when(solved)}' : null);
              return Material(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _open(context, alarm, isNew: false),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Opacity(
                      opacity: alarm.enabled ? 1.0 : 0.5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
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
                          if (alarm.label.isNotEmpty) Text(alarm.label),
                          Text(
                            alarm.summary,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          if (status != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                status,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: shared.turnedOffByOwner
                                      ? scheme.error
                                      : scheme.primary,
                                ),
                              ),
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
