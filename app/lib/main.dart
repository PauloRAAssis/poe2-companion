import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'splash.dart';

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
const pinned = ['Divine Orb', 'Exalted Orb', 'Chaos Orb', 'Vaal Orb'];

const background = Color(0xFF14110F);
const surface = Color(0xFF1E1915);
const bronze = Color(0xFF5C4A33);
const gold = Color(0xFFE3B873);
const amber = Color(0xFFF2A93B);
const up = Color(0xFF45C46B);
const down = Color(0xFFE5534B);

void main() => runApp(MaterialApp(
      title: 'PoE2 Companion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: amber, brightness: Brightness.dark, surface: surface),
        scaffoldBackgroundColor: background,
      ),
      home: const Splash(next: Dashboard()),
    ));

Future<dynamic> api(String path, [Map<String, String>? query]) async {
  final uri = Uri.parse('$apiBase$path').replace(queryParameters: query);
  final res = await http.get(uri).timeout(const Duration(seconds: 30));
  if (res.statusCode != 200) throw Exception('API respondeu ${res.statusCode}');
  return jsonDecode(utf8.decode(res.bodyBytes));
}

/// Brazilian number format: 3.730 and 0,50.
String format(double v) {
  final text = v >= 100
      ? v.toStringAsFixed(0)
      : v >= 0.1 || v == 0
          ? v.toStringAsFixed(2)
          : v.toStringAsPrecision(2);
  final parts = text.split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return parts.length > 1 ? '$whole,${parts[1]}' : whole;
}

