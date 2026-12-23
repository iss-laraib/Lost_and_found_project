import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final repo = Repository.instance;
  final _formKey = GlobalKey<FormState>();
  final _formAnchor = GlobalKey();
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _category = kCategories.first;
  String _location = kLocations.first;
  String _date = isoDate(DateTime.now());
  int? _editId;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<bool> _run(Future<void> Function() action, String? success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && success != null) toast(context, success);
      return true;
    } catch (e) {
      if (mounted) toast(context, e.toString(), error: true);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _name.clear();
    _description.clear();
    setState(() {
      _editId = null;
      _category = kCategories.first;
      _location = kLocations.first;
      _date = isoDate(DateTime.now());
    });
  }

  void _edit(FoundItem x) {
    setState(() {
      _editId = x.id;
      _name.text = x.name;
      _description.text = x.description;
      _category = x.category;
      _location = x.location;
      _date = x.date;
    });
    final ctx = _formAnchor.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 400));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final editing = _editId;
    var ok = false;
    if (editing != null) {
      ok = await _run(
        () => repo.updateItem(FoundItem(
          id: editing,
          name: _name.text.trim(),
          category: _category,
          location: _location,
          date: _date,
          description: _description.text.trim(),
        )),
        'Item details updated.',
      );
    } else {
      var newId = 0;
      ok = await _run(() async {
        newId = await repo.addItem(
          name: _name.text.trim(),
          category: _category,
          location: _location,
          date: _date,
          description: _description.text.trim(),
        );
      }, null);
      if (mounted && ok) toast(context, 'Found item registered with ID $newId.');
    }
    if (ok) _resetForm();
  }

  Future<void> _delete(FoundItem x) async {
    if (!await confirm(
        context, 'Delete item #${x.id}?', 'This permanently removes "${x.name}" and any pending claim.',
        action: 'Delete', danger: true)) {
      return;
    }
    await _run(() => repo.deleteItem(x.id), 'Item record deleted.');
  }

  Future<void> _resetDemo() async {
    if (!await confirm(
      context,
      'Reset demo data?',
      'This deletes ALL items, claims, handover history and lost reports, then restores the 5 sample items.',
      action: 'Reset',
      danger: true,
    )) {
      return;
    }
    await _run(repo.resetDemo, 'Demo data restored.');
  }

  void _exportCsv(List<FoundItem> items) {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final rows = [
      'Item ID,Name,Category,Location,Date found,Description,Status',
      for (final x in items)
        [
          x.id,
          q(x.name),
          q(x.category),
          q(x.location),
          x.date,
          q(x.description),
          x.pending ? 'Claim pending' : 'Available'
        ].join(','),
    ];
    final csv = rows.join('\n');
    Clipboard.setData(ClipboardData(text: csv));
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('CSV copied to clipboard'),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: SelectableText(csv, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final pendingClaims = app.claims;
    final itemById = {for (final x in app.items) x.id: x};

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PageHeader(
        eyebrow: 'System management',
        title: 'Administration Portal',
        subtitle: 'Manage found-item records and ownership claims.',
        actions: [
          OutlinedButton.icon(
            onPressed: () => _exportCsv(app.items),
            icon: const Icon(Icons.download_rounded),
            label: const Text('Export CSV'),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
            onPressed: _busy ? null : _resetDemo,
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Reset demo data'),
          ),
        ],
      ),
      if (app.openReportCount > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: InkWell(
            onTap: () => app.go(AppPage.lostReports),
            child: Notice(
              '${app.openReportCount} open lost-item report(s) from students. Tap to review them.',
              icon: Icons.assignment_late_rounded,
              color: AppColors.amber,
            ),
          ),
        ),
      Panel(
        key: _formAnchor,
        title: _editId == null ? 'Register a found item' : 'Update item #$_editId',
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ResponsiveGrid(minTileWidth: 240, children: [
              TextFormField(
                controller: _name,
                maxLength: 80,
                decoration:
                    const InputDecoration(labelText: 'Item name *', hintText: 'e.g. Black Wallet', counterText: ''),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Item name is required' : null,
              ),
              LabeledDropdown(
                label: 'Category *',
                value: _category,
                options: kCategories,
                onChanged: (v) => setState(() => _category = v),
              ),
              LabeledDropdown(
                label: 'Found at *',
                value: _location,
                options: kLocations,
                onChanged: (v) => setState(() => _location = v),
              ),
              InkWell(
                onTap: () async {
                  final d = await pickIsoDate(context, _date);
                  if (d != null) setState(() => _date = d);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                      labelText: 'Date found *', suffixIcon: Icon(Icons.calendar_today_rounded, size: 18)),
                  child: Text(_date),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Distinguishing details',
                  hintText: 'Describe identifying features...',
                  alignLabelWithHint: true),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: Icon(_editId == null ? Icons.add_rounded : Icons.save_rounded),
                label: Text(_editId == null ? 'Register found item' : 'Save changes'),
              ),
              if (_editId != null) OutlinedButton(onPressed: _resetForm, child: const Text('Cancel edit')),
            ]),
          ]),
        ),
      ),
      Panel(
        title: 'Active item records',
        trailing: Pill('${app.items.length} records', color: AppColors.blue),
        child: ItemList(
          items: app.items,
          actionsFor: (x) => [
            IconButton.outlined(
                tooltip: 'Edit', onPressed: _busy ? null : () => _edit(x), icon: const Icon(Icons.edit_rounded)),
            IconButton.outlined(
              tooltip: 'Delete',
              color: AppColors.red,
              onPressed: _busy ? null : () => _delete(x),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ),
      Panel(
        title: 'Pending ownership claims',
        trailing: Pill('${pendingClaims.length} pending', color: AppColors.amber),
        child: pendingClaims.isEmpty
            ? const EmptyState('There are no pending claims.')
            : Column(children: [
                for (final (i, c) in pendingClaims.indexed)
                  _ClaimTile(
                    position: i + 1,
                    claim: c,
                    item: itemById[c.itemId],
                    busy: _busy,
                    onApprove: () => _run(() => repo.approveClaim(c), 'Claim approved and item handed over.'),
                    onReject: () => _run(() => repo.rejectClaim(c), 'Claim rejected.'),
                  ),
              ]),
      ),
    ]);
  }
}

class _ClaimTile extends StatelessWidget {
  const _ClaimTile({
    required this.position,
    required this.claim,
    required this.item,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final int position;
  final Claim claim;
  final FoundItem? item;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.4)))),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: position == 1 ? AppColors.amber : AppColors.blue.withValues(alpha: 0.15),
          child: Text('$position',
              style: TextStyle(color: position == 1 ? Colors.white : AppColors.blue, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Item #${claim.itemId}${item != null ? ' · ${item!.name}' : ''}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${claim.name} · ID ${claim.studentId} · ${claim.contact.isEmpty ? 'no contact' : claim.contact}',
                style: TextStyle(color: muted)),
            Text('Submitted ${prettyDateTime(claim.createdAt)}${position == 1 ? ' · next for review' : ''}',
                style: TextStyle(color: muted, fontSize: 12)),
          ]),
        ),
        Wrap(spacing: 6, runSpacing: 6, children: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.green, padding: const EdgeInsets.all(12)),
            onPressed: busy ? null : onApprove,
            child: const Text('Approve'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, padding: const EdgeInsets.all(12)),
            onPressed: busy ? null : onReject,
            child: const Text('Reject'),
          ),
        ]),
      ]),
    );
  }
}

