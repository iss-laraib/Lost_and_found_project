import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CampusMapScreen extends StatefulWidget {
  const CampusMapScreen({super.key});

  @override
  State<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends State<CampusMapScreen> {
  String _selectedLocation = kLocations.first;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final counts = <String, int>{for (final name in kLocations) name: 0};
    for (final item in app.items) {
      counts[item.location] = (counts[item.location] ?? 0) + 1;
    }
    final here = app.items.where((item) => item.location == _selectedLocation).toList();
    final wide = MediaQuery.sizeOf(context).width > 1150;

    final mapPanel = Panel(
      title: 'Campus walking map',
      trailing: Pill('${kLocations.length} locations', color: AppColors.blue),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(
          aspectRatio: kMapCanvas.width / kMapCanvas.height,
          child: LayoutBuilder(builder: (context, constraints) {
            final scale = constraints.maxWidth / kMapCanvas.width;
            return GestureDetector(
              onTapUp: (details) {
                final point = details.localPosition / scale;
                for (final entry in kNodePositions.entries) {
                  if ((entry.value - point).distance < 30) {
                    setState(() => _selectedLocation = entry.key);
                    break;
                  }
                }
              },
              child: CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: _MapPainter(
                  scale: scale,
                  counts: counts,
                  selected: _selectedLocation,
                  dark: Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Text('Select a campus location on the map to see its details and found items.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12.5)),
      ]),
    );

    final detailsPanel = Panel(
      title: 'Location details',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LabeledDropdown(
          label: 'Campus location',
          value: _selectedLocation,
          options: kLocations,
          onChanged: (value) => setState(() => _selectedLocation = value),
        ),
        const SizedBox(height: 12),
        Text('${here.length} found item${here.length == 1 ? '' : 's'} reported here',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (here.isEmpty)
          const EmptyState('There are no active found items at this location.')
        else
          for (final item in here)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.name),
              subtitle: Text('Item #${item.id} · ${item.category}'),
            ),
      ]),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PageHeader(
        eyebrow: 'Campus explorer',
        title: 'Campus Map',
        subtitle: 'View campus locations and check where found items have been reported.',
      ),
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: mapPanel),
          const SizedBox(width: 18),
          Expanded(flex: 2, child: detailsPanel),
        ])
      else ...[
        mapPanel,
        detailsPanel,
      ],
      Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 6),
        child: Text('Campus places',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      ),
      ResponsiveGrid(minTileWidth: 260, children: [
        for (final name in kLocations) _PlaceCard(name: name, items: app.items),
      ]),
    ]);
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.scale,
    required this.counts,
    required this.selected,
    required this.dark,
  });

  final double scale;
  final Map<String, int> counts;
  final String selected;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = dark ? const Color(0xFF13203A) : const Color(0xFFF1F6FC);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)), bg);
    canvas.save();
    canvas.scale(scale);

    final line = Paint()
      ..color = const Color(0xFF8FAED4)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final connection in kCampusConnections) {
      canvas.drawLine(kNodePositions[connection.$1]!, kNodePositions[connection.$2]!, line);
    }

    for (final entry in kNodePositions.entries) {
      final isSelected = entry.key == selected;
      final fill = Paint()..color = isSelected ? AppColors.amber : AppColors.blue;
      canvas.drawCircle(entry.value, 21, Paint()..color = fill.color.withValues(alpha: 0.18));
      canvas.drawCircle(entry.value, 17, fill);
      canvas.drawCircle(entry.value, 17, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white);
      final count = counts[entry.key] ?? 0;
      if (count > 0) _text(canvas, '$count', entry.value, 13, Colors.white, bold: true);
      final labelBelow = entry.value.dy < 150 ? -32.0 : 34.0;
      _text(canvas, entry.key, entry.value + Offset(0, labelBelow), 14,
          dark ? Colors.white : const Color(0xFF17263E), bold: true);
    }
    canvas.restore();
  }

  void _text(Canvas canvas, String value, Offset center, double size, Color color, {bool bold = false}) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: TextStyle(
        fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      )),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.scale != scale || old.selected != selected || old.dark != dark || old.counts != counts;
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.name, required this.items});
  final String name;
  final List<FoundItem> items;

  @override
  Widget build(BuildContext context) {
    final info = kLocationInfo[name]!;
    final n = items.where((x) => x.location == name).length;
    Widget fallback() => Container(
          decoration: BoxDecoration(gradient: LinearGradient(colors: [info.c1, info.c2])),
          alignment: Alignment.center,
          child: Text(info.emoji, style: const TextStyle(fontSize: 56)),
        );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 150,
          child: Image.network(
            info.photo,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback(),
            loadingBuilder: (_, child, progress) => progress == null ? child : fallback(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(info.caption,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12.5)),
              ]),
            ),
            if (n > 0) Pill('$n item${n == 1 ? '' : 's'}', color: AppColors.blue),
          ]),
        ),
      ]),
    );
  }
}
