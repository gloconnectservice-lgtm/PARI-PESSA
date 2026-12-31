import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth.dart';
import 'news.dart';
import 'privacy.dart';
import 'models.dart';
import 'services.dart';

const bg = Color(0xFF101418);
const panel = Color(0xFF1B232B);
const teal = Color(0xFF0F766E);
const amber = Color(0xFFFFB020);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: serverUrl, anonKey: publicKey);
  runApp(MaterialApp(
      title: 'Avant-Match',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme:
            ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark),
        scaffoldBackgroundColor: bg,
      ),
      home: const Gate(),
    ));
}

class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (_, __) {
          final user = Supabase.instance.client.auth.currentUser;
          return user == null ? const AuthPage() : Home(key: ValueKey(user.id));
        },
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final oddsKey = TextEditingController();
  final aiKey = TextEditingController();
  final footKey = TextEditingController();
  Map has = {};
  final model = TextEditingController(text: defaultModel);
  final question = TextEditingController();
  final picks = <String, Pick>{};
  List<Match> matches = demoMatches();
  String sport = sports.values.first;
  String answer = '';
  String notice = 'Matchs fictifs. Ajoute ta clé de cotes dans Compte.';
  bool loading = false, thinking = false;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final p = await SharedPreferences.getInstance();
    model.text = p.getString('model') ?? defaultModel;
    try {
      final status = await api('status') as Map;
      if (mounted) setState(() => has = status);
    } catch (e) {
      if (mounted) setState(() => notice = '$e');
    }
    await load();
  }

  Future<void> save() async {
    try {
      await api('save_keys', {
        'odds': oddsKey.text.trim(),
        'ai': aiKey.text.trim(),
        'football': footKey.text.trim(),
      });
      final p = await SharedPreferences.getInstance();
      await p.setString('model', model.text.trim());
      final status = await api('status') as Map;
      if (!mounted) return;
      oddsKey.clear();
      aiKey.clear();
      footKey.clear();
      FocusScope.of(context).unfocus();
      setState(() {
        has = status;
        tab = 0;
      });
      await load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> load() async {
    if (!mounted || has['odds'] != true) return;
    final wanted = sport;
    setState(() => loading = true);
    try {
      final list = await fetchOdds(wanted);
      if (!mounted || wanted != sport) return;
      setState(() {
        matches = list;
        notice = list.isEmpty ? 'Aucun match à venir pour ce championnat.' : '';
      });
    } catch (e) {
      if (!mounted || wanted != sport) return;
      setState(() {
        matches = [];
        notice = '$e';
      });
    }
    setState(() => loading = false);
  }

  Future<void> analyse(String request) async {
    if (has['ai'] != true) {
      setState(() {
        tab = 2;
        answer = 'Ajoute ta clé Gemini gratuite dans Compte.';
      });
      return;
    }
    if (thinking) return;
    final chosen = picks.isEmpty
        ? matches.take(10).map((m) => (m, null as String?))
        : picks.values.map((p) => (p.match, p.outcome as String?));
    final data = [
      for (final (m, outcome) in chosen)
        {
          'league': m.league,
          'home': m.home,
          'away': m.away,
          'odds': m.odds,
          'choice': outcome,
          'bestBookmaker': m.books,
          'marketProbabilityWithoutMargin': {
            for (final e in m.fair.entries)
              e.key: '${(e.value * 100).toStringAsFixed(1)} %'
          },
          'margin': '${m.margin.toStringAsFixed(1)} %',
        }
    ];
    setState(() {
      tab = 2;
      thinking = true;
      answer = '';
    });
    String result;
    try {
      final r = await api('ai',
          {'question': request, 'picks': data, 'model': model.text.trim()});
      result = '${r['text']}';
    } catch (e) {
      result = '$e';
    }
    if (mounted) {
      setState(() {
        answer = result;
        thinking = false;
      });
    }
  }

  Widget oddButton(Match m, String outcome, double odd) {
    final on = picks[m.id]?.outcome == outcome;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: on ? amber : bg,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: () => setState(() =>
                on ? picks.remove(m.id) : picks[m.id] = Pick(m, outcome)),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: DefaultTextStyle(
                style: TextStyle(color: on ? Colors.black : Colors.white),
                child: Column(children: [
                  Text(outcome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12)),
                  Text(odd.toStringAsFixed(2),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget matchesPage() => Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              for (final s in sports.entries)
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: ChoiceChip(
                    label: Text(s.key),
                    selected: sport == s.value,
                    onSelected: (_) {
                      setState(() {
                        sport = s.value;
                        if (has['odds'] == true) matches = [];
                      });
                      load();
                    },
                  ),
                ),
            ],
          ),
        ),
        if (loading) const LinearProgressIndicator(),
        if (notice.isNotEmpty)
          Padding(padding: const EdgeInsets.all(12), child: Text(notice)),
        Expanded(
          child: RefreshIndicator(
            onRefresh: load,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: matches.length,
              itemBuilder: (_, i) {
                final m = matches[i];
                final d = m.start;
                String two(int n) => n.toString().padLeft(2, '0');
                return Container(
                  color: panel,
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.all(9),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${m.league}  ${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white60)),
                        Text('${m.home} - ${m.away}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        Row(children: [
                          for (final o in m.odds.entries)
                            oddButton(m, o.key, o.value)
                        ]),
                        Text(
                            '${m.bookmaker}, marge ${m.margin.toStringAsFixed(1)} %',
                            style: const TextStyle(
                                fontSize: 11, color: Colors.white54)),
                      ]),
                );
              },
            ),
          ),
        ),
      ]);

  Widget slipPage() {
    final total = picks.values.fold(1.0, (t, p) => t * p.odd);
    return ListView(padding: const EdgeInsets.all(12), children: [
      if (picks.isEmpty)
        const Text('Touche une cote pour l\'ajouter à ton coupon.'),
      for (final p in picks.values)
        ListTile(
          tileColor: panel,
          title: Text('${p.outcome} à ${p.odd.toStringAsFixed(2)}'),
          subtitle: Text([
            '${p.match.home} - ${p.match.away}',
            if (p.match.books[p.outcome] != null)
              'Meilleure cote : ${p.match.books[p.outcome]}',
            if (p.match.edge(p.outcome) != null)
              'Marché : ${(p.match.fair[p.outcome]! * 100).toStringAsFixed(1)} %, écart ${p.match.edge(p.outcome)!.toStringAsFixed(1)} %',
          ].join('\n')),
          trailing: IconButton(
            tooltip: 'Retirer',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => picks.remove(p.match.id)),
          ),
        ),
      if (picks.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Cote totale : ${total.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 24, color: amber)),
        Text(
            'Probabilité implicite : ${(100 / total).toStringAsFixed(1)} % (marge incluse)'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => analyse(
              'Analyse en détail ma sélection : avantages, risques, verdict.'),
          child: const Text('Analyser ma sélection'),
        ),
      ],
    ]);
  }

  Widget aiPage() => ListView(padding: const EdgeInsets.all(12), children: [
        OutlinedButton(
          onPressed: thinking
              ? null
              : () => analyse('Quels choix méritent attention ou à éviter ?'),
          child: const Text('Demander conseil'),
        ),
        TextField(
          controller: question,
          decoration: InputDecoration(
            hintText: 'Ta question',
            suffixIcon: IconButton(
              tooltip: 'Envoyer',
              icon: const Icon(Icons.send),
              onPressed: () {
                if (question.text.trim().isNotEmpty) analyse(question.text);
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (thinking) const LinearProgressIndicator(),
        SelectableText(answer),
        const SizedBox(height: 16),
        const Text('L\'IA peut se tromper. Ne mise que ce que tu peux perdre.',
            style: TextStyle(color: Colors.white54, fontSize: 12)),
      ]);

  Widget keyField(TextEditingController c, String kind, String label) =>
      TextField(
          controller: c,
          obscureText: true,
          decoration: InputDecoration(
              labelText: label,
              helperText: has[kind] == true
                  ? 'Enregistrée. Laisse vide pour la garder.'
                  : 'Non enregistrée'));

  Widget accountPage() =>
      ListView(padding: const EdgeInsets.all(12), children: [
        Text(Supabase.instance.client.auth.currentUser?.email ?? ''),
        keyField(oddsKey, 'odds', 'Clé The Odds API'),
        keyField(aiKey, 'ai', 'Clé Gemini'),
        keyField(footKey, 'football', 'Clé football-data.org (forme)'),
        TextField(
            controller: model,
            decoration: const InputDecoration(labelText: 'Modèle Gemini')),
        const SizedBox(height: 16),
        FilledButton(onPressed: save, child: const Text('Enregistrer')),
        TextButton(
            onPressed: () => Supabase.instance.client.auth.signOut(),
            child: const Text('Me déconnecter')),
        TextButton(
            onPressed: () => openPrivacy(context),
            child: const Text('Politique de confidentialité')),
        TextButton(
            onPressed: () => deleteAccount(context),
            child: const Text('Supprimer mon compte')),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: teal, title: const Text('Avant-Match')),
        body: [
          matchesPage,
          slipPage,
          aiPage,
          () => const NewsPage(),
          accountPage
        ][tab](),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            const NavigationDestination(
                icon: Icon(Icons.sports_soccer), label: 'Matchs'),
            NavigationDestination(
                icon: Badge(
                    isLabelVisible: picks.isNotEmpty,
                    label: Text('${picks.length}'),
                    child: const Icon(Icons.receipt_long)),
                label: 'Coupon'),
            const NavigationDestination(
                icon: Icon(Icons.auto_awesome), label: 'IA'),
            const NavigationDestination(
                icon: Icon(Icons.newspaper), label: 'Actu'),
            const NavigationDestination(
                icon: Icon(Icons.person), label: 'Compte'),
          ],
        ),
      );
}
