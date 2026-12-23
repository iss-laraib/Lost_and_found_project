import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

class StudentPortalScreen extends StatefulWidget {
  const StudentPortalScreen({super.key});

  @override
  State<StudentPortalScreen> createState() => _StudentPortalScreenState();
}

class _StudentPortalScreenState extends State<StudentPortalScreen> {
  final _search = TextEditingController();
  final _searchId = TextEditingController();
  String _category = 'All';
  String _sort = 'new';

  final _formKey = GlobalKey<FormState>();
  final _formAnchor = GlobalKey();
  final _claimItem = TextEditingController();
  final _claimName = TextEditingController();
  final _claimStudentId = TextEditingController();
  final _claimContact = TextEditingController();
  final _nameFocus = FocusNode();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final app = AppScope.read(context);
      final pre = app.claimPrefill;
      if (pre != null) {
        app.claimPrefill = null;
        _prefill(pre);
      }
    });
  }

  @override
  void dispose() {
    for (final c in [_search, _searchId, _claimItem, _claimName, _claimStudentId, _claimContact]) {
      c.dispose();
    }
    _nameFocus.dispose();
    super.dispose();
  }

  void _prefill(int id) {
    setState(() => _claimItem.text = '$id');
    final ctx = _formAnchor.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 400), alignment: 0.2);
    }
    Future.delayed(const Duration(milliseconds: 420), () {
      if (mounted) _nameFocus.requestFocus();
    });
  }

  List<FoundItem> _filtered(List<FoundItem> items) {
    final term = _search.text.trim().toLowerCase();
    final id = _searchId.text.trim();
    final list = items.where((x) {
      final hay = '${x.name} ${x.category} ${x.location} ${x.description}'.toLowerCase();
      return (term.isEmpty || hay.contains(term)) &&
          (id.isEmpty || '${x.id}'.contains(id)) &&
          (_category == 'All' || x.category == _category);
    }).toList();
    switch (_sort) {
      case 'old':
        list.sort((a, b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.id - b.id);
      case 'name':
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case 'id':
        list.sort((a, b) => a.id - b.id);
      default:
        list.sort((a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.id - a.id);
    }
    return list;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await Repository.instance.submitClaim(
        itemId: int.parse(_claimItem.text.trim()),
        name: _claimName.text.trim(),
        studentId: _claimStudentId.text.trim(),
        contact: _claimContact.text.trim(),
      );
      final ref = _claimItem.text.trim();
      _formKey.currentState!.reset();
      for (final c in [_claimItem, _claimName, _claimStudentId, _claimContact]) {
        c.clear();
      }
      if (mounted) toast(context, 'Claim submitted successfully. Reference: item #$ref');
    } catch (e) {
      if (mounted) toast(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final found = _filtered(app.items);
    final wide = MediaQuery.sizeOf(context).width > 760;

    final filters = [
      SizedBox(
        width: wide ? 360 : double.infinity,
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded), hintText: 'Search name, category, description or location…'),
        ),
      ),
      SizedBox(
        width: wide ? 170 : double.infinity,
        child: TextField(
          controller: _searchId,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'Search by Item ID'),
        ),
      ),
      SizedBox(
        width: wide ? 180 : double.infinity,
        child: LabeledDropdown(
          label: 'Category',
          value: _category,
          options: const ['All', ...kCategories],
          labels: const {'All': 'All categories'},
          onChanged: (v) => setState(() => _category = v),
        ),
      ),
      SizedBox(
        width: wide ? 170 : double.infinity,
        child: LabeledDropdown(
          label: 'Sort',
          value: _sort,
          options: const ['new', 'old', 'name', 'id'],
          labels: const {'new': 'Newest first', 'old': 'Oldest first', 'name': 'Name A–Z', 'id': 'Item ID'},
          onChanged: (v) => setState(() => _sort = v),
        ),
      ),
      OutlinedButton(
        onPressed: () => setState(() {
          _search.clear();
          _searchId.clear();
          _category = 'All';
          _sort = 'new';
        }),
        child: const Text('Clear'),
      ),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PageHeader(
        eyebrow: 'Student services',
        title: 'Student Portal',
        subtitle: 'Find your property and submit a claim for verification.',
      ),
      Panel(
        title: 'Available found items',
        trailing: Pill(found.length == app.items.length
            ? '${app.items.length} available'
            : '${found.length} of ${app.items.length} shown'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: filters),
          const SizedBox(height: 8),
          ItemList(
            items: found,
            actionsFor: (x) => [
              FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                onPressed: x.pending ? null : () => _prefill(x.id),
                child: const Text('Claim'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => app.go(AppPage.report),
              icon: const Icon(Icons.report_problem_outlined),
              label: const Text("Can't find your item? Report it as lost"),
            ),
          ),
        ]),
      ),
      Panel(
        key: _formAnchor,
        title: 'Submit an ownership claim',
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Notice('Claims are reviewed in the order they are submitted. '
                'The administration verifies each claim before handover.'),
            ResponsiveGrid(minTileWidth: 280, children: [
              TextFormField(
                controller: _claimItem,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Item ID *',
                  hintText: 'e.g. 101',
                  helperText: _preview(app.items).$1,
                  helperStyle: TextStyle(color: _preview(app.items).$2 ? AppColors.green : AppColors.red),
                ),
                validator: (v) {
                  final id = int.tryParse(v?.trim() ?? '');
                  if (id == null) return 'Enter a numeric Item ID';
                  return null;
                },
              ),
              TextFormField(
                controller: _claimName,
                focusNode: _nameFocus,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Student full name *', counterText: ''),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Name is required' : null,
              ),
              TextFormField(
                controller: _claimStudentId,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'University student ID *', counterText: ''),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Student ID is required' : null,
              ),
              TextFormField(
                controller: _claimContact,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Contact information (email or phone)', counterText: ''),
              ),
            ]),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
                label: const Text('Submit ownership claim'),
              ),
            ),
          ]),
        ),
      ),
      Panel(title: 'Recently found board', child: _RecentBoard(board: app.board)),
    ]);
  }

  /// (message, ok?) for the live Item ID preview under the claim form.
  (String?, bool) _preview(List<FoundItem> items) {
    final id = int.tryParse(_claimItem.text.trim());
    if (id == null) return (null, true);
    final match = items.where((x) => x.id == id);
    if (match.isEmpty) return ('✗ No available item with this ID', false);
    final item = match.first;
    if (item.pending) return ('⚠ ${item.name} already has a pending claim', false);
    return ('✓ ${item.name} · found at ${item.location}', true);
  }
}

class _RecentBoard extends StatelessWidget {
  const _RecentBoard({required this.board});
  final Board board;

  @override
  Widget build(BuildContext context) {
    final recent = board.recent.length > 8 ? board.recent.sublist(board.recent.length - 8) : board.recent;
    if (recent.isEmpty) return const EmptyState('No recent items.');
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final r in recent.reversed)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.4)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('#${r.id} ${r.name}', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('Recently registered',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
        ),
    ]);
  }
}
