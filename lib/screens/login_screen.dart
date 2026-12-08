import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false; // false = entrar, true = criar conta
  bool _consent = false, _loading = false, _showPassword = false;
  String? _error, _info;

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;

    if (email.isEmpty || !email.contains('@')) {
      setState(() { _error = 'Digite um e-mail válido.'; _info = null; });
      return;
    }
    if (password.length < 6) {
      setState(() { _error = 'A senha precisa ter pelo menos 6 caracteres.'; _info = null; });
      return;
    }

    setState(() { _loading = true; _error = null; _info = null; });
    try {
      if (_creating) {
        final res = await supa.auth.signUp(email: email, password: password);
        if (res.session == null && mounted) {
          // "Confirm email" está ligado no Supabase
          setState(() => _info =
          'Conta criada! Abra o link que enviamos para o seu e-mail e depois volte e entre.');
        }
      } else {
        await supa.auth.signInWithPassword(email: email, password: password);
      }
      // Se deu certo, o Shell percebe o login sozinho e troca para o perfil.
    } on AuthException catch (e) {
      setState(() => _error = _translate(e.message));
    } catch (_) {
      setState(() => _error = 'Sem conexão. Tente de novo em instantes.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _translate(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('invalid login')) return 'E-mail ou senha incorretos.';
    if (m.contains('already registered')) return 'Este e-mail já tem conta. Toque em "Entrar".';
    if (m.contains('not confirmed')) return 'Confirme seu e-mail pelo link que enviamos.';
    if (m.contains('rate limit')) return 'Muitas tentativas. Espere um pouco e tente de novo.';
    if (m.contains('password')) return 'Senha inválida. Use pelo menos 6 caracteres.';
    return 'Erro: $msg';;
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = !_loading && (!_creating || _consent);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(_creating ? 'Criar conta' : 'Entrar',
          style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      TextField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: const InputDecoration(labelText: 'E-mail'),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _password,
        obscureText: !_showPassword,
        autofillHints: const [AutofillHints.password],
        decoration: InputDecoration(
          labelText: 'Senha',
          helperText: _creating ? 'Mínimo de 6 caracteres' : null,
          suffixIcon: IconButton(
            tooltip: _showPassword ? 'Esconder senha' : 'Mostrar senha',
            icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _showPassword = !_showPassword),
          ),
        ),
      ),
      if (_creating)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _consent,
          onChanged: (v) => setState(() => _consent = v ?? false),
          title: const Text(
              'Aceito que meu nome, serviço, bairro e telefone apareçam para outras pessoas.'),
        ),
      const SizedBox(height: 14),
      FilledButton(
        onPressed: canSubmit ? _submit : null,
        child: Text(_creating ? 'Criar conta' : 'Entrar'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => setState(() {
          _creating = !_creating;
          _error = null;
          _info = null;
        }),
        child: Text(_creating ? 'Já tenho conta. Entrar' : 'Não tenho conta. Criar agora'),
      ),
      if (_error != null)
        Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (_info != null) Text(_info!),
    ]);
  }
}