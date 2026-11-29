import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  static const topic = 'boundless-broadcast';
  Future<bool> enable() async {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final allowed =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    if (allowed) {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );
    }
    return allowed;
  }

  Future<void> disable() =>
      FirebaseMessaging.instance.unsubscribeFromTopic(topic);
}
