import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../app_scope.dart';
import '../models/content.dart';
import 'forms.dart';
import 'widgets.dart';
import 'guidance_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.content,
    required this.select,
    required this.reload,
  });
  final ChurchContent content;
  final ValueChanged<int> select;
  final VoidCallback reload;
  @override
  Widget build(BuildContext context) {
    final language = context.app.settings.language;
    return PageBody(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset('assets/worship.webp', fit: BoxFit.cover),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Brand.ink.withValues(alpha: .95),
                      Brand.ink.withValues(alpha: .65),
                    ],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                  ),
                ),
                padding: const EdgeInsets.all(26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('WELCOME HOME', 'BIENVENIDO A CASA'),
                      style: const TextStyle(
                        color: Brand.gold,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      context.t(
                        'A boundless life.\nA place to belong.',
                        'Una vida sin límites.\nUn lugar para ti.',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.t(
                        'Know God. Find freedom. Discover purpose. Make a difference.',
                        'Conoce a Dios. Encuentra libertad. Descubre tu propósito. Haz una diferencia.',
                      ),
                      style: const TextStyle(color: Colors.white, height: 1.5),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () =>
                          pushPage(context, VisitPage(content: content)),
                      style: FilledButton.styleFrom(
                        backgroundColor: Brand.gold,
                        foregroundColor: Brand.ink,
                      ),
                      child: Text(
                        context.t('Plan my visit', 'Planear mi visita'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Heading(
          context.t('This Sunday', 'Este domingo'),
          content.serviceTimes.inLanguage(language),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.church_outlined, color: Brand.pine, size: 30),
              const SizedBox(height: 10),
              Text(content.address, style: const TextStyle(height: 1.6)),
              TextButton.icon(
                onPressed: () => context.openLink(content.links['maps']!),
                icon: const Icon(Icons.directions_outlined),
                label: Text(context.t('Get directions', 'Cómo llegar')),
              ),
            ],
          ),
        ),
        Heading(
          context.t('Stay connected', 'Mantente conectado'),
          context.t(
            'Your next step is right here.',
            'Tu próximo paso está aquí.',
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final a in [
                (
                  Icons.calendar_month,
                  context.t('Events', 'Eventos'),
                  context.t('See what is happening', 'Descubre lo que pasa'),
                  () => select(1),
                ),
                (
                  Icons.play_circle_outline,
                  context.t('Sermons', 'Sermones'),
                  context.t('Watch and grow', 'Mira y crece'),
                  () => select(2),
                ),
                (
                  Icons.volunteer_activism_outlined,
                  context.t('Prayer', 'Oración'),
                  context.t('Share a prayer request', 'Comparte una petición'),
                  () => pushPage(
                    context,
                    const SubmissionPage(kind: SubmissionKind.prayer),
                  ),
                ),
                (
                  Icons.people_outline,
                  context.t('Life Groups', 'Grupos de vida'),
                  context.t('Find your people', 'Encuentra tu comunidad'),
                  () => select(3),
                ),
                (
                  Icons.auto_awesome,
                  context.t('Guidance', 'Orientación'),
                  context.t('Find a passage for reflection', 'Encuentra un pasaje para reflexionar'),
                  () => pushPage(context, const GuidancePage()),
                ),
              ]) ...[
                ActionTile(
                  icon: a.$1,
                  title: a.$2,
                  subtitle: a.$3,
                  onTap: a.$4,
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
        Heading(
          context.t('Announcements', 'Anuncios'),
          context.t('From your church family', 'De tu familia de la iglesia'),
        ),
        if (content.announcements.isEmpty)
          Panel(
            child: Text(
              context.t(
                'No announcements at the moment.',
                'No hay anuncios por ahora.',
              ),
            ),
          ),
        for (final a in content.announcements)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.title.inLanguage(language),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  a.body.inLanguage(language),
                  style: const TextStyle(height: 1.6),
                ),
              ],
            ),
          ),
        TextButton.icon(
          onPressed: reload,
          icon: const Icon(Icons.refresh),
          label: Text(
            context.t('Refresh church content', 'Actualizar contenido'),
          ),
        ),
      ],
    );
  }
}

