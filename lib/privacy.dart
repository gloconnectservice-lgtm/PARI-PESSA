import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const privacyText = '''
Politique de confidentialité d'Avant-Match (version de test)
Dernière mise à jour : 31 décembre 2026
Responsable et contact : [TON NOM], [TON E-MAIL]

Données enregistrées : adresse e-mail, mot de passe (stocké sous forme hachée), déclaration d'âge, clés API (chiffrées), cotes mises en cache et nombre de demandes à l'IA par jour. Le serveur garde aussi des journaux techniques. Sur le téléphone : la session de connexion et le modèle d'IA choisi.

Usage : faire fonctionner ton compte, afficher les cotes et les actualités, produire les analyses et limiter les abus. Aucune publicité, aucune revente.

Services utilisés : Supabase (hébergement à Paris, comptes), The Odds API (cotes, avec ta clé), football-data.org (résultats, avec ta clé), Google Actualités (titres, noms d'équipes recherchés) et Google Gemini (matchs, choix et question, avec ta clé). Avec l'offre gratuite de Gemini, Google peut utiliser ces contenus pour améliorer ses produits et des personnes peuvent les relire. N'écris aucune information personnelle dans tes questions.

Durée : les données restent jusqu'à la suppression du compte. Des copies techniques peuvent subsister temporairement chez les prestataires.

Suppression : Compte, puis Supprimer mon compte. Le compte, les clés, le cache et les compteurs sont effacés. Les clés restent actives chez leurs fournisseurs : révoque-les sur leurs sites. Tu peux aussi demander la suppression à l'adresse de contact.

Tes droits : accès, correction et suppression, sur demande à l'adresse de contact.

Application réservée aux personnes de 18 ans ou plus. Aucun pari n'y est pris.
''';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Confidentialité')),
        body: const SingleChildScrollView(
            padding: EdgeInsets.all(16), child: Text(privacyText)),
      );
}

void openPrivacy(BuildContext context) => Navigator.push(
    context, MaterialPageRoute<void>(builder: (_) => const PrivacyPage()));

Future<void> deleteAccount(BuildContext context) async {
  final password = TextEditingController();
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Supprimer mon compte'),
      content: TextField(
          controller: password,
          obscureText: true,
          decoration: const InputDecoration(
              labelText: 'Mot de passe', helperText: 'Action définitive')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler')),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Supprimer')),
      ],
    ),
  );
  if (ok != true) return;
  final client = Supabase.instance.client;
  try {
    await client.functions
        .invoke('delete-account', body: {'password': password.text});
  } on FunctionException catch (e) {
    final d = e.details;
    messenger.showSnackBar(SnackBar(
        content: Text(d is Map ? '${d['error']}' : 'Suppression impossible.')));
    return;
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Connexion impossible. Réessaie.')));
    return;
  }
  messenger.showSnackBar(const SnackBar(content: Text('Compte supprimé.')));
  try {
    await client.auth.signOut(scope: SignOutScope.local);
  } catch (_) {}
}
