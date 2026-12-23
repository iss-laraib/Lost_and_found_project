import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants.dart';
import '../extras.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// NEW PAGE: lets a student report an item they have LOST, so the
/// administration can look out for it and contact them.
class ReportLostScreen extends StatefulWidget {
  const ReportLostScreen({super.key});

  @override
  State<ReportLostScreen> createState() => _ReportLostScreenState();
}

class _ReportLostScreenState extends State<ReportLostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _itemName = TextEditingController();
  final _description = TextEditingController();
  final _reporter = TextEditingController();
  final _studentId = TextEditingController();
  final _contact = TextEditingController();
  final _trackRef = TextEditingController();

  String _category = kCategories.first;
  String _location = kLocations.first;
  String _dateLost = isoDate(DateTime.now());
  bool _submitting = false;
  String _type = 'lost'; // 'lost' or 'found'

  @override
  void initState() {
    super.initState();
    // Pre-fill details remembered on this device.
    _reporter.text = prefs.getString('name') ?? '';
    _studentId.text = prefs.getString('sid') ?? '';
    _contact.text = prefs.getString('contact') ?? '';
  }

  bool _tracking = false;
  LostReport? _tracked;
  bool _trackMissing = false;

  @override
  void dispose() {
    for (final c in [_itemName, _description, _reporter, _studentId, _contact, _trackRef]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await prefs.setString('name', _reporter.text.trim());
      await prefs.setString('sid', _studentId.text.trim());
      await prefs.setString('contact', _contact.text.trim());
      final ref = await Repository.instance.submitLostReport(
        type: _type,
        itemName: _itemName.text.trim(),
        category: _category,
        location: _location,
        dateLost: _dateLost,
        description: _description.text.trim(),
        reporterName: _reporter.text.trim(),
        studentId: _studentId.text.trim(),
        contact: _contact.text.trim(),
      );
      for (final c in [_itemName, _description]) {
        c.clear();
      }
      setState(() {
        _category = kCategories.first;
        _location = kLocations.first;
        _dateLost = isoDate(DateTime.now());
      });
      HapticFeedback.mediumImpact();
      if (mounted) await _showReference(ref);
    } catch (e) {
      if (mounted) toast(context, 'Could not send the report: $e', error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showReference(String ref) => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 40),
          title: const Text('Report sent to the administration'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Keep this reference code to check the status of your report later:'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(c).colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(ref,
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            const SizedBox(height: 10),
            qrImage(ref),
            const Text('The admin office will contact you about this report.'),
          ])),
          actions: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: ref));
                toast(c, 'Reference copied.');
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy code'),
            ),
            FilledButton(
              onPressed: () {
                _trackRef.text = ref;
                Navigator.pop(c);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );

  Future<void> _track() async {
    if (_trackRef.text.trim().isEmpty) return;
    setState(() {
      _tracking = true;
      _tracked = null;
      _trackMissing = false;
    });
    final r = await Repository.instance.trackLostReport(_trackRef.text);
    if (!mounted) return;
    setState(() {
      _tracking = false;
      _tracked = r;
      _trackMissing = r == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final matches = _itemName.text.trim().length < 3
        ? const <FoundItem>[]
        : Repository.possibleMatches(
            app.items,
            name: _itemName.text,
            category: _category,
            location: _location,
            description: _description.text,
          );

    final form = Panel(
      title: 'Lost item details',
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Notice(
            'Your report goes straight to the administration office. If someone hands in an item '
            'that matches, the admin will contact you using the details below.',
            icon: Icons.campaign_outlined,
          ),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'lost', label: Text('I lost something')),
              ButtonSegment(value: 'found', label: Text('I found something')),
            ],
            selected: {_type},
            onSelectionChanged: (v) => setState(() => _type = v.first),
          ),
          const SizedBox(height: 14),
          ResponsiveGrid(minTileWidth: 260, children: [
            TextFormField(
              controller: _itemName,
              maxLength: 80,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  labelText: 'Item name *', hintText: 'e.g. Blue backpack', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Item name is required' : null,
            ),
            LabeledDropdown(
              label: 'Category *',
              value: _category,
              options: kCategories,
              onChanged: (v) => setState(() => _category = v),
            ),
            LabeledDropdown(
              label: 'Where (lost or found) *',
              value: _location,
              options: const [...kLocations, kUnknownLocation],
              onChanged: (v) => setState(() => _location = v),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                final d = await pickIsoDate(context, _dateLost);
                if (d != null) setState(() => _dateLost = d);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date lost / found *',
                  suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                ),
                child: Text(_dateLost),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          TextFormField(
            controller: _description,
            maxLength: 300,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Description *',
              hintText: 'Colour, brand, stickers, what was inside… anything that proves it is yours',
              alignLabelWithHint: true,
            ),
            validator: (v) => (v ?? '').trim().length < 5 ? 'Please describe the item (at least 5 characters)' : null,
          ),
          const SizedBox(height: 8),
          Text('Your details', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ResponsiveGrid(minTileWidth: 260, children: [
            TextFormField(
              controller: _reporter,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Full name *', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Name is required' : null,
            ),
            TextFormField(
              controller: _studentId,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'University student ID *', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Student ID is required' : null,
            ),
            TextFormField(
              controller: _contact,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Email or phone *', counterText: ''),
              validator: (v) => (v ?? '').trim().length < 5 ? 'Enter a way to contact you' : null,
            ),
          ]),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.outgoing_mail),
              label: const Text('Send report to admin'),
            ),
          ),
        ]),
      ),
    );

    final side = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        title: 'Already handed in?',
        child: matches.isEmpty
            ? Text(
                _itemName.text.trim().length < 3
                    ? 'Start typing what you lost — we will check the found items list for you.'
                    : 'No similar found items yet. Send the report and the admin will watch for it.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              )
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Notice('These found items look similar. If one is yours, claim it directly.',
                    icon: Icons.lightbulb_outline_rounded, color: AppColors.amber),
                for (final m in matches)
                  ItemRow(item: m, actions: [
                    FilledButton.tonal(
                      onPressed: m.pending ? null : () => app.claimItem(m.id),
                      child: const Text('Claim'),
                    ),
                  ]),
              ]),
      ),
      Panel(
        title: 'Track my report',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            controller: _trackRef,
            onSubmitted: (_) => _track(),
            decoration: InputDecoration(
              labelText: 'Reference code',
              suffixIcon: IconButton(icon: const Icon(Icons.search_rounded), onPressed: _track),
            ),
          ),
          const SizedBox(height: 12),
          if (_tracking) const Center(child: CircularProgressIndicator()),
          if (_trackMissing)
            const Notice('No report found with that code.', color: AppColors.red, icon: Icons.error_outline),
          if (_tracked != null) _TrackedReport(report: _tracked!),
        ]),
      ),
    ]);

    final wide = MediaQuery.sizeOf(context).width > 1180;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PageHeader(
        eyebrow: 'Student services',
        title: 'Report a Lost Item',
        subtitle: 'Lost something on campus? Tell the administration office so they can look out for it.',
      ),
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: form),
          const SizedBox(width: 18),
          Expanded(flex: 2, child: side),
        ])
      else ...[
        form,
        side,
      ],
    ]);
  }
}

class _TrackedReport extends StatelessWidget {
  const _TrackedReport({required this.report});
  final LostReport report;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (report.status) {
      ReportStatus.open => ('Open — the admin is looking out for it', AppColors.amber),
      ReportStatus.matched => ('Matched — a found item may be yours!', AppColors.green),
      ReportStatus.closed => ('Closed', Colors.grey),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(report.itemName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 4),
      Pill(label, color: color),
      const SizedBox(height: 8),
      Text('Reported ${prettyDate(report.createdAt)} · last seen at ${report.location}'),
      if (report.matchedItemId != null) ...[
        const SizedBox(height: 6),
        Text('Matched with found item #${report.matchedItemId}. Visit the Student Portal to claim it, '
            'or go to the admin office with your student ID.'),
      ],
      if (report.adminNote.isNotEmpty) ...[
        const SizedBox(height: 8),
        Notice('Admin note: ${report.adminNote}', icon: Icons.chat_bubble_outline_rounded),
      ],
    ]);
  }
}
