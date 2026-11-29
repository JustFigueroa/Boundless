// Optional developer render command:
// flutter test tool/render_test.dart --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:boundless_connect/main.dart';
import 'package:boundless_connect/src/models/content.dart';
import 'package:boundless_connect/src/services/repository.dart';
import 'package:boundless_connect/src/services/settings.dart';

class RenderRepository extends DemoRepository {
  RenderRepository(super.preferences, this.content);
  final ChurchContent content;
  @override
  Future<ChurchContent> loadContent() async => content;
}

void main() {
  testWidgets('render phone screens', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // This file is executed by flutter test as an optional rendering tool.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final content = await tester.runAsync(
      () => DemoRepository(prefs).loadContent(),
    );
    await tester.runAsync(() async {
      final font = FontLoader('Unbounded')
        ..addFont(rootBundle.load('assets/fonts/Unbounded.ttf'));
      await font.load();
      final body = FontLoader('Poppins')
        ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
      await body.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    await tester.pumpWidget(
      BoundlessConnectApp(
        repository: RenderRepository(prefs, content!),
        settings: Settings(prefs),
      ),
    );
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/logo.png'),
        tester.element(find.byType(Scaffold).first),
      );
      await precacheImage(
        const AssetImage('assets/worship.webp'),
        tester.element(find.byType(Scaffold).first),
      );
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/qa-home.png'),
    );
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/qa-connect.png'),
    );
  });
}