String eventTime(BuildContext context, DateTime date) {
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatFullDate(date.toLocal())} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date.toLocal()))}';
}

class EventsPage extends StatelessWidget {
  const EventsPage({super.key, required this.content});
  final ChurchContent content;
  @override
  Widget build(BuildContext context) {
    final events =
        content.events.where((e) => e.endsAt.isAfter(DateTime.now())).toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return PageBody(
      children: [
        Heading(
          context.t('Events', 'Eventos'),
          context.t(
            'Make room for community.',
            'Haz espacio para la comunidad.',
          ),
        ),
        if (events.isEmpty)
          Panel(
            child: Column(
              children: [
                const Icon(Icons.event_available, size: 40, color: Brand.pine),
                const SizedBox(height: 12),
                Text(
                  context.t(
                    'New events will appear here when published. Join us on Sunday in the meantime.',
                    'Los nuevos eventos aparecerán aquí cuando se publiquen. Mientras tanto, acompáñanos el domingo.',
                  ),
                ),
              ],
            ),
          ),
        for (final e in events)
          ActionTile(
            icon: Icons.event,
            title: e.title.inLanguage(context.app.settings.language),
            subtitle: '${eventTime(context, e.startsAt)}\n${e.location}',
            onTap: () => pushPage(context, EventDetailPage(event: e)),
          ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () =>
              context.openLink('${content.links['website']}events'),
          icon: const Icon(Icons.open_in_new),
          label: Text(
            context.t('Church website calendar', 'Calendario de la iglesia'),
          ),
        ),
      ],
    );
  }
}

class EventDetailPage extends StatefulWidget {
  const EventDetailPage({super.key, required this.event});
  final ChurchEvent event;
  @override
  State<EventDetailPage> createState() => _EventDetailState();
}

