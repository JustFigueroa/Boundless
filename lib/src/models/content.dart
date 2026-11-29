class LocalText {
  const LocalText(this.en, this.es);
  final String en, es;
  String inLanguage(String language) => language == 'es' ? es : en;
  factory LocalText.fromJson(dynamic value) {
    if (value is String) return LocalText(value, value);
    final data = Map<String, dynamic>.from(value as Map? ?? {});
    return LocalText(
      data['en'] as String? ?? '',
      data['es'] as String? ?? data['en'] as String? ?? '',
    );
  }
}

class ChurchEvent {
  const ChurchEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startsAt,
    required this.endsAt,
    this.registrationUrl = '',
  });
  final String id, location, registrationUrl;
  final LocalText title, description;
  final DateTime startsAt, endsAt;
  factory ChurchEvent.fromJson(Map<String, dynamic> d) => ChurchEvent(
    id: d['id'] as String,
    title: LocalText.fromJson(d['title']),
    description: LocalText.fromJson(d['description']),
    location: d['location'] as String? ?? '',
    startsAt: DateTime.parse(d['startsAt'] as String),
    endsAt: DateTime.parse(d['endsAt'] as String),
    registrationUrl: d['registrationUrl'] as String? ?? '',
  );
}

class Sermon {
  const Sermon({
    required this.title,
    required this.speaker,
    required this.videoId,
  });
  final LocalText title;
  final String speaker, videoId;
  factory Sermon.fromJson(Map<String, dynamic> d) => Sermon(
    title: LocalText.fromJson(d['title']),
    speaker: d['speaker'] as String,
    videoId: d['videoId'] as String,
  );
}

class Announcement {
  const Announcement(this.title, this.body);
  final LocalText title, body;
  factory Announcement.fromJson(Map<String, dynamic> d) => Announcement(
    LocalText.fromJson(d['title']),
    LocalText.fromJson(d['body']),
  );
}

class Ministry {
  const Ministry({
    required this.id,
    required this.title,
    required this.body,
    required this.url,
  });
  final String id, url;
  final LocalText title, body;
  factory Ministry.fromJson(Map<String, dynamic> d) => Ministry(
    id: d['id'] as String,
    title: LocalText.fromJson(d['title']),
    body: LocalText.fromJson(d['body']),
    url: d['url'] as String? ?? '',
  );
}

class ChurchContent {
  const ChurchContent({
    required this.announcements,
    required this.events,
    required this.sermons,
    required this.ministries,
    required this.address,
    required this.serviceTimes,
    required this.links,
    required this.policy,
  });
  final List<Announcement> announcements;
  final List<ChurchEvent> events;
  final List<Sermon> sermons;
  final List<Ministry> ministries;
  final String address;
  final LocalText serviceTimes, policy;
  final Map<String, String> links;
  factory ChurchContent.fromJson(Map<String, dynamic> d) => ChurchContent(
    announcements: (d['announcements'] as List)
        .map((x) => Announcement.fromJson(Map<String, dynamic>.from(x as Map)))
        .toList(),
    events: (d['events'] as List)
        .map((x) => ChurchEvent.fromJson(Map<String, dynamic>.from(x as Map)))
        .toList(),
    sermons: (d['sermons'] as List)
        .map((x) => Sermon.fromJson(Map<String, dynamic>.from(x as Map)))
        .toList(),
    ministries: (d['ministries'] as List)
        .map((x) => Ministry.fromJson(Map<String, dynamic>.from(x as Map)))
        .toList(),
    address: d['address'] as String,
    serviceTimes: LocalText.fromJson(d['serviceTimes']),
    policy: LocalText.fromJson(d['policy']),
    links: Map<String, String>.from(d['links'] as Map),
  );
}

class Receipt {
  const Receipt(this.id, {required this.localOnly});
  final String id;
  final bool localOnly;
}
