import 'package:flutter/material.dart';
import 'services/repository.dart';
import 'services/settings.dart';
import 'services/actions.dart';
import 'services/guidance_repository.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required super.child,
    required this.repository,
    required this.settings,
    required this.actions,
    required this.guidanceRepository,
  });
  final ChurchRepository repository;
  final Settings settings;
  final ChurchActions actions;
  final GuidanceRepository guidanceRepository;
  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;
  String t(String en, String es) => settings.language == 'es' ? es : en;
  @override
  bool updateShouldNotify(AppScope oldWidget) => true;
}

extension AppContext on BuildContext {
  AppScope get app => AppScope.of(this);
  String t(String en, String es) => app.t(en, es);
  Future<void> openLink(String url) async {
    try {
      await app.actions.open(url);
    } catch (_) {
      if (mounted) {
        showNote(
          t(
            'Could not open this link. Please try again.',
            'No se pudo abrir este enlace. Inténtalo de nuevo.',
          ),
        );
      }
    }
  }

  void showNote(String message) =>
      ScaffoldMessenger.of(this).showSnackBar(SnackBar(content: Text(message)));
}

class Brand {
  static const ink = Color(0xFF081817),
      pine = Color(0xFF0E6A87),
      gold = Color(0xFFFBB22F),
      sky = Color(0xFF52B2E2);
}
