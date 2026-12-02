import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'push.dart';

class Session extends ChangeNotifier {
  Map<String, dynamic>? user;
  bool loading = true;

  String get role => user?['role'] ?? '';
  String get name => user?['name'] ?? '';
  bool get isLoggedIn => user != null;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    ApiClient.instance.onUnauthorized = () => _clear();
    if (token != null) {
      ApiClient.instance.token = token;
      try {
        user = Map<String, dynamic>.from(await ApiClient.instance.get('/me'));
        Push.register();
      } catch (_) {
        await _clear(notify: false);
      }
    }
    loading = false;
    notifyListeners();
  }

  Future<void> login(String login, String password) async {
    final res = await ApiClient.instance.post('/login', {'login': login, 'password': password});
    await _save(res);
  }

  Future<void> register(Map<String, dynamic> data) async {
    final res = await ApiClient.instance.post('/register', data);
    await _save(res);
  }

  Future<void> refresh() async {
    user = Map<String, dynamic>.from(await ApiClient.instance.get('/me'));
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await ApiClient.instance.post('/logout');
    } catch (_) {}
    await _clear();
  }

  Future<void> _save(dynamic res) async {
    ApiClient.instance.token = res['token'];
    user = Map<String, dynamic>.from(res['user']);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', res['token']);
    notifyListeners();
    Push.register();
  }

  Future<void> _clear({bool notify = true}) async {
    ApiClient.instance.token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    if (notify) notifyListeners();
  }
}
