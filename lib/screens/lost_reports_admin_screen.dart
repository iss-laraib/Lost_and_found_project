import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// NEW PAGE (admin only): review the lost-item reports students send in,
/// see possible matches among found items, and update each report's status.
class LostReportsAdminScreen extends StatefulWidget {
  const LostReportsAdminScreen({super.key});

  @override
  State<LostReportsAdminScreen> createState() => _LostReportsAdminScreenState();
}

class _LostReportsAdminScreenState extends State<LostReportsAdminScreen> {
  ReportStatus? _filter = ReportStatus.open;
  String _query = '';

  Future<void> _run(Future<void> Function() action, String message) async {
    try {
      await action();
      if (mounted) toast(context, message);
    } catch (e) {
      if (mounted) toast(context, e.toString(), error: true);
    }
  }

  Future<void> _markMatched(LostReport r, List<FoundItem> items) async {
    final idCtrl = TextEditingController(text: r.matchedItemId?.toString() ?? '');
    final noteCtrl = TextEditingController(
        text: r.adminNote.isNotEmpty
            ? r.adminNote
            : 'A similar item was handed in. Please visit the admin office with your student ID.');
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Mark report as matched'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: idCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Found item ID'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Note shown to the student', alignLabelWithHint: true),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final id = int.tryParse(idCtrl.text.trim());
              if (id == null || !items.any((x) => x.id == id)) {
                toast(c, 'Enter the ID of an active found item.', error: true);
                return;
              }
              Navigator.pop(c, (id, noteCtrl.text.trim()));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    idCtrl.dispose();
    noteCtrl.dispose();
    if (result == null) return;
    await _run(
      () => Repository.instance
          .updateLostReport(r.id, status: ReportStatus.matched, matchedItemId: result.$1, adminNote: result.$2),
      'Report marked as matched with item #${result.$1}.',
    );
  }

