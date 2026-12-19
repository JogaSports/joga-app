import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joga_sports/app.dart';
import 'package:joga_sports/core/di/app_services.dart';
import 'package:joga_sports/core/l10n/strings_en.dart';
import 'package:joga_sports/core/platform/device_actions.dart';
import 'package:joga_sports/data/fake/fake_seed.dart';
import 'package:joga_sports/data/models/models.dart';
import 'package:joga_sports/features/impact/impact_screen.dart';

void main() {
  group('demo city', () {
    late AppServices services;

    setUp(() => services = AppServices.fake(latency: Duration.zero));

    test("Ray lives in London, with tonight's game there", () async {
      final me = await services.player.currentPlayer();
      final tonight = await services.games.getGame(FakeSeed.tonightGameId);
      final results = await services.player.recentResults();

      expect(me.city, City.london);
      expect(services.demoCity!(), City.london);
      expect(tonight.city, City.london);
      expect(tonight.hasPlayer(FakeSeed.ray.id), isTrue);
      expect(results.first.venueName, FakeSeed.home(City.london).main.name);
    });

    test('London has plenty of games to show', () async {
      final london =
          await services.games.findGames(const GameFilter(city: City.london));
      expect(london.length, greaterThanOrEqualTo(8));
    });

    test('switching city rebuilds his games and history there', () async {
      await services.auth.signInWithApple();
      services.setDemoCity!(City.nairobi);

      final me = await services.player.currentPlayer();
      final tonight = await services.games.getGame(FakeSeed.tonightGameId);
      final results = await services.player.recentResults();
      final wallet = await services.wallet.wallet();
      final mine = await services.player.homeSummary();

      expect(services.auth.status, AuthStatus.signedIn,
          reason: 'the presenter stays signed in');
      expect(me.city, City.nairobi);
      expect(tonight.city, City.nairobi);
      expect(tonight.currency, Currency.kes);
      expect(results.first.venueName, FakeSeed.home(City.nairobi).main.name);
      expect(
        wallet.entries.where((e) => e.type == WalletEntryType.booking),
        isEmpty,
        reason: 'no pound bookings outside the UK',
      );
      expect(mine.stats.bestVenue, FakeSeed.home(City.nairobi).main.name);
    });

    test('every city has a full game, a last space and Ray tonight', () async {
      for (final city in City.values) {
        services.setDemoCity!(city);
        final full = await services.games.getGame(FakeSeed.fullGameId);
        final last = await services.games.getGame(FakeSeed.lastSpaceGameId);
        final tonight = await services.games.getGame(FakeSeed.tonightGameId);

        expect(full.isFull, isTrue, reason: city.label);
        expect(last.spacesLeft, 1, reason: city.label);
        expect(tonight.hasPlayer(FakeSeed.ray.id), isTrue, reason: city.label);
        expect(
          tonight.players.map((p) => p.id).toSet().length,
          tonight.players.length,
          reason: '${city.label}: nobody listed twice',
        );
      }
    });

    test('reset keeps the chosen city and signs out', () async {
      await services.auth.signInWithApple();
      services.setDemoCity!(City.bristol);
      services.resetDemo!();

      final me = await services.player.currentPlayer();
      expect(me.city, City.bristol);
      expect(services.auth.status, AuthStatus.signedOut);
    });
  });

  group('hand-offs', () {
    test('calendar file has the game in UTC with a reminder', () {
      final ics = DeviceActions.calendarFile(
        id: 'g-100',
        title: 'Joga · 5-a-side at Hackney Wick 3G',
        location: 'Hackney Wick 3G, Hackney Wick, London E9',
        details: 'Pitch 1. Arrive early; bring both kits',
        startsAt: DateTime.utc(2026, 12, 19, 19, 30),
        duration: const Duration(minutes: 60),
        createdAt: DateTime.utc(2026, 12, 19, 9),
      );
      final lines = ics.split('\r\n');

      expect(lines.first, 'BEGIN:VCALENDAR');
      expect(lines, contains('DTSTART:20261219T193000Z'));
      expect(lines, contains('DTEND:20261219T203000Z'));
      expect(lines, contains('UID:g-100@jogasports.co.uk'));
      expect(lines, contains('TRIGGER:-PT2H'));
      expect(lines, contains(r'LOCATION:Hackney Wick 3G\, Hackney Wick\, London E9'));
      expect(lines, contains(r'DESCRIPTION:Pitch 1. Arrive early\; bring both kits'));
    });

    test('impact report lists every city and the privacy note', () async {
      final services = AppServices.fake(latency: Duration.zero);
      final data = await services.impact.dashboard(ImpactPeriod.month);
      final csv = ImpactReport.csv(
        data,
        const EnStrings(),
        generatedAt: DateTime(2026, 12, 19),
      );

      for (final city in City.values) {
        expect(csv, contains('${city.label},'));
      }
      expect(csv, contains('Active players,1284'));
      expect(csv, contains('No individual player can be identified.'));
    });
  });

  testWidgets('presenter panel walks a story and switches city',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final services = AppServices.fake(latency: Duration.zero);
    await tester.pumpWidget(JogaApp(services: services));
    await tester.pumpAndSettle();

    expect(find.text('Player story'), findsOneWidget);
    expect(find.text('Next step'), findsOneWidget);

    await tester.tap(find.text('Host story'));
    await tester.pumpAndSettle();
    expect(find.text('Match control'), findsWidgets);

    await tester.tap(find.text('Nairobi').first);
    // Home has live countdowns, so pump a moment rather than settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(services.demoCity!(), City.nairobi);
    expect(tester.takeException(), isNull);
  });
}
