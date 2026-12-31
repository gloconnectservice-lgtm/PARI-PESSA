import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

// Adresse et clé publique : elles peuvent figurer dans l'application.
const serverUrl = 'https://zvaszgwjdemtuckvytvx.supabase.co';
const publicKey = 'sb_publishable_qFyjlIabvaJs2G1d-EZtjw_V-eAl6Ob';

const sports = {
  'Ligue 1': 'soccer_france_ligue_one',
  'Premier League': 'soccer_epl',
  'Champions League': 'soccer_uefa_champs_league',
  'NBA': 'basketball_nba',
  'NFL': 'americanfootball_nfl',
  'MLB': 'baseball_mlb',
};

const defaultModel = 'gemini-3.5-flash-lite';

Future<dynamic> api(String action,
    [Map<String, dynamic> data = const {}]) async {
  try {
    final r = await Supabase.instance.client.functions
        .invoke('api', body: {'action': action, ...data}).timeout(
            const Duration(seconds: 90));
    return r.data;
  } on FunctionException catch (e) {
    final d = e.details;
    throw d is Map && d['error'] != null
        ? '${d['error']}'
        : 'Serveur indisponible (${e.status}).';
  } catch (_) {
    throw 'Connexion impossible. Réessaie.';
  }
}

Future<List<Match>> fetchOdds(String sport) async =>
    (await api('odds', {'sport': sport}) as List)
        .map((e) => Match.fromJson(e))
        .whereType<Match>()
        .where((m) => m.start.isAfter(DateTime.now()))
        .toList();
