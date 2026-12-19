import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'fake_seed.dart';

/// In-memory stand-in for the real backend.
///
/// Holds all demo state for the session and notifies listeners whenever
/// something changes, so every screen showing that data refreshes. Replaced
/// by Supabase in the real app; nothing outside `data/fake` knows it exists.
class FakeDatabase extends ChangeNotifier {
  FakeDatabase({
    this.latency = const Duration(milliseconds: 120),
    DateTime? now,
    this.homeCity = City.london,
  }) : seededAt = now ?? DateTime.now() {
    _seed();
  }

  /// Simulated network delay, so loading states are visible in the demo.
  final Duration latency;
  final DateTime seededAt;

  /// Where Ray lives. His games, history and wallet are built here.
  /// Changed from the presenter panel with [setHomeCity].
  City homeCity;

  late Player me;
  final Map<String, Game> games = {};
  final Map<String, Game> finishedGames = {};
  final Map<String, MatchSheet> submittedSheets = {};
  final Map<String, SpaceHold> holds = {};
  final Set<String> waitlist = {};
  final List<MatchResult> results = [];
  final Map<String, List<Reward>> rewardsByGame = {};
  final List<WalletEntry> walletEntries = [];
  final Map<StatsPeriod, StatCounters> counters = {};
  final List<FormEntry> form = [];
  final List<bool> lastTwelveWeeks = [];

  AuthStatus authStatus = AuthStatus.signedOut;
  String? pendingEmail;
  final List<Person> blocked = [];
  final List<PlayerReport> reports = [];

  int streakWeeks = 4;
  int bestStreakWeeks = 9;
  bool playedThisWeek = false;

  /// Games created from the host screens this session, oldest first.
  final List<String> createdGameIds = [];
  final List<Timer> _liveFills = [];

  /// How often a player joins a newly created game in the demo. Off when
  /// [latency] is zero (tests), so nothing changes behind a test's back.
  Duration get liveFillEvery => const Duration(milliseconds: 2500);

  bool get signedIn => authStatus == AuthStatus.signedIn;

  /// Demo: [joiners] book [gameId] one at a time until one space is left,
  /// so the presenter can show a new game filling up.
  void startLiveFill(String gameId, List<Person> joiners) {
    if (latency == Duration.zero) return;
    final queue = List<Person>.of(joiners);
    late final Timer timer;
    timer = Timer.periodic(liveFillEvery, (_) {
      final game = games[gameId];
      if (game == null || game.spacesLeft <= 1 || queue.isEmpty) {
        timer.cancel();
        return;
      }
      final next = queue.removeAt(0);
      if (game.hasPlayer(next.id)) return;
      games[gameId] = game.copyWith(players: [...game.players, next]);
      changed();
    });
    _liveFills.add(timer);
  }

  int _nextId = 1000;

  String newId(String prefix) => '$prefix-${_nextId++}';

  DateTime get now => DateTime.now();

  Future<void> wait() => Future<void>.delayed(latency);

  /// Call after every write.
  void changed() => notifyListeners();

  Game game(String id) {
    final game = games[id] ?? finishedGames[id];
    if (game == null) throw StateError('Game $id not found');
    return game;
  }

  int get walletBalancePence =>
      walletEntries.fold(0, (sum, e) => sum + e.amountPence);

  /// Demo only: puts everything back to the starting state and signs out,
  /// so each run of the demo starts clean. Ray stays in the city the
  /// presenter picked.
  void reset() {
    _clear();
    authStatus = AuthStatus.signedOut;
    pendingEmail = null;
    _seed(DateTime.now());
    changed();
  }

  /// Demo only: moves Ray to [city] and rebuilds his world there (games,
  /// history, wallet), starting fresh. Keeps him signed in.
  void setHomeCity(City city) {
    if (city == homeCity) return;
    homeCity = city;
    _clear();
    _seed(DateTime.now());
    changed();
  }

  void _clear() {
    for (final timer in _liveFills) {
      timer.cancel();
    }
    _liveFills.clear();
    createdGameIds.clear();
    games.clear();
    finishedGames.clear();
    submittedSheets.clear();
    holds.clear();
    waitlist.clear();
    results.clear();
    rewardsByGame.clear();
    walletEntries.clear();
    counters.clear();
    form.clear();
    lastTwelveWeeks.clear();
    blocked.clear();
    reports.clear();
    streakWeeks = 4;
    bestStreakWeeks = 9;
    playedThisWeek = false;
  }

  void _seed([DateTime? when]) {
    final at = when ?? seededAt;
    final city = homeCity;
    me = FakeSeed.player(at, city);
    for (final g in FakeSeed.games(at, city)) {
      games[g.id] = g;
    }
    for (final g in FakeSeed.finishedToday(at, city)) {
      finishedGames[g.id] = g;
    }
    results
      ..add(FakeSeed.lastResult(at, city))
      ..addAll(FakeSeed.olderResults(at, city));
    rewardsByGame[FakeSeed.lastPlayedGameId] = FakeSeed.lastResultRewards;
    walletEntries.addAll(FakeSeed.walletEntries(at, city));
    form.addAll(FakeSeed.form);
    lastTwelveWeeks.addAll(FakeSeed.lastTwelveWeeks);
    counters
      ..[StatsPeriod.career] = StatCounters(24, 18, 11, 4, 14)
      ..[StatsPeriod.season] = StatCounters(12, 8, 6, 2, 7)
      ..[StatsPeriod.month] = StatCounters(4, 5, 3, 1, 3);
  }
}

/// Mutable running totals for one stats period.
class StatCounters {
  StatCounters(this.games, this.goals, this.assists, this.potm, this.wins);

  int games;
  int goals;
  int assists;
  int potm;
  int wins;
}