class _EventDetailState extends State<EventDetailPage> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final e = widget.event, language = context.app.settings.language;
    return DetailPage(
      title: context.t('Event details', 'Detalles del evento'),
      children: [
        Heading(e.title.inLanguage(language), eventTime(context, e.startsAt)),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                e.location,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Text(
                e.description.inLanguage(language),
                style: const TextStyle(height: 1.6),
              ),
              const SizedBox(height: 20),
              if (e.registrationUrl.isNotEmpty)
                FilledButton.icon(
                  onPressed: () => context.openLink(e.registrationUrl),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(
                    context.t(
                      'Registration / information',
                      'Registro / información',
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        setState(() => busy = true);
                        try {
                          final saved = await context.app.actions.addToCalendar(
                            e,
                            language,
                          );
                          if (context.mounted) {
                            context.showNote(
                              saved
                                  ? context.t(
                                      'Event saved to your calendar.',
                                      'Evento guardado en tu calendario.',
                                    )
                                  : context.t(
                                      'Calendar opened. Choose Save to add the event and reminder.',
                                      'Calendario abierto. Elige Guardar para agregar el evento y recordatorio.',
                                    ),
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            context.showNote(
                              context.t(
                                'Calendar could not open. Please try again.',
                                'No se pudo abrir el calendario. Inténtalo de nuevo.',
                              ),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                icon: const Icon(Icons.add_to_photos_outlined),
                label: Text(
                  context.t('Add to calendar', 'Agregar al calendario'),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.t(
                  'Times are shown in your device time zone.',
                  'Los horarios se muestran en la zona horaria de tu dispositivo.',
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SermonsPage extends StatelessWidget {
  const SermonsPage({super.key, required this.content});
  final ChurchContent content;
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      Heading(
        context.t('Sermons', 'Sermones'),
        context.t(
          'Keep growing, wherever you are.',
          'Sigue creciendo dondequiera que estés.',
        ),
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.t('Join the livestream', 'Únete a la transmisión'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              content.serviceTimes.inLanguage(context.app.settings.language),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => context.openLink(content.links['live']!),
              icon: const Icon(Icons.live_tv),
              label: Text(context.t('Open livestream', 'Abrir transmisión')),
            ),
          ],
        ),
      ),
      for (final sermon in content.sermons)
        ActionTile(
          icon: Icons.play_circle_outline,
          title: sermon.title.inLanguage(context.app.settings.language),
          subtitle: sermon.speaker,
          onTap: () => pushPage(context, SermonPlayerPage(sermon: sermon)),
        ),
      if (content.sermons.isEmpty)
        Panel(
          child: Text(
            context.t(
              'Messages will appear when published.',
              'Los mensajes aparecerán cuando se publiquen.',
            ),
          ),
        ),
      TextButton.icon(
        onPressed: () => context.openLink(content.links['channel']!),
        icon: const Icon(Icons.open_in_new),
        label: Text(
          context.t('Full YouTube archive', 'Archivo completo en YouTube'),
        ),
      ),
    ],
  );
}

class SermonPlayerPage extends StatefulWidget {
  const SermonPlayerPage({super.key, required this.sermon});
  final Sermon sermon;
  @override
  State<SermonPlayerPage> createState() => _PlayerState();
}

class _PlayerState extends State<SermonPlayerPage> {
  late final YoutubePlayerController controller;
  @override
  void initState() {
    super.initState();
    controller = YoutubePlayerController.fromVideoId(
      videoId: widget.sermon.videoId,
      autoPlay: false,
      params: const YoutubePlayerParams(showFullscreenButton: true),
    );
  }

  @override
  void dispose() {
    controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DetailPage(
    title: widget.sermon.title.inLanguage(context.app.settings.language),
    children: [
      YoutubePlayer(controller: controller, aspectRatio: 16 / 9),
      const SizedBox(height: 18),
      Text(widget.sermon.speaker),
      Text(
        context.t(
          'An internet connection is needed to play YouTube videos. Captions are available from the player when provided by YouTube.',
          'Se necesita conexión a internet para reproducir videos. Los subtítulos están disponibles en el reproductor cuando YouTube los proporciona.',
        ),
      ),
      TextButton.icon(
        onPressed: () => context.openLink(
          'https://www.youtube.com/watch?v=${widget.sermon.videoId}',
        ),
        icon: const Icon(Icons.open_in_new),
        label: Text(context.t('Watch in YouTube', 'Ver en YouTube')),
      ),
    ],
  );
}

class ConnectPage extends StatelessWidget {
  const ConnectPage({super.key, required this.content});
  final ChurchContent content;
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      Heading(
        context.t('Find your next step', 'Encuentra tu próximo paso'),
        context.t('There is a place for you.', 'Aquí hay un lugar para ti.'),
      ),
      for (final m in content.ministries)
        ActionTile(
          icon: m.id == 'kids'
              ? Icons.child_care
              : m.id == 'groups'
              ? Icons.people_outline
              : Icons.arrow_forward,
          title: m.title.inLanguage(context.app.settings.language),
          subtitle: context.t(
            'Explore and get connected',
            'Explora y conéctate',
          ),
          onTap: () =>
              pushPage(context, MinistryPage(ministry: m, content: content)),
        ),
      ActionTile(
        icon: Icons.volunteer_activism_outlined,
        title: context.t('Prayer request', 'Petición de oración'),
        subtitle: context.t(
          'We want to pray with you.',
          'Queremos orar contigo.',
        ),
        onTap: () => pushPage(
          context,
          const SubmissionPage(kind: SubmissionKind.prayer),
        ),
      ),
      ActionTile(
        icon: Icons.favorite_outline,
        title: context.t('Give online', 'Dar en línea'),
        subtitle: context.t(
          'Continue securely to Pushpay',
          'Continúa de forma segura a Pushpay',
        ),
        onTap: () => pushPage(context, GivingPage(content: content)),
      ),
      ActionTile(
        icon: Icons.waving_hand_outlined,
        title: context.t('Connection card', 'Tarjeta de conexión'),
        subtitle: context.t(
          'Introduce yourself to the church team',
          'Preséntate al equipo de la iglesia',
        ),
        onTap: () => context.openLink(content.links['connection']!),
      ),
    ],
  );
}

class MinistryPage extends StatelessWidget {
  const MinistryPage({
    super.key,
    required this.ministry,
    required this.content,
  });
  final Ministry ministry;
  final ChurchContent content;
  @override
  Widget build(BuildContext context) => DetailPage(
    title: ministry.title.inLanguage(context.app.settings.language),
    children: [
      Heading(
        ministry.title.inLanguage(context.app.settings.language),
        ministry.body.inLanguage(context.app.settings.language),
      ),
      FilledButton.icon(
        onPressed: () => context.openLink(ministry.url),
        icon: const Icon(Icons.open_in_new),
        label: Text(context.t('Explore / register', 'Explorar / registrarse')),
      ),
      if (ministry.id == 'kids') ...[
        const SizedBox(height: 20),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.t('Kids check-in', 'Registro de niños'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                context.t(
                  'Please contact the Kids team for the existing check-in service. No child information is collected in this app.',
                  'Contacta al equipo de niños para acceder al servicio de registro existente. Esta aplicación no recopila información de menores.',
                ),
              ),
              TextButton(
                onPressed: () => context.openLink(
                  (content.links['kidsCheckIn'] ?? '').isEmpty
                      ? content.links['contact']!
                      : content.links['kidsCheckIn']!,
                ),
                child: Text(
                  context.t(
                    'Contact Kids team / check-in',
                    'Contactar al equipo / registro',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

class VisitPage extends StatelessWidget {
  const VisitPage({super.key, required this.content});
  final ChurchContent content;
  @override
  Widget build(BuildContext context) => DetailPage(
    title: context.t('Plan a Visit', 'Planear una visita'),
    children: [
      Heading(
        context.t(
          'We are ready to welcome you.',
          'Estamos listos para recibirte.',
        ),
        content.serviceTimes.inLanguage(context.app.settings.language),
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(content.address, style: const TextStyle(height: 1.6)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.openLink(content.links['maps']!),
              icon: const Icon(Icons.directions),
              label: Text(context.t('Get directions', 'Cómo llegar')),
            ),
          ],
        ),
      ),
      ActionTile(
        icon: Icons.waving_hand,
        title: context.t('Tell us you are coming', 'Avísanos que vienes'),
        subtitle: context.t(
          'Send a note to the welcome team.',
          'Envía una nota al equipo de bienvenida.',
        ),
        onTap: () =>
            pushPage(context, const SubmissionPage(kind: SubmissionKind.visit)),
      ),
      TextButton(
        onPressed: () => context.openLink(content.links['connection']!),
        child: Text(
          context.t(
            'Use the church connection card',
            'Usar la tarjeta de conexión de la iglesia',
          ),
        ),
      ),
    ],
  );
}

class GivingPage extends StatelessWidget {
  const GivingPage({super.key, required this.content});
  final ChurchContent content;
  @override
  Widget build(BuildContext context) => DetailPage(
    title: context.t('Give online', 'Dar en línea'),
    children: [
      Heading(
        context.t(
          'Make a difference together.',
          'Hagamos una diferencia juntos.',
        ),
        context.t(
          'Your generosity supports the work of Boundless Church.',
          'Tu generosidad apoya la obra de Boundless Church.',
        ),
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.favorite, size: 48, color: Brand.pine),
            const SizedBox(height: 16),
            Text(
              context.t(
                'Giving continues in the church’s Pushpay portal. This app does not collect payment card details.',
                'Las donaciones continúan en el portal Pushpay de la iglesia. Esta aplicación no recopila datos de tarjetas.',
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => context.openLink(content.links['giving']!),
              icon: const Icon(Icons.open_in_new),
              label: Text(
                context.t('Continue to Pushpay', 'Continuar a Pushpay'),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
