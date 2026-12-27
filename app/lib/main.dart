import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const apiBase = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:5080');

const categories = {
  'Currency': 'Moedas',
  'Fragments': 'Fragmentos',
  'Abyss': 'Abyssal Bones',
  'UncutGems': 'Uncut Gems',
  'LineageSupportGems': 'Lineage Gems',
  'Essences': 'Essences',
  'SoulCores': 'Soul Cores',
  'Idols': 'Idols',
  'Runes': 'Runes',
  'Ritual': 'Omens',
  'Expedition': 'Expedition',
  'Delirium': 'Liquid Emotions',
  'Breach': 'Catalysts',
  'Verisium': 'Verisium',
  'Forgemarks': 'Forgemarks e Bloodmarks',
};

const units = ['Exalted Orb', 'Divine Orb'];
const pinned = ['Divine Orb', 'Exalted Orb', 'Chaos Orb'];

void main() => runApp(MaterialApp(
      title: 'PoE2 Companion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF3E8E7E), brightness: Brightness.dark)),
      home: const Dashboard(),
    ));

Future<dynamic> api(String path, [Map<String, String>? query]) async {
  final uri = Uri.parse('$apiBase$path').replace(queryParameters: query);
  final res = await http.get(uri).timeout(const Duration(seconds: 30));
  if (res.statusCode != 200) throw Exception('API respondeu ${res.statusCode}');
  return jsonDecode(utf8.decode(res.bodyBytes));
}

String format(double v) {
  if (v >= 100) return v.toStringAsFixed(0);
  if (v >= 1) return v.toStringAsFixed(2);
  return v.toStringAsPrecision(3);
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final amountField = TextEditingController(text: '1');
  final searchField = TextEditingController();
  List leagues = [], quotes = [], currencies = [];
  String? league, from, to, error, updated;
  String category = 'Currency', unit = units.first;
  bool loading = true, sameBase = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    amountField.dispose();
    searchField.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (league == null) {
        leagues = await api('/api/leagues');
        league = leagues.first['id'];
      }
      final base = await api('/api/market', {'league': league!, 'category': 'Currency'});
      final data = category == 'Currency'
          ? base
          : await api('/api/market', {'league': league!, 'category': category});
      currencies = base['quotes'];
      quotes = data['quotes'];
      sameBase = base['primaryCurrency'] == data['primaryCurrency'];
      updated = DateTime.parse(data['fetchedAt']).toLocal().toString().substring(0, 16);
      if (!quotes.any((q) => q['id'] == from)) from = quotes.firstOrNull?['id'];
      if (!currencies.any((q) => q['id'] == to)) {
        to = (byName('Exalted Orb') ?? currencies.firstOrNull)?['id'];
      }
    } catch (e) {
      error = 'Não foi possível carregar as cotações. Verifique se a API está rodando.\n$e';
      quotes = [];
    }
    if (mounted) setState(() => loading = false);
  }

  dynamic byName(String name) => currencies.where((q) => q['name'] == name).firstOrNull;

  double value(dynamic q) => (q['value'] as num).toDouble();

  /// Price in the chosen unit, or null when it cannot be compared.
  double? price(dynamic q) {
    final u = byName(unit);
    if (!sameBase || u == null || value(u) <= 0) return null;
    return value(q) / value(u);
  }

  Widget picker(String? selected, List items, ValueChanged<String?> onChanged) =>
      DropdownButton<String>(
        value: selected,
        items: [for (final i in items) DropdownMenuItem(value: i['id'] as String, child: Text(i['name']))],
        onChanged: onChanged,
      );

  Widget simplePicker(String selected, Map<String, String> items, ValueChanged<String> onChanged) =>
      DropdownButton<String>(
        value: selected,
        items: [for (final i in items.entries) DropdownMenuItem(value: i.key, child: Text(i.value))],
        onChanged: (v) => onChanged(v!),
      );

  Widget converter() {
    final a = quotes.where((q) => q['id'] == from).firstOrNull;
    final b = currencies.where((q) => q['id'] == to).firstOrNull;
    final amount = double.tryParse(amountField.text.replaceAll(',', '.'));
    final ok = sameBase && a != null && b != null && amount != null && value(b) > 0;
    return Wrap(spacing: 16, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SizedBox(
          width: 120,
          child: TextField(
            controller: amountField,
            decoration: const InputDecoration(labelText: 'Quantidade'),
            onChanged: (_) => setState(() {}),
          )),
      picker(from, quotes, (v) => setState(() => from = v)),
      const Text('vale'),
      Text(ok ? format(amount * value(a) / value(b)) : 'indisponível',
          style: Theme.of(context).textTheme.headlineSmall),
      picker(to, currencies, (v) => setState(() => to = v)),
    ]);
  }

  List visible() {
    final term = searchField.text.trim().toLowerCase();
    final list = quotes.where((q) => (q['name'] as String).toLowerCase().contains(term));
    return [
      for (final name in pinned) ...list.where((q) => q['name'] == name),
      ...list.where((q) => !pinned.contains(q['name'])),
    ];
  }

  Widget row(dynamic q) {
    final p = price(q);
    final change = q['changePercent'];
    return ListTile(
      title: Text(q['name']),
      subtitle: change == null ? null : Text('Variação: $change%'),
      trailing: Text(p == null ? 'indisponível' : '${format(p)} $unit',
          style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget content() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null || quotes.isEmpty) {
      return Center(child: Text(error ?? 'Sem cotações nesta categoria.'));
    }
    final list = visible();
    return Column(children: [
      Padding(padding: const EdgeInsets.all(16), child: converter()),
      Text('Fonte: poe.ninja. Consultado em $updated.'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          controller: searchField,
          decoration: const InputDecoration(labelText: 'Buscar por nome', prefixIcon: Icon(Icons.search)),
          onChanged: (_) => setState(() {}),
        ),
      ),
      Expanded(child: ListView.builder(itemCount: list.length, itemBuilder: (_, i) => row(list[i]))),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('PoE2 Companion'), actions: [
          simplePicker(category, categories, (v) {
            if (loading) return;
            category = v;
            searchField.clear();
            load();
          }),
          const SizedBox(width: 16),
          simplePicker(unit, {for (final u in units) u: 'Preços em $u'}, (v) => setState(() => unit = v)),
          const SizedBox(width: 16),
          if (leagues.isNotEmpty)
            picker(league, leagues, (v) {
              if (loading) return;
              league = v;
              load();
            }),
          IconButton(tooltip: 'Atualizar', onPressed: loading ? null : load, icon: const Icon(Icons.refresh)),
        ]),
        body: content(),
      );
}
