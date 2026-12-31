import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'password.dart';
import 'privacy.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool signup = false, adult = false, busy = false;
  String message = '';

  Future<void> submit() async {
    if (signup && !adult) {
      setState(() => message = 'Confirme que tu as 18 ans ou plus.');
      return;
    }
    setState(() {
      busy = true;
      message = '';
    });
    final auth = Supabase.instance.client.auth;
    var result = '';
    try {
      if (signup) {
        final r = await auth.signUp(
            email: email.text.trim(),
            password: password.text,
            data: {'adult': true});
        if (r.session == null) {
          result = 'Ouvre le lien reçu par e-mail, puis connecte-toi.';
        }
      } else {
        await auth.signInWithPassword(
            email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) {
      result = e.message;
    } catch (_) {
      result = 'Connexion impossible. Réessaie.';
    }
    if (mounted) {
      setState(() {
        busy = false;
        message = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Avant-Match')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-mail')),
          TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Mot de passe (6 caractères minimum)')),
          if (signup)
            CheckboxListTile(
                value: adult,
                onChanged: (v) => setState(() => adult = v ?? false),
                title: const Text('J\'ai 18 ans ou plus')),
          const SizedBox(height: 12),
          FilledButton(
              onPressed: busy ? null : submit,
              child: Text(signup ? 'Créer mon compte' : 'Me connecter')),
          TextButton(
              onPressed: () => setState(() => signup = !signup),
              child: Text(signup ? 'J\'ai déjà un compte' : 'Créer un compte')),
          if (!signup)
            TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => const PasswordPage())),
                child: const Text('Mot de passe oublié ?')),
          TextButton(
              onPressed: () => openPrivacy(context),
              child: const Text('Politique de confidentialité')),
          Text(message),
        ]),
      );
}
