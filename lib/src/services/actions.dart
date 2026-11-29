import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/content.dart';

abstract class ChurchActions {
  Future<void> open(String url);
  Future<bool> addToCalendar(ChurchEvent event, String language);
}

class DeviceActions implements ChurchActions {
  static const channel = MethodChannel('church.boundless.connect/calendar');
  @override
  Future<void> open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw ArgumentError('A secure URL is required');
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('Could not open the link');
    }
  }

  @override
  Future<bool> addToCalendar(ChurchEvent event, String language) async {
    if (!kIsWeb &&
        [
          TargetPlatform.android,
          TargetPlatform.iOS,
        ].contains(defaultTargetPlatform)) {
      final result = await channel.invokeMethod<bool>('add', {
        'title': event.title.inLanguage(language),
        'description': event.description.inLanguage(language),
        'location': event.location,
        'start': event.startsAt.millisecondsSinceEpoch,
        'end': event.endsAt.millisecondsSinceEpoch,
      });
      return result ?? false;
    }
    String format(DateTime d) =>
        '${d.toUtc().toIso8601String().replaceAll(RegExp(r'[-:]'), '').split('.').first}Z';
    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': event.title.inLanguage(language),
      'dates': '${format(event.startsAt)}/${format(event.endsAt)}',
      'details': event.description.inLanguage(language),
      'location': event.location,
    });
    await open(uri.toString());
    return false; // Browser opened; saving is the user's choice in Calendar.
  }
}
