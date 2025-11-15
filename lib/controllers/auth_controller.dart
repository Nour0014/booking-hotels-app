import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/user.dart';

class AuthController extends ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  String? _authError;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get authError => _authError;

  // Try these URLs in order:
  final List<String> baseUrls = [
    'http://10.0.2.2:3000/api', // Android emulator
    'http://192.168.56.1:3000/api', // Your current IP
    'http://localhost:3000/api', // Localhost
  ];

  // 🔐 LOGIN - IMPROVED VERSION
  Future<bool> login(String username, String password) async {
    _authError = null;
    _isLoading = true;
    notifyListeners();

    // Test each URL until one works
    for (String baseUrl in baseUrls) {
      try {
        print('🔄 Trying URL: $baseUrl/login');

        final response = await http.post(
          Uri.parse('$baseUrl/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        ).timeout(Duration(seconds: 10));

        print('📡 Response status: ${response.statusCode}');
        print('📡 Response body: ${response.body}');

        if (response.statusCode == 200) {
          final userData = jsonDecode(response.body);
          print('✅ Login successful, user data: $userData');

          _currentUser = User.fromJson(userData);
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          final errorData = jsonDecode(response.body);
          final message = errorData['message'] ?? 'Identifiants invalides (${response.statusCode})';
          _authError = message;
          print('❌ Login failed: $message');
        }
      } catch (e) {
        print('❌ Network error with $baseUrl: $e');
        // Continue to next URL
        continue;
      }
    }

    // If all URLs failed
    _authError = 'Erreur réseau: Impossible de se connecter au serveur';
    _isLoading = false;
    notifyListeners();
    return false;
  }

  // Temporary mock login for testing - UNCOMMENT THIS TO TEST
  /*
  Future<bool> login(String username, String password) async {
    _authError = null;
    _isLoading = true;
    notifyListeners();

    // Simulate network delay
    await Future.delayed(Duration(seconds: 2));

    // Mock successful login for testing
    if (username.isNotEmpty && password.isNotEmpty) {
      _currentUser = User(
        id: '1',
        name: username,
        email: '$username@example.com',
        isAdmin: username.toLowerCase().contains('admin'),
      );
      print('✅ Mock login successful for user: $username');
      _isLoading = false;
      notifyListeners();
      return true;
    } else {
      _authError = 'Veuillez entrer un nom d\'utilisateur et un mot de passe';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  */

  // 🔄 FORGOT PASSWORD
  Future<bool> forgotPassword(String email) async {
    _authError = null;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${baseUrls[0]}/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) return true;

      final message = jsonDecode(response.body)['message'] ?? 'Échec de la réinitialisation';
      _authError = message;
      return false;
    } catch (e) {
      _authError = 'Erreur réseau: $e';
      debugPrint('Forgot password error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    _authError = null;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${baseUrls[0]}/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'code': code,
          'newPassword': newPassword,
        }),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) return true;

      final message = jsonDecode(response.body)['message'] ?? 'Échec';
      _authError = message;
      return false;
    } catch (e) {
      _authError = 'Erreur réseau: $e';
      debugPrint('Reset password error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _authError = null;
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}