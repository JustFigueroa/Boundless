import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../models/content.dart';
import '../services/notifications.dart';
import 'forms.dart';
import 'widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => DetailPage(
    title: context.t('Settings', 'Ajustes'),
    children: [
      Heading(
        context.t('Make yourself at home.', 'Siéntete en casa.'),
        'Boundless Connect',
      ),
      Panel(
        child: DropdownButtonFormField<String>(
          initialValue: context.app.settings.language,
          decoration: InputDecoration(
            labelText: context.t('Language', 'Idioma'),
          ),
          items: const [
            DropdownMenuItem(value: 'en', child: Text('English')),
            DropdownMenuItem(value: 'es', child: Text('Español')),
          ],
          onChanged: (v) {
            if (v != null) context.app.settings.setLanguage(v);
          },
        ),
      ),
      SwitchListTile(
        title: Text(
          context.t('Church announcements', 'Anuncios de la iglesia'),
        ),
        subtitle: Text(
          context.app.repository.isDemo
              ? context.t(
                  'Available after Firebase is connected.',
                  'Disponible al conectar Firebase.',
                )
              : context.t(
                  'Receive broadcast push notifications.',
                  'Recibe notificaciones de la iglesia.',
                ),
        ),
        value: context.app.settings.notifications,
        onChanged: context.app.repository.isDemo || busy || kIsWeb
            ? null
            : (enabled) async {
                final settings = context.app.settings;
                setState(() => busy = true);
                try {
                  if (enabled) {
                    final allowed = await NotificationService().enable();
                    await settings.setNotifications(allowed);
                  } else {
                    await NotificationService().disable();
                    await settings.setNotifications(false);
                  }
                } catch (_) {
                  if (context.mounted) {
                    context.showNote(
                      context.t(
                        'Notifications could not be enabled. Check device settings and try again.',
                        'No se pudieron activar las notificaciones. Revisa los ajustes del dispositivo.',
                      ),
                    );
                  }
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
      ),
      ActionTile(
        icon: Icons.privacy_tip_outlined,
        title: context.t('Privacy and data', 'Privacidad y datos'),
        subtitle: context.t(
          'Read the notice and request deletion.',
          'Lee el aviso y solicita eliminación.',
        ),
        onTap: () => pushPage(context, const PrivacyPage()),
      ),
      if (context.app.repository.isDemo)
        TextButton.icon(
          onPressed: () async {
            await context.app.repository.clearLocalSubmissions();
            if (context.mounted) {
              context.showNote(
                context.t(
                  'Demo form data removed from this device.',
                  'Datos de demostración eliminados de este dispositivo.',
                ),
              );
            }
          },
          icon: const Icon(Icons.delete_sweep_outlined),
          label: Text(
            context.t('Clear demo data', 'Borrar datos de demostración'),
          ),
        ),
      ActionTile(
        icon: Icons.admin_panel_settings_outlined,
        title: context.t('Staff access', 'Acceso del personal'),
        subtitle: context.t(
          'Content is managed in Firebase Console.',
          'El contenido se administra en Firebase Console.',
        ),
        onTap: () => pushPage(context, const StaffPage()),
      ),
      const SizedBox(height: 20),
      const Text('Boundless Connect · 0.2.0', textAlign: TextAlign.center),
    ],
  );
}

class PrivacyPage extends StatefulWidget {
  const PrivacyPage({super.key});
  @override
  State<PrivacyPage> createState() => _PrivacyState();
}

class _PrivacyState extends State<PrivacyPage> {
  Future<ChurchContent>? future;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    future ??= context.app.repository.loadContent();
  }

  @override
  Widget build(BuildContext context) => DetailPage(
    title: context.t('Privacy and data', 'Privacidad y datos'),
    children: [
      FutureBuilder<ChurchContent>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text(
              context.t(
                'Privacy notice unavailable. Please contact the church before sending personal information.',
                'Aviso no disponible. Contacta a la iglesia antes de enviar información personal.',
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final c = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Panel(
                child: Text(
                  c.policy.inLanguage(context.app.settings.language),
                  style: const TextStyle(height: 1.7),
                ),
              ),
              if ((c.links['privacy'] ?? '').isNotEmpty)
                TextButton(
                  onPressed: () => context.openLink(c.links['privacy']!),
                  child: Text(
                    context.t(
                      'Full church policy',
                      'Política completa de la iglesia',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      ActionTile(
        icon: Icons.person_remove_outlined,
        title: context.t(
          'Request data deletion',
          'Solicitar eliminación de datos',
        ),
        subtitle: context.t(
          'Send a request for staff review.',
          'Enviar una solicitud al personal.',
        ),
        onTap: () => pushPage(
          context,
          const SubmissionPage(kind: SubmissionKind.deletion),
        ),
      ),
    ],
  );
}

class StaffPage extends StatefulWidget {
  const StaffPage({super.key});
  @override
  State<StaffPage> createState() => _StaffState();
}

class _StaffState extends State<StaffPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false;
  String? error, role;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> signIn() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      await auth.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      password.clear();
      final claims =
          (await auth.currentUser!.getIdTokenResult(true)).claims ?? {};
      if (claims['staff'] != true && claims['pastoral'] != true) {
        await auth.signOut();
        throw StateError('No staff role');
      }
      if (mounted) {
        setState(
          () => role = claims['pastoral'] == true
              ? context.t('Pastoral staff', 'Personal pastoral')
              : context.t('Content staff', 'Personal de contenido'),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = context.t(
            'Staff sign-in failed. Check your credentials and assigned permissions.',
            'No se pudo iniciar sesión. Revisa tus credenciales y permisos.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DetailPage(
    title: context.t('Staff access', 'Acceso del personal'),
    children: [
      Heading(
        context.t('Church content management', 'Administración de contenido'),
        context.t(
          'Sign-in requires an existing staff account. Firebase Console access is granted separately by the church project owner.',
          'Se requiere una cuenta de personal existente. El propietario del proyecto otorga acceso a Firebase Console por separado.',
        ),
      ),
      if (context.app.repository.isDemo)
        Panel(
          child: Text(
            context.t(
              'Staff authentication is available in connected mode. Demo mode has no staff accounts.',
              'La autenticación del personal está disponible en modo conectado. No hay cuentas de personal en la demostración.',
            ),
          ),
        )
      else if (role == null)
        Form(
          key: form,
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: email,
                  enabled: !busy,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: context.t('Staff email', 'Correo del personal'),
                  ),
                  validator: (v) => (v ?? '').contains('@')
                      ? null
                      : context.t('Enter your email.', 'Ingresa tu correo.'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: password,
                  enabled: !busy,
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: context.t('Password', 'Contraseña'),
                  ),
                  validator: (v) => (v ?? '').isNotEmpty
                      ? null
                      : context.t(
                          'Enter your password.',
                          'Ingresa tu contraseña.',
                        ),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy ? null : signIn,
                  child: Text(context.t('Sign in', 'Iniciar sesión')),
                ),
              ],
            ),
          ),
        )
      else
        Panel(
          child: Column(
            children: [
              Text(
                role!,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextButton(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) setState(() => role = null);
                },
                child: Text(context.t('Sign out', 'Cerrar sesión')),
              ),
            ],
          ),
        ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: () =>
            context.openLink('https://console.firebase.google.com/'),
        icon: const Icon(Icons.open_in_new),
        label: Text(
          context.t('Open Firebase Console', 'Abrir Firebase Console'),
        ),
      ),
    ],
  );
}
