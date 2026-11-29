import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../app_scope.dart';
import '../models/content.dart';
import 'content_pages.dart';
import 'settings_page.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  Future<ChurchContent>? content;
  StreamSubscription<RemoteMessage>? messages, opened;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    content ??= context.app.repository.loadContent();
    if (!context.app.repository.isDemo && messages == null) {
      messages = FirebaseMessaging.onMessage.listen((m) {
        if (mounted) {
          context.showNote(
            m.notification?.title ??
                context.t(
                  'A church update is available.',
                  'Hay una actualización de la iglesia.',
                ),
          );
        }
      });
      opened = FirebaseMessaging.onMessageOpenedApp.listen(
        (m) => _fromNotification(m),
      );
      FirebaseMessaging.instance.getInitialMessage().then((m) {
        if (m != null) _fromNotification(m);
      });
    }
  }

  void _fromNotification(RemoteMessage m) {
    if (!mounted) return;
    setState(
      () => index = m.data['screen'] == 'events'
          ? 1
          : m.data['screen'] == 'sermons'
          ? 2
          : 0,
    );
  }

  @override
  void dispose() {
    messages?.cancel();
    opened?.cancel();
    super.dispose();
  }

  void select(int next) => setState(() => index = next);
  void reload() =>
      setState(() => content = context.app.repository.loadContent());
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          Image.asset('assets/logo.png', width: 36, height: 36),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Boundless\nConnect',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => context.app.settings.setLanguage(
            context.app.settings.language == 'en' ? 'es' : 'en',
          ),
          child: Text(context.app.settings.language == 'en' ? 'ES' : 'EN'),
        ),
        IconButton(
          tooltip: context.t('Settings', 'Ajustes'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
          ),
          icon: const Icon(Icons.tune),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (context.app.repository.isDemo)
            Container(
              width: double.infinity,
              color: const Color(0xFFFFE6AF),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
              child: Text(
                context.t(
                  'Device demo · forms stay on this device',
                  'Demostración · los formularios quedan en este dispositivo',
                ),
                style: const TextStyle(fontSize: 12, color: Brand.ink),
              ),
            ),
          Expanded(
            child: FutureBuilder<ChurchContent>(
              future: content,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            context.t(
                              'Church content could not be loaded. Check your connection and try again.',
                              'No se pudo cargar el contenido. Revisa tu conexión e inténtalo de nuevo.',
                            ),
                          ),
                          FilledButton(
                            onPressed: reload,
                            child: Text(context.t('Try again', 'Reintentar')),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final c = snapshot.data!;
                return IndexedStack(
                  index: index,
                  children: [
                    HomePage(content: c, select: select, reload: reload),
                    EventsPage(content: c),
                    SermonsPage(content: c),
                    ConnectPage(content: c),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: select,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          label: context.t('Home', 'Inicio'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.calendar_month_outlined),
          label: context.t('Events', 'Eventos'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.play_circle_outline),
          label: context.t('Sermons', 'Sermones'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.favorite_border),
          label: context.t('Connect', 'Conectar'),
        ),
      ],
    ),
  );
}
