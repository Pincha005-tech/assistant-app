import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Pont vers le service Android NovaNotificationListener.
/// Nova ne peut pas activer cet accès elle-même : seul l'utilisateur le peut,
/// dans les réglages Android.
abstract class NotificationAccess {
  const NotificationAccess();

  /// Vrai si l'utilisateur a autorisé Nova dans « Accès aux notifications ».
  Future<bool> isGranted();

  /// Ouvre l'écran Android où l'utilisateur autorise (ou retire) l'accès.
  Future<void> openSettings();
}

class AndroidNotificationAccess extends NotificationAccess {
  const AndroidNotificationAccess();

  static const _channel = MethodChannel('nova/notification_access');

  bool get _supported => !kIsWeb && Platform.isAndroid;

  @override
  Future<bool> isGranted() async {
    if (!_supported) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('isGranted') ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    if (!_supported) {
      return;
    }
    await _channel.invokeMethod<void>('openSettings');
  }
}

/// Pour les tests et les plateformes sans collecteur.
class UnsupportedNotificationAccess extends NotificationAccess {
  const UnsupportedNotificationAccess();

  @override
  Future<bool> isGranted() async => false;

  @override
  Future<void> openSettings() async {}
}
