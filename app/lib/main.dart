import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const apiBase = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:5080');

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

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  List leagues = [], quotes = [];
  String? league, from, to, error, updated;
  String primary = '';
  double amount = 1;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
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
      final data = await api('/api/market', {'league': league!});
      quotes = data['quotes'];
      primary = data['primaryCurrency'];
      updated = DateTime.parse(data['fetchedAt']).toLocal().toString().substring(0, 16);
      final ids = quotes.map((q) => q['id']).toList();
      if (!ids.contains(from)) from = ids.firstOrNull;
      if (!ids.contains(to)) to = ids.length > 1 ? ids[1] : from;
    } catch (e) {
      error = 'Não foi possível carregar as cotações. Verifique se a API está rodando.\n$e';
      quotes = [];
    }
    if (mounted) setState(() => loading = false);
  }

  double valueOf(String? id) => (quotes.firstWhere((q) => q['id'] == id)['value'] as num).toDouble();

  Widget picker(String? value, List items, ValueChanged<String?> onChanged) => DropdownButton<String>(
        value: value,
        items: [for (final i in items) DropdownMenuItem(value: i['id'] as String, child: Text(i['name']))],
        onChanged: onChanged,
      );

  Widget converter() {
    final b = valueOf(to);
    final result = b > 0 ? (amount * valueOf(from) / b).toStringAsFixed(4) : 'indisponível';
    return Wrap(spacing: 16, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SizedBox(
          width: 120,
          child: TextFormField(
            initialValue: '1',
            decoration: const InputDecoration(labelText: 'Quantidade'),
            onChanged: (v) => setState(() => amount = double.tryParse(v.replaceAll(',', '.')) ?? 0),
          )),
      picker(from, quotes, (v) => setState(() => from = v)),
      const Text('vale'),
      Text(result, style: Theme.of(context).textTheme.headlineSmall),
      picker(to, quotes, (v) => setState(() => to = v)),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('PoE2 Companion'), actions: [
          if (leagues.isNotEmpty)
            picker(league, leagues, (v) {
              league = v;
              load();
            }),
          IconButton(tooltip: 'Atualizar', onPressed: loading ? null : load, icon: const Icon(Icons.refresh)),
        ]),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null || quotes.isEmpty
                ? Center(child: Text(error ?? 'Sem cotações para esta liga.'))
                : Column(children: [
                    Padding(padding: const EdgeInsets.all(16), child: converter()),
                    Text('Fonte: poe.ninja. Consultado em $updated. Valores em $primary.'),
                    Expanded(
                        child: ListView(children: [
                      for (final q in quotes)
                        ListTile(
                          title: Text(q['name']),
                          subtitle: q['changePercent'] == null ? null : Text('Variação: ${q['changePercent']}%'),
                          trailing: Text('${q['value']}'),
                        )
                    ])),
                  ]),
      );
}
