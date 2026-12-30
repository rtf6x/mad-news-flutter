import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_news_flutter/main.dart';
import 'package:mad_news_flutter/src/generator.dart';
import 'package:mad_news_flutter/src/models/headline_entry.dart';
import 'package:mad_news_flutter/src/screens/home_screen.dart';
import 'package:mad_news_flutter/src/services/settings_service.dart';
import 'package:rootfox_core/ads.dart';
import 'package:rootfox_core/rootfox_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Recorder implements AdInvocation {
  final events = <AdEvent>[];

  @override
  FutureOr<void> run(AdEvent event, FutureOr<void> Function() continueAction) {
    events.add(event);
    return const DisabledAdInvocation().run(event, continueAction);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SettingsService settings;

  setUpAll(GeneratorData.load);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = await SettingsService.create();
  });

  testWidgets('app starts, generates a headline and shows the pager', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(MadNewsApp(settings: settings));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(PageView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('app uses the shared RootFox theme, not the purple default', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(MadNewsApp(settings: settings));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.colorScheme.primary, RootFoxColors.accent);
    expect(app.theme!.scaffoldBackgroundColor, RootFoxColors.bg);
  });

  final home = find.byType(HomeScreen);
  final refresh = find.descendant(
    of: home,
    matching: find.widgetWithIcon(IconButton, Icons.refresh),
  );
  HeadlineEntry currentEntry(WidgetTester tester) =>
      tester.widget<HomeScreen>(home).entry;
  String fullHeadline(HeadlineEntry entry) =>
      '${entry.person} ${entry.action} ${entry.conclusion}'.trim();

  for (final (name, key) in [
    ('Enter', LogicalKeyboardKey.enter),
    ('Space', LogicalKeyboardKey.space),
  ]) {
    testWidgets('Tab then $name generates one headline', (tester) async {
      await tester.pumpWidget(MadNewsApp(settings: settings));
      await tester.pumpAndSettle();
      final initial = currentEntry(tester);
      final historyCount = (await settings.loadHistory()).length;
      final result = find.bySemanticsLabel(fullHeadline(initial));
      final initialNode = tester.getSemantics(result);
      final resultNodeId = initialNode.id;
      expect(initialNode, isSemantics(isLiveRegion: true, hasTapAction: false));
      expect(find.bySemanticsLabel(initial.person), findsNothing);
      expect(find.bySemanticsLabel(initial.action), findsNothing);
      expect(find.bySemanticsLabel(initial.conclusion), findsNothing);

      expect(
        tester.getSemantics(refresh),
        isSemantics(
          label: 'New headline',
          isButton: true,
          isFocused: false,
          hasTapAction: true,
        ),
      );
      expect(find.bySemanticsLabel('New headline'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(refresh), isSemantics(isFocused: true));
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();

      final updated = currentEntry(tester);
      expect(updated, isNot(same(initial)));
      final history = await settings.loadHistory();
      expect(history, hasLength(historyCount + 1));
      expect(history.first.toJson(), updated.toJson());
      final updatedNode = tester.getSemantics(
        find.bySemanticsLabel(fullHeadline(updated)),
      );
      expect(updatedNode.id, resultNodeId);
      expect(updatedNode, isSemantics(isLiveRegion: true, hasTapAction: false));
      expect(tester.getSemantics(refresh), isSemantics(isFocused: true));
    });
  }

  testWidgets('button and background taps generate once; recall blocks both', (
    tester,
  ) async {
    final recorder = _Recorder();
    await tester.pumpWidget(MadNewsApp(settings: settings, adInvocation: recorder));
    await tester.pumpAndSettle();
    expect(recorder.events, isEmpty);
    final initial = currentEntry(tester);
    final historyCount = (await settings.loadHistory()).length;
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    final refreshed = await settings.loadHistory();
    expect(refreshed, hasLength(historyCount + 1));
    expect(refreshed.first.toJson(), currentEntry(tester).toJson());
    expect(recorder.events, [AdEvent.generate]);
    const background = Offset(10, 10);
    await tester.tapAt(background);
    await tester.pumpAndSettle();
    expect((await settings.loadHistory()).length, historyCount + 2);
    expect(recorder.events, [AdEvent.generate, AdEvent.generate]);

    await tester.tap(find.bySemanticsLabel('History & settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(initial.preview).last);
    await tester.pump();
    await tester.pump();
    expect(currentEntry(tester).toJson(), initial.toJson());
    expect(
      tester.getSemantics(find.bySemanticsLabel(fullHeadline(initial))),
      isSemantics(isLiveRegion: true, hasTapAction: false),
    );
    expect(tester.widget<IconButton>(refresh).onPressed, isNull);
    expect(
      tester.getSemantics(refresh),
      isSemantics(isButton: true, isFocusable: false, hasTapAction: false),
    );
    await tester.tap(refresh);
    await tester.tapAt(background);
    await tester.pump();
    expect(currentEntry(tester).toJson(), initial.toJson());
    expect((await settings.loadHistory()).length, historyCount + 2);
    expect(recorder.events, [AdEvent.generate, AdEvent.generate]);

    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<IconButton>(refresh).onPressed, isNotNull);
  });

  testWidgets('locale change on resume generates without dispatch', (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(MadNewsApp(settings: settings, adInvocation: recorder));
    await tester.pumpAndSettle();
    final before = await settings.loadHistory();
    await settings.setAndroidLocaleOverride('ru');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    final after = await settings.loadHistory();
    expect(after, hasLength(before.length + 1));
    expect(currentEntry(tester).toJson(), after.first.toJson());
    expect(recorder.events, isEmpty);
  });

  testWidgets('refresh button has a Russian accessible name', (tester) async {
    await settings.setAndroidLocaleOverride('ru');
    await tester.pumpWidget(MadNewsApp(settings: settings));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(refresh),
      isSemantics(label: 'Новый заголовок', isButton: true, hasTapAction: true),
    );
  });
}
