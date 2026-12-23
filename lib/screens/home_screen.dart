import '../extras.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import '../services/app_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final recent = app.items.reversed.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Hero(),
        const SizedBox(height: 12),
        const WeatherCard(),
        const SizedBox(height: 22),
        ResponsiveGrid(minTileWidth: 230, children: [
          _Stat('Active found items', app.items.length, 'Available to search', Icons.inventory_2_rounded),
          _Stat('Pending claims', app.pendingClaimCount, 'Awaiting review', Icons.hourglass_top_rounded),
          _Stat('Completed handovers', app.board.handovers, 'Successfully returned', Icons.handshake_rounded),
          _Stat('Campus locations', kLocations.length, 'Connected areas', Icons.place_rounded),
        ]),
        const SizedBox(height: 26),
        _sectionTitle(context, 'Quick access', 'Select a portal'),
        ResponsiveGrid(minTileWidth: 240, children: [
          _Portal('🎓', 'Student Portal', 'Search found items & submit claims', 'Open portal',
              () => app.go(AppPage.student)),
          _Portal('📝', 'Report Lost Item', 'Tell the admin office what you lost', 'Report now',
              () => app.go(AppPage.report)),
          _Portal(
              '🗂️', 'Administration', 'Manage records & verify claims', 'Open portal', () => app.go(AppPage.admin)),
          _Portal('🧭', 'Campus Map', 'View campus locations', 'Explore map', () => app.go(AppPage.map)),
        ]),
        const SizedBox(height: 26),
        _sectionTitle(
          context,
          'Recently found',
          null,
          trailing: OutlinedButton(onPressed: () => app.go(AppPage.student), child: const Text('View all items')),
        ),
        Panel(
          child: !app.loaded
              ? const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
              : ItemList(items: recent, empty: 'No found items yet.'),
        ),
        Center(
          child: Text('University Lost & Found System · Semester Project Demonstration',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title, String? hint, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          ),
          if (hint != null) Text(hint, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          if (trailing != null) trailing,
        ]),
      );
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final wide = MediaQuery.sizeOf(context).width > 820;
    return Container(
      padding: EdgeInsets.all(wide ? 44 : 26),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF102747), Color(0xFF1B4771), Color(0xFF267D83)],
        ),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('CAMPUS PROPERTY SERVICES',
                style:
                    TextStyle(color: Color(0xFFA9D9E2), letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text('University Lost & Found System',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: wide ? 42 : 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    height: 1.1)),
            const SizedBox(height: 8),
            const Text('Lost. Found. Reunited.', style: TextStyle(color: Color(0xFFD5E8F2), fontSize: 18)),
            const SizedBox(height: 22),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF163B63)),
                onPressed: () => app.go(AppPage.student),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Open Student Portal'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white, side: const BorderSide(color: Color(0x55FFFFFF))),
                onPressed: () => app.go(AppPage.report),
                icon: const Icon(Icons.report_problem_outlined),
                label: const Text('I lost something'),
              ),
            ]),
          ]),
        ),
        if (wide) const _HeroBadge(),
      ]),
    );
  }
}

class _HeroBadge extends StatefulWidget {
  const _HeroBadge();

  @override
  State<_HeroBadge> createState() => _HeroBadgeState();
}

class _HeroBadgeState extends State<_HeroBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 200,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final dy = (_c.value - 0.5) * 12;
          return Stack(alignment: Alignment.center, children: [
            Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x38FFFFFF))),
            ),
            Transform.translate(
              offset: Offset(0, dy),
              child: Transform.rotate(
                angle: -0.14,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(colors: [Colors.white, Color(0xFFDCECFF)]),
                    boxShadow: const [BoxShadow(color: Color(0x4D061B35), blurRadius: 40, offset: Offset(0, 20))],
                  ),
                  child: const Icon(Icons.travel_explore_rounded, size: 64, color: Color(0xFF2458A5)),
                ),
              ),
            ),
            Positioned(top: 18 - dy, right: 0, child: const _Chip('FOUND')),
            Positioned(bottom: 18 + dy, left: 0, child: const _Chip('RETURNED')),
          ]);
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style:
                const TextStyle(color: Color(0xFF1B5271), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.caption, this.icon);
  final String label;
  final int value;
  final String caption;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.toDouble()),
                duration: const Duration(milliseconds: 600),
                builder: (context, v, _) =>
                    Text('${v.round()}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              ),
              Text(caption, style: const TextStyle(color: AppColors.green, fontSize: 12.5)),
            ]),
          ),
          Icon(icon, size: 30, color: t.colorScheme.primary.withValues(alpha: 0.5)),
        ]),
      ),
    );
  }
}

class _Portal extends StatelessWidget {
  const _Portal(this.emoji, this.title, this.text, this.cta, this.onTap);
  final String emoji;
  final String title;
  final String text;
  final String cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 10),
            Text(title, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(text, style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            Text('$cta →', style: TextStyle(color: t.colorScheme.primary, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}
