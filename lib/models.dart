class Match {
  Match(this.id, this.league, this.home, this.away, this.start, this.odds,
      this.bookmaker,
      {this.fair = const {}, this.books = const {}, this.avgMargin});

  final String id, league, home, away, bookmaker;
  final DateTime start;
  final Map<String, double> odds; // issue -> meilleure cote
  final Map<String, double> fair; // probabilité moyenne sans marge
  final Map<String, String> books; // issue -> bookmaker le mieux-disant
  final double? avgMargin;

  double get margin =>
      avgMargin ?? (odds.values.fold(0.0, (s, o) => s + 1 / o) - 1) * 100;

  /// Écart en % entre la meilleure cote et la moyenne du marché.
  double? edge(String o) =>
      fair[o] == null ? null : (odds[o]! * fair[o]! - 1) * 100;

  static Match? fromJson(Map<String, dynamic> j) {
    final best = <String, double>{};
    final books = <String, String>{};
    final fair = <String, double>{};
    var count = 0;
    var margins = 0.0;
    for (final b in (j['bookmakers'] as List? ?? [])) {
      for (final m in (b['markets'] as List? ?? [])) {
        if (m['key'] != 'h2h') continue;
        final odds = <String, double>{
          for (final o in m['outcomes'])
            (o['name'] == 'Draw' ? 'Nul' : o['name'] as String):
                (o['price'] as num).toDouble()
        };
        if (count > 0 &&
            (odds.length != best.length ||
                !odds.keys.every(best.containsKey))) {
          continue;
        }
        final total = odds.values.fold(0.0, (s, o) => s + 1 / o);
        for (final e in odds.entries) {
          fair[e.key] = (fair[e.key] ?? 0) + 1 / e.value / total;
          if (e.value > (best[e.key] ?? 0)) {
            best[e.key] = e.value;
            books[e.key] = '${b['title']}';
          }
        }
        margins += (total - 1) * 100;
        count++;
      }
    }
    if (count == 0) return null;
    return Match(
        j['id'],
        j['sport_title'],
        j['home_team'],
        j['away_team'],
        DateTime.parse(j['commence_time']).toLocal(),
        best,
        '$count bookmaker(s), meilleures cotes',
        fair: count > 1 ? {for (final e in fair.entries) e.key: e.value / count} : const {},
        books: books,
        avgMargin: margins / count);
  }
}

class Pick {
  Pick(this.match, this.outcome);
  final Match match;
  final String outcome;
  double get odd => match.odds[outcome]!;
}

List<Match> demoMatches() {
  final t = DateTime.now().add(const Duration(days: 1));
  return [
    Match('d1', 'Football (démo)', 'Lions du Port', 'Étoile Nord', t,
        {'Lions du Port': 2.10, 'Nul': 3.30, 'Étoile Nord': 3.40}, 'Fictif'),
    Match('d2', 'Basket (démo)', 'Comètes', 'Titans', t,
        {'Comètes': 1.65, 'Titans': 2.25}, 'Fictif'),
  ];
}