  Future<void> _editNote(LostReport r) async {
    final ctrl = TextEditingController(text: r.adminNote);
    final note = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Note to the student'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctrl,
            maxLines: 4,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Shown when the student tracks this report'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: const Text('Save note')),
        ],
      ),
    );
    ctrl.dispose();
    if (note == null) return;
    await _run(() => Repository.instance.updateLostReport(r.id, status: r.status, adminNote: note), 'Note saved.');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final q = _query.toLowerCase();
    final reports = app.lostReports.where((r) {
      final hay =
          '${r.itemName} ${r.description} ${r.reporterName} ${r.studentId} ${r.location} ${r.category}'.toLowerCase();
      return (_filter == null || r.status == _filter) && (q.isEmpty || hay.contains(q));
    }).toList();
    int count(ReportStatus s) => app.lostReports.where((r) => r.status == s).length;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PageHeader(
        eyebrow: 'Student reports',
        title: 'Lost Item Reports',
        subtitle: 'Items students have reported as lost. Match them with found items and keep students informed.',
      ),
      Panel(
        child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          ChoiceChip(
            label: Text('Open (${count(ReportStatus.open)})'),
            selected: _filter == ReportStatus.open,
            onSelected: (_) => setState(() => _filter = ReportStatus.open),
          ),
          ChoiceChip(
            label: Text('Matched (${count(ReportStatus.matched)})'),
            selected: _filter == ReportStatus.matched,
            onSelected: (_) => setState(() => _filter = ReportStatus.matched),
          ),
          ChoiceChip(
            label: Text('Closed (${count(ReportStatus.closed)})'),
            selected: _filter == ReportStatus.closed,
            onSelected: (_) => setState(() => _filter = ReportStatus.closed),
          ),
          ChoiceChip(
            label: Text('All (${app.lostReports.length})'),
            selected: _filter == null,
            onSelected: (_) => setState(() => _filter = null),
          ),
          SizedBox(
            width: 300,
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search reports…'),
            ),
          ),
        ]),
      ),
      if (reports.isEmpty)
        const Panel(child: EmptyState('No lost-item reports in this view.'))
      else
        for (final r in reports)
          _ReportCard(
            report: r,
            matches: r.status == ReportStatus.open
                ? Repository.possibleMatches(app.items,
                    name: r.itemName, category: r.category, location: r.location, description: r.description)
                : const [],
            onMatch: () => _markMatched(r, app.items),
            onNote: () => _editNote(r),
            onClose: () =>
                _run(() => Repository.instance.updateLostReport(r.id, status: ReportStatus.closed), 'Report closed.'),
            onReopen: () => _run(
                () => Repository.instance.updateLostReport(r.id, status: ReportStatus.open, clearMatch: true),
                'Report reopened.'),
            onDelete: () async {
              if (await confirm(context, 'Delete this report?', 'This action cannot be undone.',
                  action: 'Delete', danger: true)) {
                await _run(() => Repository.instance.deleteLostReport(r.id), 'Report deleted.');
              }
            },
          ),
    ]);
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.matches,
    required this.onMatch,
    required this.onNote,
    required this.onClose,
    required this.onReopen,
    required this.onDelete,
  });

  final LostReport report;
  final List<FoundItem> matches;
  final VoidCallback onMatch;
  final VoidCallback onNote;
  final VoidCallback onClose;
  final VoidCallback onReopen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.colorScheme.onSurfaceVariant;
    final r = report;
    final (label, color) = switch (r.status) {
      ReportStatus.open => ('Open', AppColors.amber),
      ReportStatus.matched => ('Matched', AppColors.green),
      ReportStatus.closed => ('Closed', Colors.grey),
    };
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('${r.type.toUpperCase()}: ${r.itemName}', style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          Pill(label, color: color),
          Pill(r.category, color: AppColors.blue),
          Text('Ref ${r.id}', style: TextStyle(color: muted, fontSize: 12)),
        ]),
        const SizedBox(height: 6),
        Text(r.description),
        const SizedBox(height: 8),
        Wrap(spacing: 18, runSpacing: 4, children: [
          _meta(Icons.place_outlined, 'Last seen: ${r.location}', muted),
          _meta(Icons.event_outlined, 'Lost on ${r.dateLost}', muted),
          _meta(Icons.person_outline_rounded, '${r.reporterName} (${r.studentId})', muted),
          _meta(Icons.call_outlined, r.contact, muted),
          _meta(Icons.schedule_rounded, 'Reported ${prettyDateTime(r.createdAt)}', muted),
          if (r.matchedItemId != null) _meta(Icons.link_rounded, 'Matched item #${r.matchedItemId}', AppColors.green),
        ]),
        if (r.adminNote.isNotEmpty) ...[
          const SizedBox(height: 10),
          Notice('Note to student: ${r.adminNote}', icon: Icons.chat_bubble_outline_rounded),
        ],
        if (matches.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Possible matches in found items (linear search)',
              style: TextStyle(fontWeight: FontWeight.w700, color: muted)),
          for (final m in matches) ItemRow(item: m),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (r.status != ReportStatus.matched)
            FilledButton.icon(
                onPressed: onMatch, icon: const Icon(Icons.link_rounded), label: const Text('Mark matched')),
          OutlinedButton.icon(onPressed: onNote, icon: const Icon(Icons.edit_note_rounded), label: const Text('Note')),
          if (r.status != ReportStatus.closed)
            OutlinedButton.icon(
                onPressed: onClose, icon: const Icon(Icons.task_alt_rounded), label: const Text('Close')),
          if (r.status != ReportStatus.open)
            OutlinedButton.icon(
                onPressed: onReopen, icon: const Icon(Icons.replay_rounded), label: const Text('Reopen')),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Delete'),
          ),
        ]),
      ]),
    );
  }

  Widget _meta(IconData icon, String text, Color color) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: color, fontSize: 13)),
      ]);
}
