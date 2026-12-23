import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _newestFirst = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final ordered = _newestFirst ? app.history.reversed.toList() : app.history;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PageHeader(
        eyebrow: 'Completed returns',
        title: 'Handover History',
        subtitle: 'Completed handovers can be reviewed from oldest to newest or newest to oldest.',
        actions: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Oldest first'), icon: Icon(Icons.arrow_downward_rounded)),
              ButtonSegment(value: true, label: Text('Newest first'), icon: Icon(Icons.arrow_upward_rounded)),
            ],
            selected: {_newestFirst},
            onSelectionChanged: (s) => setState(() => _newestFirst = s.first),
          ),
        ],
      ),
      Panel(
        title: '${app.history.length} completed handover${app.history.length == 1 ? '' : 's'}',
        child: ordered.isEmpty
            ? const EmptyState('No completed handovers have been recorded.')
            : Column(children: [
                for (final h in ordered)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: AppColors.teal.withValues(alpha: 0.7), width: 3)),
                    ),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${h.item.name} · Item #${h.item.id}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                          'Collected by ${h.student} (${h.studentId}) · ${h.item.location} · ${prettyDateTime(h.date)}',
                          style: TextStyle(color: muted),
                        ),
                        if (h.contact.isNotEmpty)
                          Text('Contact: ${h.contact}', style: TextStyle(color: muted, fontSize: 12.5)),
                      ]),
                    ),
                  ),
              ]),
      ),
    ]);
  }
}
