import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../models/guidance.dart';
import '../services/guidance_repository.dart';
import 'widgets.dart';

class GuidancePage extends StatefulWidget {
  const GuidancePage({super.key});
  @override
  State<GuidancePage> createState() => _GuidancePageState();
}

class _GuidancePageState extends State<GuidancePage> {
  final form = GlobalKey<FormState>();
  final problem = TextEditingController();
  GuidanceResponse? response;
  String? error;
  bool busy = false, consent = false;
  @override
  void dispose() { problem.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (!form.currentState!.validate() || !consent) {
      setState(() => error = !consent ? context.t('Please confirm that you understand this message is sent for guidance.', 'Confirma que entiendes que este mensaje se envía para recibir orientación.') : null);
      return;
    }
    setState(() { busy = true; error = null; response = null; });
    try {
      final result = await context.app.guidanceRepository.recommend(problem.text.trim());
      if (mounted) setState(() => response = result);
    } on GuidanceException catch (e) {
      if (mounted) setState(() => error = e.message);
    } on FormatException {
      if (mounted) setState(() => error = context.t('The guidance response was incomplete. Please try again.', 'La respuesta de orientación estaba incompleta. Inténtalo de nuevo.'));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) => DetailPage(
    title: context.t('Bible guidance', 'Orientación bíblica'),
    children: [
      Heading(context.t('Bring a question.', 'Trae una pregunta.'), context.t('Receive approved Bible passages for prayer and reflection.', 'Recibe pasajes bíblicos aprobados para orar y reflexionar.')),
      Panel(child: Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextFormField(controller: problem, minLines: 4, maxLines: 8, maxLength: 2000, decoration: InputDecoration(labelText: context.t('What are you facing?', '¿Qué estás enfrentando?'), hintText: context.t('For example: I feel anxious about my future.', 'Por ejemplo: Me siento ansioso por mi futuro.'), alignLabelWithHint: true), validator: (value) => (value ?? '').trim().length >= 10 ? null : context.t('Please enter at least 10 characters.', 'Escribe al menos 10 caracteres.')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: consent, onChanged: busy ? null : (value) => setState(() => consent = value ?? false), title: Text(context.t('I understand this message is sent for guidance and is not stored by the app.', 'Entiendo que este mensaje se envía para orientación y que la aplicación no lo guarda.')), controlAffinity: ListTileControlAffinity.leading),
        if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        const SizedBox(height: 8),
        FilledButton.icon(onPressed: busy ? null : submit, icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_awesome), label: Text(context.t('Find passages', 'Encontrar pasajes'))),
      ]))),
      if (context.app.repository.isDemo) Panel(child: Text(context.t('Demo mode uses a church-approved passage catalog. Connect Firebase to enable generated explanations.', 'El modo de demostración usa un catálogo de pasajes aprobado por la iglesia. Conecta Firebase para activar explicaciones generadas.'))),
      if (response case final result?) _ResponseCard(result: result),
      Panel(child: Text(context.t('This feature offers spiritual reflection, not medical, legal, or mental-health treatment. If you may be in immediate danger or thinking about harming yourself, contact emergency services or a crisis service now and reach out to a trusted person.', 'Esta función ofrece reflexión espiritual, no tratamiento médico, legal o de salud mental. Si estás en peligro inmediato o piensas hacerte daño, contacta a los servicios de emergencia o a una línea de crisis y habla con alguien de confianza.'))),
    ],
  );
}

class _ResponseCard extends StatelessWidget {
  const _ResponseCard({required this.result});
  final GuidanceResponse result;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Heading(context.t('Guidance for your question', 'Orientación para tu pregunta'), result.topic),
    Panel(child: Text(result.explanation, style: const TextStyle(height: 1.5))),
    Heading(context.t('Passages to consider', 'Pasajes para considerar'), context.t('These passages support the guidance above.', 'Estos pasajes apoyan la orientación anterior.')),
    for (final passage in result.passages) Card(color: const Color(0xFFE7F2F6), child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(passage.reference, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Brand.pine)), const SizedBox(height: 8), Text(passage.title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 12), Text('“${passage.text}”', style: const TextStyle(fontSize: 18, height: 1.5, fontStyle: FontStyle.italic))]))),
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('Reflection question', 'Pregunta para reflexionar'), style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 8), Text(result.reflectionQuestion, style: const TextStyle(height: 1.5))])),
    if (result.followUpQuestion != null && result.followUpQuestion!.isNotEmpty) Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t('A question to consider', 'Una pregunta para considerar'), style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 8), Text(result.followUpQuestion!, style: const TextStyle(height: 1.5))])),
    if (result.requiresHumanSupport) Card(color: Theme.of(context).colorScheme.errorContainer, child: Padding(padding: const EdgeInsets.all(18), child: Text(result.safetyMessage ?? context.t('Please contact a trusted person for support.', 'Habla con alguien de confianza para recibir apoyo.')))),
  ]);
}
