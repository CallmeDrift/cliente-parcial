import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/message.dart';
import 'auth_service.dart';

class MessageService {
  static final MessageService _instance = MessageService._internal();
  late SharedPreferences _prefs;

  static const String _messagesKey = 'messages';
  static const String _currentUserEmailKey = 'current_user_email';
  static const String _currentUserNameKey = 'current_user_name';

  late String _firebaseToken;

  MessageService._internal() {
    _firebaseToken = 'sin_token';
  }

  void setFirebaseToken(String token) {
    _firebaseToken = token;
  }

  factory MessageService() {
    return _instance;
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> setCurrentUserEmail(String email) async {
    await _prefs.setString(_currentUserEmailKey, email);
  }

  Future<void> setCurrentUserName(String name) async {
    await _prefs.setString(_currentUserNameKey, name);
  }

  Future<void> setCurrentUserNameFromAuthResponse(Map<String, dynamic> decoded) async {
    final name = _extractDisplayName(decoded);
    if (name.isNotEmpty) {
      await setCurrentUserName(name);
    }
  }
  String getCurrentUserEmail() {
    return _prefs.getString(_currentUserEmailKey) ?? 'Sin email';
  }

  String getCurrentUserName() {
    return _prefs.getString(_currentUserNameKey) ?? 'Sin nombre';
  }

  String _extractDisplayName(Map<String, dynamic> decoded) {
    final candidates = <dynamic>[
      decoded['nombre'],
      decoded['data'] is Map<String, dynamic> ? (decoded['data'] as Map<String, dynamic>)['nombre'] : null,
      decoded['user'] is Map<String, dynamic> ? (decoded['user'] as Map<String, dynamic>)['nombre'] : null,
    ];

    for (final candidate in candidates) {
      final value = candidate?.toString().trim();
      if (value != null && value.isNotEmpty) {
        return value;
      }
    }

    return '';
  }

  String _displayNameFromEmail(String email) {
    final localPart = email.split('@').first.trim();
    return localPart.isEmpty ? 'Sin nombre' : localPart;
  }

  Future<Map<String, dynamic>> sendMessage({
    required String title,
    required String body,
    required String senderName,
    required String senderEmail,
    required String recipientName,
    required String recipientEmail,
    required String deviceToken,
  }) async {
    try {
      final authToken = await AuthService().getAuthToken();
      if (authToken == null || authToken.isEmpty) {
        throw Exception('No hay una sesion autenticada para enviar el mensaje');
      }

      final uri = Uri.parse('${AuthService.baseUrl}/messages/send');
      final requestBody = jsonEncode({
        'titulo': title,
        'cuerpo': body,
        'id_destinatario': recipientEmail,
        'extra': {
          'tipo': 'chat',
          'pantalla': 'principal',
          'senderName': senderName,
          'senderEmail': senderEmail,
          'recipientName': recipientName,
          'recipientEmail': recipientEmail,
          'deviceToken': deviceToken,
        },
      });

      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: requestBody,
      );

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('Error ${res.statusCode}: ${res.body}');
      }

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      await _saveOutgoingMessageFromResponse(
        title: title,
        body: body,
        senderName: senderName,
        senderEmail: senderEmail,
        recipientName: recipientName,
        recipientEmail: recipientEmail,
        deviceToken: deviceToken,
        response: decoded,
      );

      debugPrint('=== MENSAJE ENVIADO ===');
      debugPrint('Titulo: $title');
      debugPrint('Cuerpo: $body');
      debugPrint('De: $senderEmail');
      debugPrint('Para: $recipientEmail');
      debugPrint('Token dispositivo: $deviceToken');
      debugPrint('Respuesta backend: ${jsonEncode(decoded)}');
      debugPrint('=======================');

      return decoded;
    } catch (e) {
      debugPrint('Error al enviar mensaje: $e');
      rethrow;
    }
  }

  Future<void> saveIncomingMessageFromRemoteMessage(RemoteMessage message) async {
    final data = message.data;
    final title = message.notification?.title ?? data['title']?.toString() ?? 'Nuevo mensaje';
    final body = message.notification?.body ?? data['body']?.toString() ?? '';
    final senderEmail = data['senderEmail']?.toString() ?? data['fromEmail']?.toString() ?? 'Sin remitente';
    final senderName = data['senderName']?.toString().trim().isNotEmpty == true
        ? data['senderName'].toString()
        : _displayNameFromEmail(senderEmail);
    final recipientName = data['recipientName']?.toString().trim().isNotEmpty == true
        ? data['recipientName'].toString()
        : getCurrentUserName();
    final recipientEmail = data['recipientEmail']?.toString() ?? getCurrentUserEmail();
    final deviceToken = data['deviceToken']?.toString() ?? _firebaseToken;
    final firebaseResponse = data.isEmpty ? null : jsonEncode(data);

    await saveIncomingMessage(
      title: title,
      body: body,
      senderName: senderName,
      senderEmail: senderEmail,
      recipientName: recipientName,
      recipientEmail: recipientEmail,
      deviceToken: deviceToken,
      firebaseResponse: firebaseResponse,
      timestamp: DateTime.now(),
    );
  }

  Future<void> saveIncomingMessage({
    required String title,
    required String body,
    required String senderName,
    required String senderEmail,
    required String recipientName,
    required String recipientEmail,
    required String deviceToken,
    String? firebaseResponse,
    DateTime? timestamp,
  }) async {
    final message = Message(
      title: title,
      body: body,
      senderName: senderName,
      senderEmail: senderEmail,
      recipientName: recipientName,
      recipientEmail: recipientEmail,
      deviceToken: deviceToken,
      firebaseResponse: firebaseResponse,
      timestamp: timestamp ?? DateTime.now(),
    );

    await _saveMessage(message);
  }

  Future<void> _saveOutgoingMessageFromResponse({
    required String title,
    required String body,
    required String senderName,
    required String senderEmail,
    required String recipientName,
    required String recipientEmail,
    required String deviceToken,
    required Map<String, dynamic> response,
  }) async {
    final rawResults = response['results'];

    if (rawResults is List && rawResults.isNotEmpty) {
      for (final rawResult in rawResults) {
        if (rawResult is! Map) {
          continue;
        }

        final result = Map<String, dynamic>.from(rawResult);
        final token = result['token']?.toString().trim();
        final timestamp = DateTime.tryParse(result['timestamp']?.toString() ?? '') ?? DateTime.now();
        final firebaseResponse = result['fcmResult'] != null
            ? jsonEncode(result['fcmResult'])
            : result['error']?.toString();

        await _saveMessage(
          Message(
            title: title,
            body: body,
            senderName: senderName,
            senderEmail: senderEmail,
            recipientName: recipientName,
            recipientEmail: recipientEmail,
            deviceToken: token != null && token.isNotEmpty ? token : deviceToken,
            firebaseResponse: firebaseResponse,
            timestamp: timestamp,
          ),
        );
      }
      return;
    }

    await _saveMessage(
      Message(
        title: title,
        body: body,
        senderName: senderName,
        senderEmail: senderEmail,
        recipientName: recipientName,
        recipientEmail: recipientEmail,
        deviceToken: deviceToken,
        firebaseResponse: jsonEncode(response),
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> _saveMessage(Message message) async {
    final messages = _getMessagesJson();
    messages.add(jsonEncode(message.toMap()));
    await _prefs.setStringList(_messagesKey, messages);
  }

  Future<List<Message>> getReceivedMessages() async {
    final currentUserEmail = getCurrentUserEmail();
    final messagesJson = _getMessagesJson();

    final messages = messagesJson
        .map((json) => Message.fromMap(jsonDecode(json)))
        .where((msg) => msg.recipientEmail == currentUserEmail)
        .toList();

    messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return messages;
  }

  Future<List<Message>> getSentMessages() async {
    final currentUserEmail = getCurrentUserEmail();
    final messagesJson = _getMessagesJson();

    final messages = messagesJson
        .map((json) => Message.fromMap(jsonDecode(json)))
        .where((msg) => msg.senderEmail == currentUserEmail)
        .toList();

    messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return messages;
  }

  List<String> _getMessagesJson() {
    return _prefs.getStringList(_messagesKey) ?? [];
  }

  Future<void> deleteMessage(Message message) async {
    final messages = _getMessagesJson();
    messages.removeWhere((json) {
      final msg = Message.fromMap(jsonDecode(json));
      return msg.senderEmail == message.senderEmail &&
          msg.recipientEmail == message.recipientEmail &&
          msg.timestamp == message.timestamp;
    });
    await _prefs.setStringList(_messagesKey, messages);
  }

  Future<void> clearMessages() async {
    await _prefs.remove(_messagesKey);
  }
}
