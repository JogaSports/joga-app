import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joga_sports/app.dart';
import 'package:joga_sports/core/di/app_services.dart';
import 'package:joga_sports/features/demo/pitch_stories.dart';

void main() {
  Future<AppServices> openOnPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = AppServices.fake(latency: Duration.zero);
    await tester.pumpWidget(JogaApp(services: services));
    await tester.pump();
    return services;
  }

  // Home has live countdowns, so pump a moment rather than settle.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('phone: Pitch opens the stories and Next walks them',
      (tester) async {
    await openOnPhone(tester);

    expect(find.text('Pitch'), findsOneWidget);
    await tester.tap(find.text('Pitch'));
    await settle(tester);

    expect(find.text('Player story'), findsOneWidget);
    expect(find.text('Host story'), findsOneWidget);
    expect(find.text('Pitch'), findsNothing, reason: 'pill hides under sheet');

    await tester.ensureVisible(find.text('Next step'));
    await tester.tap(find.text('Next step'));
    await settle(tester);

    expect(find.text('Player story'), findsNothing, reason: 'sheet closed');
    expect(find.text('1/${PitchStory.player.steps.length}'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('2/${PitchStory.player.steps.length}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone: Host story from the sheet', (tester) async {
    await openOnPhone(tester);
    await tester.tap(find.text('Pitch'));
    await settle(tester);

    await tester.tap(find.text('Host story'));
    await tester.pump();
    await tester.tap(find.text('Your pitches'));
    await settle(tester);

    expect(find.text('YOUR PITCHES'), findsOneWidget);
    expect(find.text('1/${PitchStory.host.steps.length}'), findsOneWidget);
  });

  testWidgets('long-press hides the pill until switched back on',
      (tester) async {
    final services = await openOnPhone(tester);

    await tester.longPress(find.text('Pitch'));
    await tester.pump();

    expect(services.settings.pitchButton, isFalse);
    expect(find.text('Pitch'), findsNothing);

    services.settings.pitchButton = true;
    await tester.pump();
    expect(find.text('Pitch'), findsOneWidget);
  });

  testWidgets('medium screens get the pill instead of the panel',
      (tester) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      JogaApp(services: AppServices.fake(latency: Duration.zero)),
    );
    await tester.pump();

    expect(find.text('Pitch'), findsOneWidget);
    expect(find.text('Next step'), findsNothing);
  });

  test('controller walks a story and stops at the end', () {
    final pitch = PitchController();
    expect(pitch.started, isFalse);
    pitch.pick(PitchStory.host);
    for (final _ in PitchStory.host.steps) {
      expect(pitch.next(), isNotNull);
    }
    expect(pitch.atEnd, isTrue);
    expect(pitch.next(), isNull);
    pitch.finish();
    expect(pitch.started, isFalse);
  });
}