String short(String unit) => unit.replaceAll(' Orb', '');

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
      updated = DateTime.parse(data['fetchedAt']).toLocal().toString().substring(11, 16);
      if (!quotes.any((q) => q['id'] == from)) from = (byName(quotes, 'Divine Orb') ?? quotes.firstOrNull)?['id'];
      if (!currencies.any((q) => q['id'] == to)) {
        to = (byName(currencies, 'Exalted Orb') ?? currencies.firstOrNull)?['id'];
      }
    } catch (e) {
      error = 'Não foi possível carregar as cotações. Verifique se a API está rodando.\n$e';
      quotes = [];
    }
    if (mounted) setState(() => loading = false);
  }

  dynamic byName(List list, String name) => list.where((q) => q['name'] == name).firstOrNull;
  dynamic byId(List list, String? id) => list.where((q) => q['id'] == id).firstOrNull;
  double value(dynamic q) => (q['value'] as num).toDouble();

  double? price(dynamic q) {
    final u = byName(currencies, unit);
    if (!sameBase || u == null || value(u) <= 0) return null;
    return value(q) / value(u);
  }

  Widget icon(dynamic q) {
    const fallback = Icon(Icons.circle_outlined, size: 24, color: bronze);
    final url = q['icon'] as String?;
    if (url == null) return fallback;
    return Image.network(url, width: 24, height: 24, errorBuilder: (_, __, ___) => fallback);
  }

  Widget picker(String? selected, Map<String, String> items, ValueChanged<String> onChanged) =>
      DropdownButton<String>(
        value: selected,
        isExpanded: true,
        isDense: true,
        underline: const SizedBox(),
        items: [
          for (final i in items.entries)
            DropdownMenuItem(value: i.key, child: Text(i.value, overflow: TextOverflow.ellipsis))
        ],
        onChanged: loading ? null : (v) => onChanged(v!),
      );

  Widget section(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: bronze))),
        child: child,
      );

  Widget header() {
    final online = !loading && error == null;
    return Row(children: [
      const Expanded(
          child: Text('PoE2 Companion',
              style: TextStyle(fontFamily: 'Georgia', fontSize: 22, color: gold))),
      Icon(Icons.circle, size: 10, color: loading ? amber : online ? up : down),
      const SizedBox(width: 6),
      Text(loading ? 'Carregando' : online ? 'Online $updated' : 'Offline'),
      IconButton(tooltip: 'Atualizar', onPressed: loading ? null : load, icon: const Icon(Icons.refresh)),
    ]);
  }

  Widget filters() => Row(children: [
        Expanded(
            child: picker(category, categories, (v) {
          category = v;
          searchField.clear();
          load();
        })),
        const SizedBox(width: 8),
        Expanded(
            child: picker(unit, {for (final u in units) u: 'Em ${short(u)}'},
                (v) => setState(() => unit = v))),
        const SizedBox(width: 8),
        Expanded(
            flex: 2,
            child: picker(league, {for (final l in leagues) l['id'] as String: l['name'] as String}, (v) {
              league = v;
              load();
            })),
      ]);

  Widget row(dynamic q) {
    final p = price(q);
    final change = (q['changePercent'] as num?)?.toDouble();
    final color = change == null || change == 0 ? Colors.grey : change > 0 ? up : down;
    return InkWell(
      onTap: () => setState(() => from = q['id']),
      child: Container(
        color: q['id'] == from ? surface : null,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(children: [
          icon(q),
          const SizedBox(width: 10),
          Expanded(child: Text(q['name'], overflow: TextOverflow.ellipsis)),
          Text(p == null ? '-' : '${format(p)} ${unit == 'Exalted Orb' ? 'EX' : 'DIV'}'),
          SizedBox(
              width: 84,
              child: Text(
                  change == null ? '' : '${change > 0 ? '+' : ''}${change.toStringAsFixed(1).replaceAll('.', ',')}%',
                  textAlign: TextAlign.right,
                  style: TextStyle(color: color))),
          SizedBox(
              width: 20,
              child: change == null || change == 0
                  ? null
                  : Icon(change > 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down, color: color, size: 20)),
        ]),
      ),
    );
  }

  Widget market() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null || quotes.isEmpty) {
      return Center(child: Text(error ?? 'Sem cotações nesta categoria.'));
    }
    final term = searchField.text.trim().toLowerCase();
    final found = quotes.where((q) => (q['name'] as String).toLowerCase().contains(term));
    final list = [
      for (final name in pinned) ...found.where((q) => q['name'] == name),
      ...found.where((q) => !pinned.contains(q['name'])),
    ];
    return ListView.builder(itemCount: list.length, itemBuilder: (_, i) => row(list[i]));
  }

  Widget converter() {
    final a = byId(quotes, from);
    final b = byId(currencies, to);
    final amount = double.tryParse(amountField.text.replaceAll(',', '.'));
    final ok = sameBase && a != null && b != null && amount != null && value(b) > 0;
    final canSwap = byId(currencies, from) != null && byId(quotes, to) != null;
    Map<String, String> options(List list) => {for (final q in list) q['id'] as String: q['name'] as String};
    return Column(children: [
      Row(children: [
        SizedBox(
            width: 64,
            child: TextField(
              controller: amountField,
              decoration: const InputDecoration(isDense: true, labelText: 'Qtd.'),
              onChanged: (_) => setState(() {}),
            )),
        const SizedBox(width: 12),
        Expanded(child: picker(a?['id'], options(quotes), (v) => setState(() => from = v))),
        IconButton(
          tooltip: 'Inverter moedas',
          icon: const Icon(Icons.swap_vert),
          onPressed: canSwap
              ? () => setState(() {
                    final old = from;
                    from = to;
                    to = old;
                  })
              : null,
        ),
      ]),
      Row(children: [
        Expanded(
            child: Text(ok ? format(amount * value(a) / value(b)) : 'indisponível',
                style: const TextStyle(fontSize: 26, color: amber, fontWeight: FontWeight.w600))),
        SizedBox(width: 220, child: picker(b?['id'], options(currencies), (v) => setState(() => to = v))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 560),
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: bronze), borderRadius: BorderRadius.circular(6)),
            child: Column(children: [
              header(),
              section(filters()),
              TextField(
                controller: searchField,
                decoration: const InputDecoration(isDense: true, hintText: 'Buscar por nome', prefixIcon: Icon(Icons.search)),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 6),
              Expanded(child: market()),
              if (!loading && error == null && quotes.isNotEmpty) section(converter()),
              section(const Text('Gráfico de histórico: chega na Fase 2.',
                  style: TextStyle(color: Colors.grey))),
              const Text('Fonte: poe.ninja', style: TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
          ),
        ),
      );
}
