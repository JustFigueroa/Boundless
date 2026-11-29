import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings extends ChangeNotifier {
  Settings(this.preferences)
    : language = preferences.getString('language') ?? 'en',
      notifications = preferences.getBool('notifications') ?? false;
  final SharedPreferences preferences;
  String language;
  bool notifications;
  Future<void> setLanguage(String next) async {
    language = next;
    notifyListeners();
    await preferences.setString('language', next);
  }

  Future<void> setNotifications(bool enabled) async {
    notifications = enabled;
    notifyListeners();
    await preferences.setBool('notifications', enabled);
  }
}
