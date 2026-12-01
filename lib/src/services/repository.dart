import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/content.dart';

abstract class ChurchRepository {
  bool get isDemo;
  Future<ChurchContent> loadContent();
  Future<Receipt> submit(
    String collection,
    Map<String, dynamic> values,
    String id,
  );
  Future<void> clearLocalSubmissions();
}

class DemoRepository implements ChurchRepository {
  DemoRepository(this.preferences);
  final SharedPreferences preferences;
  static const storageKey = 'boundless.demo.submissions';
  @override
  bool get isDemo => true;
  @override
  Future<ChurchContent> loadContent() async {
    final data = jsonDecode(await rootBundle.loadString('assets/content.json'))
        as Map<String, dynamic>;
    final content = ChurchContent.fromJson(data);
    final now = DateTime.now();
    final events = content.events.map((event) {
      if (event.id != 'demo-sunday' || event.endsAt.isAfter(now)) return event;
      final nextSunday = _nextSunday(now);
      final startsAt = DateTime(
        nextSunday.year,
        nextSunday.month,
        nextSunday.day,
        8,
        30,
      );
      return ChurchEvent(
        id: event.id,
        title: event.title,
        description: event.description,
        location: event.location,
        startsAt: startsAt,
        endsAt: startsAt.add(const Duration(hours: 1, minutes: 15)),
        registrationUrl: event.registrationUrl,
      );
    }).toList();
    return ChurchContent(
      announcements: content.announcements,
      events: events,
      sermons: content.sermons,
      ministries: content.ministries,
      address: content.address,
      serviceTimes: content.serviceTimes,
      links: content.links,
      policy: content.policy,
    );
  }

  DateTime _nextSunday(DateTime date) {
    final daysUntilSunday = (DateTime.sunday - date.weekday) % 7;
    final days = daysUntilSunday == 0 ? 7 : daysUntilSunday;
    final next = DateTime(date.year, date.month, date.day).add(Duration(days: days));
    return next;
  }
  @override
  Future<Receipt> submit(
    String collection,
    Map<String, dynamic> values,
    String id,
  ) async {
    final records =
        jsonDecode(preferences.getString(storageKey) ?? '{}')
            as Map<String, dynamic>;
    records[id] = {
      'collection': collection,
      ...values,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    final saved = await preferences.setString(storageKey, jsonEncode(records));
    if (!saved) throw StateError('Device storage failed');
    return Receipt(id, localOnly: true);
  }

  @override
  Future<void> clearLocalSubmissions() async {
    await preferences.remove(storageKey);
  }
}

class FirebaseRepository implements ChurchRepository {
  FirebaseRepository(this.database, this.auth);
  final FirebaseFirestore database;
  final FirebaseAuth auth;
  @override
  bool get isDemo => false;
  @override
  Future<ChurchContent> loadContent() async {
    // A single published document lets staff update all content in the console.
    final doc = await database
        .doc('content/app')
        .get()
        .timeout(const Duration(seconds: 15));
    if (!doc.exists) throw StateError('Church content has not been published');
    return ChurchContent.fromJson(doc.data()!);
  }

  @override
  Future<Receipt> submit(
    String collection,
    Map<String, dynamic> values,
    String id,
  ) async {
    if (![
      'prayerRequests',
      'visitRequests',
      'deletionRequests',
    ].contains(collection)) {
      throw ArgumentError('Unsupported collection');
    }
    if (auth.currentUser == null) await auth.signInAnonymously();
    final ref = database.collection(collection).doc(id);
    // Reusing this id on retry prevents duplicate submissions after a timeout.
    await ref
        .set({
          ...values,
          'uid': auth.currentUser!.uid,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .timeout(const Duration(seconds: 20));
    return Receipt(id, localOnly: false);
  }

  @override
  Future<void> clearLocalSubmissions() async {}
}
