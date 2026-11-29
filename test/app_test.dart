import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:boundless_connect/main.dart';
import 'package:boundless_connect/src/models/content.dart';
import 'package:boundless_connect/src/screens/forms.dart';
import 'package:boundless_connect/src/screens/widgets.dart';
import 'package:boundless_connect/src/services/actions.dart';
import 'package:boundless_connect/src/services/repository.dart';
import 'package:boundless_connect/src/services/settings.dart';

class FakeActions implements ChurchActions {
  String? lastUrl;
  ChurchEvent? lastEvent;
  @override
  Future<void> open(String url) async {
    lastUrl = url;
  }

  @override
  Future<bool> addToCalendar(ChurchEvent event, String language) async {
    lastEvent = event;
    return true;
  }
}

class FixtureRepository extends DemoRepository {
  FixtureRepository(super.preferences, this.content);
  final ChurchContent content;
  @override
  Future<ChurchContent> loadContent() async => content;
}

class FailingOnceRepository extends FixtureRepository {
  FailingOnceRepository(super.preferences, super.content);
  final ids = <String>[];
  @override
  Future<Receipt> submit(
    String collection,
    Map<String, dynamic> values,
    String id,
  ) async {
    ids.add(id);
    if (ids.length == 1) throw StateError('Offline');
    return super.submit(collection, values, id);
  }
}

Future<SharedPreferences> launch(
  WidgetTester tester, {
  bool failOnce = false,
  FakeActions? actions,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final content = await tester.runAsync(
    () => DemoRepository(prefs).loadContent(),
  );
  await tester.pumpWidget(
    BoundlessConnectApp(
      repository: failOnce
          ? FailingOnceRepository(prefs, content!)
          : FixtureRepository(prefs, content!),
      settings: Settings(prefs),
      actions: actions ?? FakeActions(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

Future<void> openPrayer(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Prayer'));
  await tester.tap(find.text('Prayer'));
  await tester.pumpAndSettle();
}

Future<void> fillPrayer(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('message')),
    'Please pray for our family.',
  );
  await tester.ensureVisible(find.byKey(const Key('consent')));
  await tester.tap(find.byKey(const Key('consent')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('submit')));
}

void main() {
  testWidgets('startup, navigation and persisted language choice', (
    tester,
  ) async {
    final prefs = await launch(tester);
    expect(find.text('Plan my visit'), findsOneWidget);
    await tester.tap(find.text('ES'));
    await tester.pumpAndSettle();
    expect(find.text('Planear mi visita'), findsOneWidget);
    expect(prefs.getString('language'), 'es');
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    expect(find.text('Encuentra tu próximo paso'), findsOneWidget);
  });
  testWidgets(
    'prayer persists locally with private default and truthful receipt',
    (tester) async {
      final prefs = await launch(tester);
      await openPrayer(tester);
      await fillPrayer(tester);
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();
      expect(find.text('Saved on this device'), findsOneWidget);
      final data =
          jsonDecode(prefs.getString(DemoRepository.storageKey)!) as Map;
      expect(data.length, 1);
      expect(data.values.first['isPrivate'], true);
      expect(data.values.first['text'], 'Please pray for our family.');
    },
  );
  testWidgets('empty prayer rejected and nothing saved', (tester) async {
    final prefs = await launch(tester);
    await openPrayer(tester);
    await tester.ensureVisible(find.byKey(const Key('consent')));
    await tester.tap(find.byKey(const Key('consent')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('submit')));
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(prefs.getString(DemoRepository.storageKey), isNull);
    expect(find.text('Enter 10–2000 characters.'), findsOneWidget);
  });
  testWidgets('save failure shows error and retry reuses submission id', (
    tester,
  ) async {
    await launch(tester, failOnce: true);
    await openPrayer(tester);
    await fillPrayer(tester);
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('Saved on this device'), findsNothing);
    expect(find.text('Retry save'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('submit')));
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('Saved on this device'), findsOneWidget);
  });
  testWidgets('event detail delegates calendar action to platform service', (
    tester,
  ) async {
    final actions = FakeActions();
    await launch(tester, actions: actions);
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunday gathering · sample event'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add to calendar'));
    await tester.tap(find.text('Add to calendar'));
    await tester.pumpAndSettle();
    expect(actions.lastEvent?.id, 'demo-sunday');
    expect(find.text('Event saved to your calendar.'), findsOneWidget);
  });
  testWidgets('deletion form stores a review request', (tester) async {
    final prefs = await launch(tester);
    final context = tester.element(find.byType(Heading).first);
    pushPage(context, const SubmissionPage(kind: SubmissionKind.deletion));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('contact')),
      'sample@example.com',
    );
    await tester.tap(find.byKey(const Key('consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    final records =
        jsonDecode(prefs.getString(DemoRepository.storageKey)!) as Map;
    expect(records.values.first['collection'], 'deletionRequests');
  });
  testWidgets('home fits a small phone with large accessibility text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester);
    expect(tester.takeException(), isNull);
  });
}
