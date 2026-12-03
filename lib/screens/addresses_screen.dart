import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api.dart';
import '../widgets/common.dart';
import 'address_form_screen.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  List<Address> list = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = await Api.get('address.php', {'action': 'list'});
      if (!mounted) return;
      setState(() {
        list = toList(d).map((e) => Address.fromJson(toMap(e))).toList();
        loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          loading = false;
        });
      }
    }
  }

  Future<void> _open([Address? a]) async {
    final r = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => AddressFormScreen(address: a)));
    if (r == true) _load();
  }

  Future<void> _delete(Address a) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this address?'),
        content: Text(a.full),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false), child: const Text('No')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await Api.post('address.php', 'delete', {'id': a.id});
      _load();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (error != null) {
      body = ErrorView(message: error!, onRetry: _load);
    } else if (list.isEmpty) {
      body = const EmptyView(
          icon: Icons.location_off_outlined, text: 'No saved addresses yet');
    } else {
      body = ListView(
        padding: const EdgeInsets.all(12),
        children: list
            .map((a) => Card(
                  elevation: 0,
                  color: Colors.white,
                  child: ListTile(
                    onTap: () => _open(a),
                    leading: Icon(
                      a.label == 'Work'
                          ? Icons.work_outline
                          : (a.label == 'Home'
                              ? Icons.home_outlined
                              : Icons.place_outlined),
                    ),
                    title: Text(a.label),
                    subtitle: Text(a.inArea
                        ? a.full
                        : '${a.full}\nOutside delivery area'),
                    trailing: IconButton(
                      onPressed: () => _delete(a),
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                  ),
                ))
            .toList(),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My addresses')),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add address'),
      ),
    );
  }
}
