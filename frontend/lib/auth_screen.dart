import 'package:flutter/material.dart';
import 'api.dart';
import 'common.dart';

/// Returns true if the user is logged in (opens the login screen if needed).
Future<bool> requireLogin(BuildContext context) async {
  if (Api.token != null) return true;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
  return Api.token != null;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  bool _register = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      if (_register) {
        await Api.register(
            _name.text.trim(), _email.text.trim(), _password.text,
            _phone.text.trim());
      } else {
        await Api.login(_email.text.trim(), _password.text);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label,
      {bool hide = false, TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          obscureText: hide,
          keyboardType: type,
          decoration: InputDecoration(
              labelText: label, border: const OutlineInputBorder()),
          validator: (v) =>
          (v == null || v
              .trim()
              .isEmpty) ? 'Enter $label' : null,
        ),
      );

  @override
  Widget build(BuildContext context) =>
      Scaffold(
        appBar: AppBar(title: Text(_register ? 'Register' : 'Login')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (_register) _field(_name, 'Name'),
            _field(_email, 'Email', type: TextInputType.emailAddress),
            _field(_password, 'Password', hide: true),
            if (_register) _field(_phone, 'Phone', type: TextInputType.phone),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Please wait…' : (_register
                  ? 'Create account'
                  : 'Login')),
            ),
            TextButton(
              onPressed: _busy ? null : () =>
                  setState(() => _register = !_register),
              child: Text(_register
                  ? 'Already have an account? Login'
                  : 'New user? Register'),
            ),
          ]),
        ),
      );
}