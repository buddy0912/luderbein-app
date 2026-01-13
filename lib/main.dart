import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const String manifestUrl =
    'https://luderbein-gravur.pages.dev/assets/app/manifest.json';

void main() {
  runApp(const LuderbeinApp());
}

class LuderbeinApp extends StatelessWidget {
  const LuderbeinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Luderbein',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? manifest;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadManifest();
  }

  Future<void> _loadManifest() async {
    setState(() {
      error = null;
    });
    try {
      final res = await http.get(Uri.parse(manifestUrl));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() => manifest = data);
    } catch (e) {
      setState(() => error = 'Manifest lädt nicht: $e');
    }
  }

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Konnte nicht öffnen: $url');
    }
  }

  Future<void> _openInstagram(String username, String webUrl) async {
    // Erst App versuchen, dann Website
    final appUri = Uri.parse('instagram://user?username=$username');
    final webUri = Uri.parse(webUrl);

    final ok = await launchUrl(appUri, mode: LaunchMode.externalApplication);
    if (!ok) {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = manifest;
    final cta = (m?['cta'] as Map?)?.cast<String, dynamic>();

    final website = (cta?['website'] ?? 'https://luderbein-gravur.pages.dev') as String;
    final whatsapp = (cta?['whatsapp'] ?? 'https://wa.me/491725925858') as String;
    final instaWeb = (cta?['instagram'] ?? 'https://www.instagram.com/luderbein_gravur') as String;
    final instaUser = (cta?['instagram_username'] ?? 'luderbein_gravur') as String;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Luderbein'),
        actions: [
          IconButton(
            onPressed: _loadManifest,
            icon: const Icon(Icons.refresh),
            tooltip: 'Daten neu laden',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('App-Data Status',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (error != null)
                      Text(error!, style: const TextStyle(color: Colors.redAccent))
                    else if (m == null)
                      const Text('Lade manifest.json …')
                    else
                      Text('✅ Manifest geladen (v${m['version'] ?? '?'})'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: (m == null) ? null : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => WorksScreen(manifest: m)),
                );
              },
              icon: const Icon(Icons.grid_view),
              label: const Text('Werke (Feeds)'),
            ),
            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: (m == null) ? null : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PricingScreen(manifest: m)),
                );
              },
              icon: const Icon(Icons.calculate),
              label: const Text('Preis (Schiefer MVP)'),
            ),
            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: () => _open(website),
              icon: const Icon(Icons.public),
              label: const Text('Website öffnen'),
            ),
            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: () => _open(whatsapp),
              icon: const Icon(Icons.chat),
              label: const Text('WhatsApp Anfrage'),
            ),
            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: () => _openInstagram(instaUser, instaWeb),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Instagram öffnen'),
            ),
          ],
        ),
      ),
    );
  }
}

class WorksScreen extends StatelessWidget {
  final Map<String, dynamic> manifest;
  const WorksScreen({super.key, required this.manifest});

  @override
  Widget build(BuildContext context) {
    final feeds = (manifest['feeds'] as Map?)?.cast<String, dynamic>() ?? {};
    return Scaffold(
      appBar: AppBar(title: const Text('Werke (Feeds)')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: feeds.keys.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final key = feeds.keys.elementAt(i);
          final path = feeds[key] as String;
          return Card(
            child: ListTile(
              title: Text(key),
              subtitle: Text(path),
            ),
          );
        },
      ),
    );
  }
}

class PricingScreen extends StatelessWidget {
  final Map<String, dynamic> manifest;
  const PricingScreen({super.key, required this.manifest});

  @override
  Widget build(BuildContext context) {
    final pricingPath = manifest['pricing'] as String? ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Preis (Schiefer MVP)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Nächster Schritt: pricing.json laden und Rechner bauen.\n\npricing: $pricingPath',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }
}
