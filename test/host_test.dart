import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joga_sports/app.dart';
import 'package:joga_sports/core/di/app_services.dart';
import 'package:joga_sports/core/router/routes.dart';
import 'package:joga_sports/data/fake/fake_seed.dart';
import 'package:joga_sports/data/models/models.dart';
import 'package:joga_sports/features/demo/presenter_frame.dart';

void main() {
  late AppServices services;

  setUp(() => services = AppServices.fake(latency: Duration.zero));

  NewGame newGame(Venue venue, {Duration from = const Duration(days: 1)}) =>
      NewGame(
        venue: venue,
        pitch: 'Pitch 2',
        startsAt: DateTime.now().add(from),
        format: GameFormat.sevenASide,
        pricePence: 850,
        tags: const [GameTag.beginner],
      );

  test("the host's venues are Ray's two regulars in his city", () async {
    final venues = await services.host.venues();
    final home = FakeSeed.home(City.london);
    expect(venues.map((v) => v.id), [home.main.id, home.second.id]);
  });

  test('dashboard figures add up', () async {
    final data = await services.host.dashboard();

    expect(data.venue.city, City.london);
    expect(data.currency, Currency.gbp);
    expect(data.fillByDay, hasLength(7));
    expect(data.paidToYouMinor, greaterThan(0));
    expect(data.payouts.first.paid, isFalse, reason: 'next one is scheduled');
    expect(data.payouts.skip(1).every((p) => p.paid), isTrue);
    expect(data.payouts.first.date.weekday, DateTime.friday);
    expect(
      data.upcoming.every((g) => g.venue.id == data.venue.id),
      isTrue,
    );
    expect(data.upcoming, isNotEmpty);
  });

  test('switching venue shows that venue', () async {
    final venues = await services.host.venues();
    final data = await services.host.dashboard(venueId: venues.last.id);
    expect(data.venue.id, venues.last.id);
  });

  test('a created game is live in Find and counted for the venue', () async {
    final venue = (await services.host.venues()).first;
    final before = await services.host.dashboard(venueId: venue.id);

    final game = await services.host.createGame(newGame(venue));

    expect(game.booked, 0);
    expect(game.organiser.id, FakeSeed.ray.id);
    final find =
        await services.games.findGames(const GameFilter(city: City.london));
    expect(find.map((g) => g.id), contains(game.id));

    final after = await services.host.dashboard(venueId: venue.id);
    expect(after.gamesHosted, before.gamesHosted + 1);
    expect(after.upcoming.map((g) => g.id), contains(game.id));
  });

  test('players can book a created game', () async {
    await services.auth.signInWithApple();
    final venue = (await services.host.venues()).first;
    final game = await services.host.createGame(newGame(venue));

    final quote = await services.bookings.quote(game.id);
    expect(quote.gamePence, 850);
  });

  test('a kick-off in the past is refused', () async {
    final venue = (await services.host.venues()).first;
    await expectLater(
      services.host
          .createGame(newGame(venue, from: const Duration(hours: -1))),
      throwsA(isA<StateError>()),
    );
  });

  test('reset clears created games', () async {
    final venue = (await services.host.venues()).first;
    final game = await services.host.createGame(newGame(venue));
    services.resetDemo!();
    await expectLater(
      services.games.getGame(game.id),
      throwsA(isA<StateError>()),
    );
  });

  group('screens at phone size', () {
    Future<void> open(WidgetTester tester, String path) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await services.auth.signInWithApple();
      await tester.pumpWidget(JogaApp(services: services));
      await tester.pump();
      tester.widget<PresenterFrame>(find.byType(PresenterFrame)).router.go(path);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('host dashboard', (tester) async {
      await open(tester, Routes.host);
      expect(find.text('YOUR PITCHES'), findsOneWidget);
      expect(find.text('PAID TO YOU'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('create a game', (tester) async {
      await open(tester, Routes.newGame);
      expect(find.text('CREATE A GAME'), findsWidgets);
      expect(find.text('Put it live'.toUpperCase()), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
