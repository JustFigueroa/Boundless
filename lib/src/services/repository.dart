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
  Future<ChurchContent> loadContent() async => ChurchContent.fromJson(
    jsonDecode(await rootBundle.loadString('assets/content.json'))
        as Map<String, dynamic>,
  );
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
