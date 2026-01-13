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

/* =========================
   Helpers
   ========================= */

String _originOf(String url) {
  final u = Uri.parse(url);
  return '${u.scheme}://${u.host}';
}

String resolveUrlFromManifest(String manifestUrl, String pathOrUrl) {
  final p = pathOrUrl.trim();
  if (p.isEmpty) return '';
  if (p.startsWith('http://') || p.startsWith('https://')) return p;
  final origin = _originOf(manifestUrl);
  if (p.startsWith('/')) return '$origin$p';
  return '$origin/$p';
}

double asDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  if (v is String) {
    final s = v.replaceAll(',', '.').trim();
    return double.tryParse(s) ?? 0.0;
  }
  return 0.0;
}

String euro(double v) {
  final s = v.toStringAsFixed(2).replaceAll('.', ',');
  return '$s €';
}

/* =========================
   Home
   ========================= */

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
      manifest = null;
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

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      throw Exception('Konnte nicht öffnen: $url');
    }
  }

  Future<void> _openInstagram(String username, String webUrl) async {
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
    final cta = (m?['cta'] as Map?)?.cast<String, dynamic>() ?? {};

    final website =
        (cta['website'] ?? 'https://luderbein-gravur.pages.dev') as String;
    final whatsapp = (cta['whatsapp'] ?? 'https://wa.me/491725925858') as String;
    final instaWeb =
        (cta['instagram'] ?? 'https://www.instagram.com/luderbein_gravur')
            as String;
    final instaUser = (cta['instagram_username'] ?? 'luderbein_gravur') as String;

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
                    const Text(
                      'App-Data Status',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    if (error != null)
                      Text(error!,
                          style: const TextStyle(color: Colors.redAccent))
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
              onPressed: (m == null)
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WorksScreen(manifest: m),
                        ),
                      );
                    },
              icon: const Icon(Icons.grid_view),
              label: const Text('Werke (Feeds)'),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: (m == null)
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PricingScreen(manifest: m),
                        ),
                      );
                    },
              icon: const Icon(Icons.calculate),
              label: const Text('Preis (Schiefer MVP)'),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () => _openUrl(website),
              icon: const Icon(Icons.public),
              label: const Text('Website öffnen'),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () => _openUrl(whatsapp),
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

/* =========================
   Works / Feeds
   ========================= */

class WorksScreen extends StatelessWidget {
  final Map<String, dynamic> manifest;
  const WorksScreen({super.key, required this.manifest});

