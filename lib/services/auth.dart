import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import 'api.dart';

class Auth extends ChangeNotifier {
  Map<String, dynamic>? user;

  bool get loggedIn => Api.token != null;
  String get name => toS(user?['name']);
  String get phone => toS(user?['phone']);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString('user');
    if (s != null) {
      try {
        user = Map<String, dynamic>.from(jsonDecode(s) as Map);
      } catch (_) {}
    }
  }

  Future<void> _saveUser() async {
    final p = await SharedPreferences.getInstance();
    if (user == null) {
      await p.remove('user');
    } else {
      await p.setString('user', jsonEncode(user));
    }
  }

  Future<void> _session(dynamic data) async {
    final d = toMap(data);
    await Api.saveToken(toS(d['token']));
    user = toMap(d['user']);
    await _saveUser();
    notifyListeners();
  }

  Future<void> login(String phone, String password) async {
    final d = await Api.post(
        'auth.php', 'login', {'phone': phone, 'password': password});
    await _session(d);
  }

  Future<void> register(String name, String phone, String password) async {
    final d = await Api.post('auth.php', 'register',
        {'name': name, 'phone': phone, 'password': password});
    await _session(d);
  }

  Future<void> updateName(String newName) async {
    await Api.post('auth.php', 'update_profile', {'name': newName});
    user ??= {};
    user!['name'] = newName;
    await _saveUser();
    notifyListeners();
  }

  Future<void> changePassword(String oldPass, String newPass) async {
    await Api.post('auth.php', 'change_password',
        {'old_password': oldPass, 'new_password': newPass});
  }

  Future<void> logout() async {
    try {
      await Api.post('auth.php', 'logout');
    } catch (_) {}
    await clearLocal();
  }

  Future<void> clearLocal() async {
    await Api.saveToken(null);
    user = null;
    await _saveUser();
    notifyListeners();
  }
}
