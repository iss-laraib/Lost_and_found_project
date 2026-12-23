// Mobile-computing extras: local storage, REST APIs, connectivity, animations.
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models/models.dart';

/// LOCAL STORAGE: small key/value data kept on the device (main() loads it).
late SharedPreferences prefs;

/// Firebase Auth needs an email, so a plain username gets a fixed domain.
String toEmail(String user) {
  final u = user.trim().toLowerCase();
  return u.contains('@') ? u : '$u@campusfind.app';
}

/// API 2: a QR image of the report reference (api.qrserver.com, no key).
Widget qrImage(String data) => Image.network(
      Uri.https('api.qrserver.com', '/v1/create-qr-code/', {'size': '200x200', 'data': data}).toString(),
      width: 130,
      height: 130,
      errorBuilder: (_, __, ___) => const Text('QR needs internet'),
    );

/// API 1: campus weather from Open-Meteo (no key). Refreshes when the app
/// returns to the foreground (APP LIFECYCLE).
class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});
  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> with WidgetsBindingObserver {
  late Future<String> _text = _load();

  Future<String> _load() async {
    // Change latitude / longitude to your campus.
    final url = Uri.https('api.open-meteo.com', '/v1/forecast',
        {'latitude': '33.6', 'longitude': '73.05', 'current': 'temperature_2m,precipitation'});
    final res = await http.get(url).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception('weather ${res.statusCode}');
    final now = jsonDecode(res.body)['current'];
    final wet = (now['precipitation'] as num) > 0;
    return '${now['temperature_2m']} °C · ${wet ? 'Rain: collect outdoor items soon' : 'Dry on campus'}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() => _text = _load());
  }

  @override
  Widget build(BuildContext context) => Card(
        child: FutureBuilder<String>(
          future: _text,
          builder: (_, s) => ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: Text(s.hasError ? 'Weather unavailable' : s.data ?? 'Loading weather…'),
            trailing: IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() => _text = _load())),
          ),
        ),
      );
}

/// CONNECTIVITY AWARENESS: a strip that slides in when there is no network.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<List<ConnectivityResult>>(
        stream: Connectivity().onConnectivityChanged,
        builder: (_, s) => AnimatedSize(
          duration: const Duration(milliseconds: 300),
          child: (s.data?.contains(ConnectivityResult.none) ?? false)
              ? Container(
                  width: double.infinity,
                  color: Colors.orange,
                  padding: const EdgeInsets.all(6),
                  child: const Text('Offline: showing saved data', textAlign: TextAlign.center),
                )
              : const SizedBox(width: double.infinity),
        ),
      );
}

/// HERO ANIMATION target: the item's icon flies here from the list.
class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.item, required this.tag});
  final FoundItem item;
  final Object tag;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(item.name)),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Center(child: Hero(tag: tag, child: const CircleAvatar(radius: 60, child: Icon(Icons.inventory_2, size: 56)))),
          const SizedBox(height: 24),
          for (final row in {
            'Item ID': '#${item.id}',
            'Category': item.category,
            'Found at': item.location,
            'Date': item.date,
            'Details': item.description,
          }.entries)
            ListTile(title: Text(row.key), subtitle: Text(row.value)),
        ]),
      );
}

/// SPLASH: logo scales in, then cross-fades to the app.
class Splash extends StatefulWidget {
  const Splash({super.key, required this.child});
  final Widget child;
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  bool _done = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: _done
            ? widget.child
            : Scaffold(
                body: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.elasticOut,
                    builder: (_, v, c) => Transform.scale(scale: v, child: c),
                    child: const Icon(Icons.travel_explore_rounded, size: 110),
                  ),
                ),
              ),
      );
}