  @override
  Widget build(BuildContext context) {
    final feeds = (manifest['feeds'] as Map?)?.cast<String, dynamic>() ?? {};
    final keys = feeds.keys.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Werke (Feeds)')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: keys.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final key = keys[i];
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

/* =========================
   Pricing (Schiefer MVP)
   - lädt pricing.json aus manifest['pricing']
   - baut UI dynamisch aus pricing.json
   ========================= */

class PricingScreen extends StatefulWidget {
  final Map<String, dynamic> manifest;
  const PricingScreen({super.key, required this.manifest});

  @override
  State<PricingScreen> createState() => _PricingScreenState();
}

class _PricingScreenState extends State<PricingScreen> {
  Map<String, dynamic>? pricing;
  String? error;

  String? selectedProductId;
  String? selectedFormatId;
  int qty = 1;

  final Map<String, bool> selectedUpgrades = {};

  @override
  void initState() {
    super.initState();
    _loadPricing();
  }

  Future<void> _loadPricing() async {
    setState(() {
      error = null;
      pricing = null;
    });

    final pricingPath = (widget.manifest['pricing'] as String?) ?? '';
    final pricingUrl = resolveUrlFromManifest(manifestUrl, pricingPath);

    try {
      if (pricingUrl.isEmpty) {
        throw Exception('manifest.pricing ist leer');
      }
      final res = await http.get(Uri.parse(pricingUrl));
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      final data = jsonDecode(res.body) as Map<String, dynamic>;

      // Defaults setzen (robust)
      final products = (data['products'] as List?)?.cast<dynamic>() ?? const [];
      if (products.isNotEmpty) {
        final first = (products.first as Map).cast<String, dynamic>();
        selectedProductId = (first['id'] ?? first['key'] ?? '').toString();
        final formats = (first['formats'] as List?)?.cast<dynamic>() ?? const [];
        if (formats.isNotEmpty) {
          final f0 = (formats.first as Map).cast<String, dynamic>();
          selectedFormatId = (f0['id'] ?? f0['key'] ?? '').toString();
        }
      }

      // Upgrades defaults
      selectedUpgrades.clear();
      final upgrades = (data['upgrades'] as Map?)?.cast<String, dynamic>() ?? {};
      for (final entry in upgrades.entries) {
        selectedUpgrades[entry.key] = false;
      }

      setState(() => pricing = data);
    } catch (e) {
      setState(() => error = 'pricing.json lädt nicht: $e');
    }
  }

  Map<String, dynamic>? _findProduct() {
    final p = pricing;
    if (p == null) return null;
    final products = (p['products'] as List?)?.cast<dynamic>() ?? const [];
    for (final item in products) {
      final m = (item as Map).cast<String, dynamic>();
      final id = (m['id'] ?? m['key'] ?? '').toString();
      if (id == selectedProductId) return m;
    }
    return products.isNotEmpty
        ? (products.first as Map).cast<String, dynamic>()
        : null;
  }

  Map<String, dynamic>? _findFormat(Map<String, dynamic> product) {
    final formats = (product['formats'] as List?)?.cast<dynamic>() ?? const [];
    for (final item in formats) {
      final m = (item as Map).cast<String, dynamic>();
      final id = (m['id'] ?? m['key'] ?? '').toString();
      if (id == selectedFormatId) return m;
    }
    return formats.isNotEmpty
        ? (formats.first as Map).cast<String, dynamic>()
        : null;
  }

  double _basePrice(Map<String, dynamic>? format) {
    if (format == null) return 0;
    if (format.containsKey('price')) return asDouble(format['price']);
    if (format.containsKey('base')) return asDouble(format['base']);
    return 0;
  }

  double _upgradesTotal() {
    final p = pricing;
    if (p == null) return 0;
    final upgrades = (p['upgrades'] as Map?)?.cast<String, dynamic>() ?? {};
    double sum = 0;
    for (final entry in upgrades.entries) {
      final key = entry.key;
      final enabled = selectedUpgrades[key] ?? false;
      if (!enabled) continue;
      final u = (entry.value as Map).cast<String, dynamic>();
      sum += asDouble(u['price']);
    }
    return sum;
  }

  double _total(Map<String, dynamic>? format) {
    final base = _basePrice(format);
    return (base * qty) + _upgradesTotal();
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _sendWhatsappSummary({
    required String whatsappUrl,
    required String productLabel,
    required String formatLabel,
    required int qty,
    required double total,
  }) async {
    // whatsappUrl ist bei dir wa.me/... -> wir hängen Text dran
    final text =
        'Hi Luderbein 👋\n\nIch möchte anfragen:\n• $productLabel\n• Format: $formatLabel\n• Menge: $qty\n• Extras: ${selectedUpgrades.entries.where((e) => e.value).map((e) => e.key).join(", ").ifEmpty("keine")}\n\nZwischensumme: ${euro(total)}\n\nDanke!';
    final encoded = Uri.encodeComponent(text);
    final url = whatsappUrl.contains('?')
        ? '$whatsappUrl&text=$encoded'
        : '$whatsappUrl?text=$encoded';
    await _openUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    final p = pricing;
    final pricingPath = (widget.manifest['pricing'] as String?) ?? '';
    final pricingUrl = resolveUrlFromManifest(manifestUrl, pricingPath);

    final cta = (widget.manifest['cta'] as Map?)?.cast<String, dynamic>() ?? {};
    final whatsapp = (cta['whatsapp'] ?? 'https://wa.me/491725925858') as String;

    final product = (p == null) ? null : _findProduct();
    final format = (product == null) ? null : _findFormat(product);

    final productLabel =
        (product?['label'] ?? product?['name'] ?? product?['id'] ?? 'Produkt')
            .toString();
    final formatLabel =
        (format?['label'] ?? format?['name'] ?? format?['id'] ?? 'Format')
            .toString();

    final total = _total(format);

    final products = (p?['products'] as List?)?.cast<dynamic>() ?? const [];
    final upgrades = (p?['upgrades'] as Map?)?.cast<String, dynamic>() ?? {};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preis (Schiefer MVP)'),
        actions: [
          IconButton(
            onPressed: _loadPricing,
            icon: const Icon(Icons.refresh),
            tooltip: 'Pricing neu laden',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (error != null)
                    Text(error!, style: const TextStyle(color: Colors.redAccent))
                  else if (p == null)
                    const Text('Lade pricing.json …')
                  else
                    Text(
                      '✅ pricing.json geladen (v${p['version'] ?? '?'})',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    pricingPath.isEmpty
                        ? 'manifest.pricing ist leer'
                        : 'Quelle: $pricingPath',
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (pricingUrl.isNotEmpty)
                    Text(
                      pricingUrl,
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Produkt / Bereich
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    productLabel,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),

                  // Format Dropdown
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Format wählen',
                      border: OutlineInputBorder(),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selectedFormatId,
                        items: (() {
                          final prod = product;
                          if (prod == null) return <DropdownMenuItem<String>>[];
                          final formats =
                              (prod['formats'] as List?)?.cast<dynamic>() ??
                                  const [];
                          return formats.map((item) {
                            final m =
                                (item as Map).cast<String, dynamic>();
                            final id =
                                (m['id'] ?? m['key'] ?? '').toString();
                            final label =
                                (m['label'] ?? m['name'] ?? id).toString();
                            final price = asDouble(m['price']);
                            final suffix =
                                price > 0 ? ' · ${euro(price)}' : '';
                            return DropdownMenuItem<String>(
                              value: id,
                              child: Text('$label$suffix'),
                            );
                          }).toList();
                        })(),
                        onChanged: (p == null)
                            ? null
                            : (v) => setState(() => selectedFormatId = v),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Menge
                  Row(
                    children: [
                      const Text('Menge:', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 12),
                      IconButton(
                        onPressed: qty <= 1
                            ? null
                            : () => setState(() => qty--),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$qty',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      IconButton(
                        onPressed: () => setState(() => qty++),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Upgrades
          if (upgrades.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Upgrades (einmalig pro Auftrag)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    ...upgrades.entries.map((entry) {
                      final key = entry.key;
                      final u = (entry.value as Map).cast<String, dynamic>();
                      final label =
                          (u['label'] ?? u['name'] ?? key).toString();
                      final price = asDouble(u['price']);
                      final priceText = euro(price);
                      final enabled = selectedUpgrades[key] ?? false;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(label,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(priceText,
                                      style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
                            Switch(
                              value: enabled,
                              onChanged: (v) =>
                                  setState(() => selectedUpgrades[key] = v),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Total
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Zwischensumme',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  Text(
                    euro(total),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: (p == null)
                ? null
                : () => _sendWhatsappSummary(
                      whatsappUrl: whatsapp,
                      productLabel: productLabel,
                      formatLabel: formatLabel,
                      qty: qty,
                      total: total,
                    ),
            icon: const Icon(Icons.chat),
            label: const Text('WhatsApp Anfrage (mit Auswahl)'),
          ),
        ],
      ),
    );
  }
}

extension _StringX on String {
  String ifEmpty(String alt) => trim().isEmpty ? alt : this;
}

extension _IterableX<T> on Iterable<T> {
  String join(String sep) => map((e) => e.toString()).join(sep);
}
