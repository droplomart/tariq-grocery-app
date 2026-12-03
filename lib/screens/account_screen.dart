import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/api.dart';
import '../services/auth.dart';
import '../widgets/common.dart';
import 'addresses_screen.dart';
import 'login_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _editName(BuildContext context, Auth auth) async {
    final c = TextEditingController(text: auth.name);
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(d, c.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    if (v == null || v.isEmpty) return;
    try {
      await auth.updateName(v);
    } on ApiException catch (e) {
      if (context.mounted) showMsg(context, e.message);
    }
  }

  Future<void> _changePassword(BuildContext context, Auth auth) async {
    final oldC = TextEditingController();
    final newC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Change password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: oldC,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current password')),
            const SizedBox(height: 12),
            TextField(
                controller: newC,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Change')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await auth.changePassword(oldC.text, newC.text);
      if (context.mounted) showMsg(context, 'Password changed');
    } on ApiException catch (e) {
      if (context.mounted) showMsg(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<Auth>();
    final green = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        children: [
          if (auth.loggedIn) ...[
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: green,
                    child: Text(
                      auth.name.isEmpty ? '?' : auth.name[0].toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(auth.name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('+${auth.phone}',
                            style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                  IconButton(
                      onPressed: () => _editName(context, auth),
                      icon: const Icon(Icons.edit_outlined)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              color: Colors.white,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('My addresses'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const AddressesScreen())),
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Change password'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _changePassword(context, auth),
                  ),
                ],
              ),
            ),
          ] else
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.account_circle_outlined,
                      size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  const Text('Login to order and track your deliveries'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const LoginScreen())),
                    child: const Text('Login / Register'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Container(
            color: Colors.white,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.storefront, color: green),
                  title: Text(StoreData.name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text([
                    if (StoreData.address.isNotEmpty) StoreData.address,
                    if (StoreData.openTime.isNotEmpty)
                      'Open ${StoreData.openTime} - ${StoreData.closeTime}',
                  ].join('\n')),
                ),
                if (StoreData.phone.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.call_outlined),
                    title: const Text('Call store'),
                    subtitle: Text(StoreData.phone),
                    onTap: () => openUrl(context, 'tel:${StoreData.phone}'),
                  ),
                if (StoreData.whatsapp.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.chat_outlined),
                    title: const Text('WhatsApp'),
                    subtitle: Text(StoreData.whatsapp),
                    onTap: () => openUrl(
                        context, 'https://wa.me/${waNumber(StoreData.whatsapp)}'),
                  ),
              ],
            ),
          ),
          if (auth.loggedIn) ...[
            const SizedBox(height: 10),
            Container(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Logout', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Logout?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(d, false),
                            child: const Text('No')),
                        TextButton(
                            onPressed: () => Navigator.pop(d, true),
                            child: const Text('Logout')),
                      ],
                    ),
                  );
                  if (yes == true) auth.logout();
                },
              ),
            ),
          ],
          const SizedBox(height: 24),
          Center(
            child: Text('Version 1.0.0',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
