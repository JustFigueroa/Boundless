import 'dart:math';
import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../models/content.dart';
import 'widgets.dart';

enum SubmissionKind { prayer, visit, deletion }

class SubmissionPage extends StatefulWidget {
  const SubmissionPage({super.key, required this.kind});
  final SubmissionKind kind;
  @override
  State<SubmissionPage> createState() => _SubmissionState();
}

class _SubmissionState extends State<SubmissionPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      contact = TextEditingController(),
      message = TextEditingController();
  final String id = List.generate(
    24,
    (_) => Random.secure().nextInt(16).toRadixString(16),
  ).join();
  bool isPrivate = true, consent = false, busy = false;
  String? failure;
  Receipt? receipt;
  Map<String, dynamic>? pendingValues;
  @override
  void dispose() {
    name.dispose();
    contact.dispose();
    message.dispose();
    super.dispose();
  }

  bool get prayer => widget.kind == SubmissionKind.prayer;
  bool get visit => widget.kind == SubmissionKind.visit;
  String title(BuildContext c) => prayer
      ? c.t('Prayer request', 'Petición de oración')
      : visit
      ? c.t('Welcome team', 'Equipo de bienvenida')
      : c.t('Data deletion request', 'Solicitud de eliminación de datos');
  String? requiredText(String? value, int min, int max) {
    final length = (value ?? '').trim().length;
    return length < min || length > max
        ? context.t(
            'Enter $min–$max characters.',
            'Ingresa entre $min y $max caracteres.',
          )
        : null;
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || !consent || busy) return;
    final repository = context.app.repository;
    final language = context.app.settings.language;
    pendingValues ??= {
      'language': language,
      'consent': true,
      if (prayer) ...{
        'text': message.text.trim(),
        'name': name.text.trim(),
        'isPrivate': isPrivate,
      },
      if (visit) ...{
        'name': name.text.trim(),
        'contact': contact.text.trim(),
        'message': message.text.trim(),
      },
      if (!prayer && !visit) 'contact': contact.text.trim(),
    };
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final saved = await repository.submit(
        prayer
            ? 'prayerRequests'
            : visit
            ? 'visitRequests'
            : 'deletionRequests',
        pendingValues!,
        id,
      );
      if (mounted) setState(() => receipt = saved);
    } catch (_) {
      if (mounted) {
        setState(
          () => failure = context.t(
            'We could not confirm the save. Check your connection and retry. The same request number is reused to avoid duplicates.',
            'No pudimos confirmar que se guardó. Revisa tu conexión y reintenta. Se usa el mismo número para evitar duplicados.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (receipt != null) {
      return DetailPage(
        title: title(context),
        children: [
          const SizedBox(height: 30),
          const Icon(Icons.check_circle_outline, size: 64, color: Brand.pine),
          const SizedBox(height: 20),
          Heading(
            receipt!.localOnly
                ? context.t(
                    'Saved on this device',
                    'Guardado en este dispositivo',
                  )
                : context.t(
                    'Saved to the church inbox',
                    'Guardado en la bandeja de la iglesia',
                  ),
            receipt!.localOnly
                ? context.t(
                    'This was a demo submission. It has not been sent to church staff.',
                    'Esta fue una solicitud de demostración. No se ha enviado al personal de la iglesia.',
                  )
                : context.t(
                    'Your request is stored for the authorized church team to review.',
                    'Tu solicitud está guardada para que el equipo autorizado la revise.',
                  ),
          ),
          SelectableText(
            '${context.t('Request number', 'Número de solicitud')}: ${receipt!.id}',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('Done', 'Listo')),
          ),
        ],
      );
    }
    final locked = busy || pendingValues != null;
    return DetailPage(
      title: title(context),
      children: [
        Heading(
          prayer
              ? context.t(
                  'You do not have to carry it alone.',
                  'No tienes que llevarlo solo.',
                )
              : visit
              ? context.t(
                  'We would love to meet you.',
                  'Nos encantaría conocerte.',
                )
              : context.t(
                  'Ask the church to review your data.',
                  'Pide a la iglesia que revise tus datos.',
                ),
          context.app.repository.isDemo
              ? context.t(
                  'Demo: saved only on this device. Use sample information.',
                  'Demostración: se guarda solo aquí. Usa información de ejemplo.',
                )
              : context.t(
                  'Submitted information is stored in the church Firebase project.',
                  'La información se guarda en el proyecto Firebase de la iglesia.',
                ),
        ),
        Form(
          key: form,
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (prayer) ...[
                  Text(
                    context.t(
                      'Who can review this request?',
                      '¿Quién puede revisar esta petición?',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  ChoiceChip(
                    label: Text(
                      context.t(
                        'Private · pastoral team only',
                        'Privada · solo el equipo pastoral',
                      ),
                    ),
                    selected: isPrivate,
                    onSelected: locked
                        ? null
                        : (v) => setState(() => isPrivate = true),
                  ),
                  ChoiceChip(
                    label: Text(
                      context.t(
                        'Shared · church prayer team',
                        'Compartida · equipo de oración',
                      ),
                    ),
                    selected: !isPrivate,
                    onSelected: locked
                        ? null
                        : (v) => setState(() => isPrivate = false),
                  ),
                  Text(
                    context.t(
                      'Shared requests may be shared with the congregation after staff review.',
                      'Las peticiones compartidas pueden compartirse con la congregación tras la revisión del personal.',
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                if (prayer || visit) ...[
                  TextFormField(
                    key: const Key('name'),
                    controller: name,
                    enabled: !locked,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: prayer
                          ? context.t('Name (optional)', 'Nombre (opcional)')
                          : context.t('Your name', 'Tu nombre'),
                    ),
                    validator: visit ? (v) => requiredText(v, 2, 80) : null,
                  ),
                  const SizedBox(height: 16),
                ],
                if (!prayer) ...[
                  TextFormField(
                    key: const Key('contact'),
                    controller: contact,
                    enabled: !locked,
                    maxLength: 160,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: context.t(
                        'Email or phone',
                        'Correo o teléfono',
                      ),
                    ),
                    validator: (v) => requiredText(v, 5, 160),
                  ),
                  const SizedBox(height: 16),
                ],
                if (prayer || visit) ...[
                  TextFormField(
                    key: const Key('message'),
                    controller: message,
                    enabled: !locked,
                    minLines: 4,
                    maxLines: 7,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: prayer
                          ? context.t(
                              'Your prayer request',
                              'Tu petición de oración',
                            )
                          : context.t(
                              'How can we help?',
                              '¿Cómo podemos ayudarte?',
                            ),
                    ),
                    validator: (v) => requiredText(v, prayer ? 10 : 2, 2000),
                  ),
                  const SizedBox(height: 16),
                ],
                if (!prayer && !visit)
                  Text(
                    context.t(
                      'This creates a review request; it does not immediately erase an account. Staff will verify your identity before deleting personal records.',
                      'Esto crea una solicitud de revisión; no elimina inmediatamente una cuenta. El personal verificará tu identidad antes de eliminar registros.',
                    ),
                  ),
                CheckboxListTile(
                  key: const Key('consent'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    context.app.repository.isDemo
                        ? context.t(
                            'I agree to save this sample form on my device.',
                            'Acepto guardar este formulario de ejemplo en mi dispositivo.',
                          )
                        : context.t(
                            'I consent to the church storing this form for follow-up.',
                            'Acepto que la iglesia guarde este formulario para seguimiento.',
                          ),
                  ),
                  value: consent,
                  onChanged: locked
                      ? null
                      : (v) => setState(() => consent = v ?? false),
                ),
                if (failure != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      failure!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                FilledButton.icon(
                  key: const Key('submit'),
                  onPressed: busy || !consent ? null : submit,
                  icon: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(
                    busy
                        ? context.t('Saving…', 'Guardando…')
                        : pendingValues != null
                        ? context.t('Retry save', 'Reintentar')
                        : context.t('Submit request', 'Enviar solicitud'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
