import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final email = TextEditingController();
  final code = TextEditingController();
  final password = TextEditingController();
  bool sent = false, verified = false, busy = false;
  String message = '';

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await action();
    } on AuthException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Connexion impossible. Réessaie.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> send() => run(() async {
        await Supabase.instance.client.auth
            .resetPasswordForEmail(email.text.trim());
        sent = true;
        message = 'Si ce compte existe, un code a été envoyé par e-mail.';
      });

  Future<void> change() => run(() async {
        final auth = Supabase.instance.client.auth;
        if (!verified) {
          await auth.verifyOTP(
              email: email.text.trim(),
              token: code.text.trim(),
              type: OtpType.recovery);
          verified = true;
        }
        await auth.updateUser(UserAttributes(password: password.text));
        if (mounted) Navigator.pop(context);
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mot de passe oublié')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-mail')),
          if (sent) ...[
            TextField(
                controller: code,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Code reçu par e-mail')),
            TextField(
                controller: password,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Nouveau mot de passe')),
          ],
          const SizedBox(height: 12),
          FilledButton(
              onPressed: busy ? null : (sent ? change : send),
              child: Text(sent ? 'Changer le mot de passe' : 'Recevoir un code')),
          Text(message),
        ]),
      );
}
