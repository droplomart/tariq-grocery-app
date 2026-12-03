import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/api.dart';
import '../services/auth.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isRegister = false;
  bool loading = false;
  bool hide = true;
  final name = TextEditingController();
  final phone = TextEditingController();
  final pass = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (isRegister && name.text.trim().length < 2) {
      return showMsg(context, 'Please enter your name');
    }
    if (phone.text.trim().length < 9) {
      return showMsg(context, 'Please enter your mobile number');
    }
    if (pass.text.length < 6) {
      return showMsg(context, 'Password must be at least 6 characters');
    }
    setState(() => loading = true);
    final auth = context.read<Auth>();
    try {
      if (isRegister) {
        await auth.register(name.text.trim(), phone.text.trim(), pass.text);
      } else {
        await auth.login(phone.text.trim(), pass.text);
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.shopping_basket, size: 64, color: green),
          const SizedBox(height: 8),
          Text(StoreData.name,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(isRegister ? 'Create your account' : 'Login to your account',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 28),
          if (isRegister) ...[
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Your name', prefixIcon: Icon(Icons.person_outline)),
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Mobile number',
              hintText: '05XXXXXXXX',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: pass,
            obscureText: hide,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: () => setState(() => hide = !hide),
                icon: Icon(hide ? Icons.visibility_off : Icons.visibility),
              ),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: loading ? null : _submit,
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(isRegister ? 'Create account' : 'Login',
                      style: const TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() => isRegister = !isRegister),
            child: Text(isRegister
                ? 'Already have an account? Login'
                : 'New customer? Create account'),
          ),
        ],
      ),
    );
  }
}
