import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import '../app_navigation.dart';
import '../firebase/firebase_options.dart';
import 'message_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await MessageService().initialize();
  await MessageService().saveIncomingMessageFromRemoteMessage(message);
}

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();

  late String _fcmToken;
  final _firebaseMessaging = FirebaseMessaging.instance;

  FirebaseService._internal();

  factory FirebaseService() {
    return _instance;
  }

  String get fcmToken => _fcmToken;

  void _navigateToPrincipal() {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) {
      Future.delayed(const Duration(milliseconds: 200), _navigateToPrincipal);
      return;
    }

    navigator.pushNamedAndRemoveUntil('/users', (route) => false);
  }

  Future<void> _persistIncomingMessage(RemoteMessage message) async {
    try {
      MessageService().setFirebaseToken(_fcmToken);
      await MessageService().saveIncomingMessageFromRemoteMessage(message);
    } catch (e) {
      debugPrint('Error guardando mensaje entrante: $e');
    }
  }

  Future<void> initializeNotifications() async {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        provisional: false,
        sound: true,
      );

      await _firebaseMessaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _firebaseMessaging.onTokenRefresh.listen((token) {
        _fcmToken = token;
        debugPrint('FCM Token actualizado: $_fcmToken');
      });

      FirebaseMessaging.onMessage.listen((message) async {
        await _persistIncomingMessage(message);
        debugPrint('Notificacion recibida en foreground: ${message.messageId}');
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) async {
        await _persistIncomingMessage(message);
        _navigateToPrincipal();
      });

      final initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        await _persistIncomingMessage(initialMessage);
        _navigateToPrincipal();
      }

      _fcmToken = await _firebaseMessaging.getToken() ?? 'sin_token';
      debugPrint('FCM Token: $_fcmToken');
    } catch (e) {
      debugPrint('Error inicializando Firebase Messaging: $e');
      _fcmToken = 'sin_token';
    }
  }
}
