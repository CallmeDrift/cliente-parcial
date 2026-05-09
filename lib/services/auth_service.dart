import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'dart:io' show Platform;

class AuthService {
  static const String _authTokenKey = 'auth_token';
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000';
    } else {
      return 'http://192.168.1.10:3000';
    }
  }

  Future<void> _storeAuthTokenFromResponse(Map<String, dynamic> decoded) async {
    final token = _extractAuthToken(decoded);
    if (token == null || token.isEmpty) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_authTokenKey, token);
  }

  String? _extractAuthToken(Map<String, dynamic> decoded) {
    final valuesToInspect = <dynamic>[
      decoded['token'],
      decoded['data'] is Map<String, dynamic> ? (decoded['data'] as Map<String, dynamic>)['token'] : null,
    ];

    for (final value in valuesToInspect) {
      if (value is String && value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  Future<String?> getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_authTokenKey);
  }

  Future<List<Map<String, dynamic>>> getUsers() async {
    final uri = Uri.parse('${AuthService.baseUrl}/users');
    final res = await http.get(uri, headers: {'Content-Type': 'application/json'});
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Error ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body);
    if (decoded is List) {
      return decoded.cast<Map<String, dynamic>>();
    }
    if (decoded is Map<String, dynamic>) {
      final dynamic candidates = decoded['users'] ?? decoded['data'] ?? decoded['result'];
      if (candidates is List) {
        return candidates.cast<Map<String, dynamic>>();
      }
    }
    throw Exception('Formato de respuesta inesperado en /users');
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String foto,
    required String nombreCompleto,
    required String telefono,
    required String cargo,
    required String tokenFCM,
  }) async {
    final uri = Uri.parse('${AuthService.baseUrl}/auth/register');
    final body = jsonEncode({
      'email': email,
      'password': password,
      'foto': foto,
      'nombreCompleto': nombreCompleto,
      'telefono': telefono,
      'cargo': cargo,
      'tokenFCM': tokenFCM,
    });

    final res = await http.post(uri, headers: {'Content-Type': 'application/json'}, body: body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      await _storeAuthTokenFromResponse(decoded);
      return decoded;
    } else {
      throw Exception('Error ${res.statusCode}: ${res.body}');
    }
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    required String tokenFCM,
  }) async {
    final uri = Uri.parse('${AuthService.baseUrl}/auth/login');
    final body = jsonEncode({
      'email': email,
      'password': password,
      'tokenFCM': tokenFCM,
    });

    final res = await http.post(uri, headers: {'Content-Type': 'application/json'}, body: body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      await _storeAuthTokenFromResponse(decoded);
      return decoded;
    } else {
      throw Exception('Error ${res.statusCode}: ${res.body}');
    }
  }

  Future<List<String>> getTokensByEmail(String email) async {
    final uri = Uri.parse('${AuthService.baseUrl}/tokens/by-email');
    final body = jsonEncode({'email': email});
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: body,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Error ${res.statusCode}: ${res.body}');
    }
    debugPrint('POST /tokens/by-email => ${res.statusCode}');
    debugPrint('Respuesta /tokens/by-email: ${res.body}');
    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Formato de respuesta inesperado en /tokens/by-email');
    }
    final dynamic rawTokens = decoded['tokens'];
    if (rawTokens is! List) {
      throw Exception('No se encontró la lista de tokens en la respuesta');
    }
    return rawTokens.map((token) => token.toString()).toList();
  }

  final FlutterAppAuth _appAuth = const FlutterAppAuth();
  Map<String, dynamic> _decodeIdToken(String idToken) {
    try {
      final parts = idToken.split('.');
      if (parts.length != 3) {
        debugPrint('Invalid idToken format');
        return {};
      }
      String payload = parts[1];
      final padded = payload + '=' * (4 - payload.length % 4);
      final decoded = utf8.decode(base64Url.decode(padded));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error decoding idToken: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> signInWithGoogle({required String tokenFCM}) async {
    try {
      // Usa flutter_appauth para la autorizacion con PKCE
      const discoveryUrl = 'https://accounts.google.com/.well-known/openid-configuration';
      final clientId = '805963813607-s4glk4spcsiuq748vcfpa9v103a5e64c.apps.googleusercontent.com';

      // Redirect URI for Android e iOS, sufri con ese client id
      final redirectUriAndroid = 'com.googleusercontent.apps.805963813607-s4glk4spcsiuq748vcfpa9v103a5e64c:/oauthredirect';
      final redirectUriIos = 'com.googleusercontent.apps.805963813607-s4glk4spcsiuq748vcfpa9v103a5e64c:/oauthredirect';
      final redirectUri = Platform.isAndroid ? redirectUriAndroid : redirectUriIos;

      final AuthorizationTokenResponse? result = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          clientId,
          redirectUri,
          discoveryUrl: discoveryUrl,
          scopes: ['openid', 'profile', 'email'],
          promptValues: ['consent'],
        ),
      );
      if (result == null) {
        throw Exception('Authorization failed or was cancelled');
      }
      debugPrint('AppAuth result: accessToken=${result.accessToken} idToken=${result.idToken}');

      // Decodea el token para sacar el nombre y correo
      final idTokenClaims = _decodeIdToken(result.idToken ?? '');
      final name = idTokenClaims['name'] as String? ?? '';
      final email = idTokenClaims['email'] as String? ?? '';
      debugPrint('Extracted from idToken: name=$name, email=$email');
      final uri = Uri.parse('${AuthService.baseUrl}/auth/google');
      final body = jsonEncode({
        'name': name,
        'email': email,
        'idToken': result.idToken ?? '',
        'accessToken': result.accessToken ?? '',
        'refreshToken': result.refreshToken ?? '',
        'tokenFCM': tokenFCM,
      });

      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      debugPrint('POST /auth/google => ${res.statusCode}');
      debugPrint('Respuesta /auth/google: ${res.body}');

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        await _storeAuthTokenFromResponse(decoded);
        return decoded;
      } else {
        throw Exception('Error ${res.statusCode}: ${res.body}');
      }
    } catch (e) {
      debugPrint('Error en Google Sign-In (AppAuth): $e');
      rethrow;
    }
  }

  Future<void> signOutGoogle() async {
    debugPrint('Google Sign-Out exitoso');
  }
}

