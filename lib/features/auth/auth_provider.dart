import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import 'auth_models.dart';

class AuthProvider extends ChangeNotifier {
  final _api = ApiClient();

  AuthUser? _user;
  String? _accessToken;
  String? _refreshToken;
  bool _loading = false;
  String? _error;

  AuthUser? get user => _user;
  String? get accessToken => _accessToken;
  bool get isAuthenticated => _user != null && _accessToken != null;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> login(String email, String password) async {
    try {
      _loading = true;
      _error = null;
      notifyListeners();

      final res = await _api.dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final data = res.data as Map<String, dynamic>;
      _user = AuthUser.fromJson(data['user']);
      _accessToken = data['accessToken'] as String;
      _refreshToken = data['refreshToken'] as String?;
      _api.setAccessToken(_accessToken);

      _loading = false;
      notifyListeners();
    } catch (e) {
      _loading = false;
      _error = 'Falha ao autenticar. Verifique suas credenciais.';
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void logout() {
    _user = null;
    _accessToken = null;
    _refreshToken = null;
    _api.setAccessToken(null);
    notifyListeners();
  }
}
