import '../../core/config/app_config.dart';
import '../../core/utils/formatters.dart';
import '../models/models.dart';
import '../repositories/admin_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/booking_repository.dart';
import '../repositories/compete_repository.dart';
import '../repositories/games_repository.dart';
import '../repositories/host_repository.dart';
import '../repositories/impact_repository.dart';
import '../repositories/match_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/player_repository.dart';
import '../repositories/safety_repository.dart';
import '../repositories/wallet_repository.dart';
import 'fake_database.dart';
import 'fake_seed.dart';

// Fake implementations of every repository, backed by [FakeDatabase].
// Each one mirrors what the real Supabase version will do, so screens
// don't change when the real backend is wired in.

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this._db);
  final FakeDatabase _db;

  // Demo triggers so error states can be shown on purpose:
  //  - sign in with the password "wrong-password" -> wrong password
  //  - sign up with an email containing "taken"   -> email already in use
  //  - verify with the code 000000                 -> invalid code
  static const wrongPassword = 'wrong-password';
  static const invalidCode = '000000';

  @override
  AuthStatus get status => _db.authStatus;

  @override
  bool get isSignedIn => _db.signedIn;

  @override
  String? get pendingEmail => _db.pendingEmail;

  void _set(AuthStatus status) {
    _db.authStatus = status;
    _db.changed();
  }

  /// Apple and Google sign in as Ray, an existing player.
  @override
  Future<void> signInWithApple() async {
    await _db.wait();
    _set(AuthStatus.signedIn);
  }

  @override
  Future<void> signInWithGoogle() async {
    await _db.wait();
    _set(AuthStatus.signedIn);
  }

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _db.wait();
    if (password == wrongPassword) {
      throw const AuthFailure(AuthError.wrongPassword);
    }
    _set(AuthStatus.signedIn);
  }

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    await _db.wait();
    if (email.toLowerCase().contains('taken')) {
      throw const AuthFailure(AuthError.emailInUse);
    }
    _db.pendingEmail = email;
    _set(AuthStatus.needsVerification);
  }

  @override
  Future<void> verifyEmail(String code) async {
    await _db.wait();
    if (code == invalidCode || code.length != 6) {
      throw const AuthFailure(AuthError.invalidCode);
    }
    _set(AuthStatus.needsProfile);
  }

  @override
  Future<void> resendCode() => _db.wait();

  @override
  Future<void> sendPasswordReset(String email) => _db.wait();

  @override
  Future<void> setNewPassword(String password) async {
    await _db.wait();
    _set(AuthStatus.signedIn);
  }

  @override
  Future<void> completeProfile(ProfileSetup profile) async {
    await _db.wait();
    // Demo: build the new player's games and history in the city they
    // picked, so Find and Home show games near them.
    _db.setHomeCity(profile.city);
    _db.me = _db.me.copyWith(
      person: Person(
        id: _db.me.id,
        firstName: profile.firstName,
        lastName: profile.lastName,
      ),
      position: profile.position,
      foot: profile.foot,
      city: profile.city,
    );
    _db.pendingEmail = null;
    _set(AuthStatus.signedIn);
  }

  @override
  Future<void> signOut() async {
    await _db.wait();
    _set(AuthStatus.signedOut);
  }
}

class FakeGamesRepository implements GamesRepository {
  FakeGamesRepository(this._db);
  final FakeDatabase _db;

  Iterable<Game> get _upcoming => _db.games.values
      .where((g) => g.startsAt.isAfter(_db.now))
      .toList()
    ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  @override
  Future<List<Game>> findGames(GameFilter filter) async {
    await _db.wait();
    // "Tonight", "Tomorrow" and "Weekend" mean on the city's own clock.
    final cityNow = filter.city.wallClock(_db.now);
    final today = DateTime.utc(cityNow.year, cityNow.month, cityNow.day);
    bool matchesDay(DateTime startsAt) {
      final d = filter.city.wallClock(startsAt);
      final diff = DateTime.utc(d.year, d.month, d.day).difference(today).inDays;
      return switch (filter.day) {
        DayFilter.all => true,
        DayFilter.today => diff == 0,
        DayFilter.tomorrow => diff == 1,
        DayFilter.weekend =>
          d.weekday == DateTime.saturday || d.weekday == DateTime.sunday,
      };
    }

    return _upcoming
        .where((g) => g.venue.city == filter.city)
        .where((g) => matchesDay(g.startsAt))
        .where((g) => filter.format == null || g.format == filter.format)
        .where((g) => filter.tag == null || g.tags.contains(filter.tag))
        .where(
          (g) =>
              filter.maxPricePence == null ||
              g.pricePence <= filter.maxPricePence!,
        )
        .toList();
  }

  @override
  Future<List<Game>> recommendedFor(String playerId) async {
    await _db.wait();
    final me = _db.me;
    return _upcoming
        .where((g) => g.venue.city == me.city)
        .where((g) => !g.isFull && !g.hasPlayer(playerId))
        .take(3)
        .toList();
  }

  @override
  Future<Game> getGame(String gameId) async {
    await _db.wait();
    return _db.game(gameId);
  }

  @override
  Future<List<Game>> upcomingFor(String playerId) async {
    await _db.wait();
    final since = _db.now.subtract(const Duration(hours: 2));
    return _db.games.values
        .where((g) => g.hasPlayer(playerId) && g.startsAt.isAfter(since))
        .where((g) => !_db.submittedSheets.containsKey(g.id))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }
}

class FakeBookingRepository implements BookingRepository {
  FakeBookingRepository(this._db);
  final FakeDatabase _db;

  @override
  Future<BookingQuote> quote(String gameId) async {
    await _db.wait();
    return _quoteFor(_db.game(gameId));
  }

  /// Price breakdown in the game's currency. The wallet holds pounds, so
  /// it's only offered on UK games for now.
  BookingQuote _quoteFor(Game game) => BookingQuote(
        gamePence: game.pricePence,
        feePence: _db.me.isMember ? 0 : game.city.bookingFeeMinor,
        walletAvailablePence:
            game.city.usesWallet ? _db.walletBalancePence : 0,
        isMember: _db.me.isMember,
        currency: game.currency,
      );

  @override
  Future<SpaceHold> holdSpace(String gameId) async {
    await _db.wait();
    final game = _db.game(gameId);
    if (game.isFull) throw StateError('This game is full');
    final hold = SpaceHold(
      id: _db.newId('hold'),
      gameId: gameId,
      expiresAt: _db.now.add(AppConfig.spaceHold),
    );
    _db.holds[hold.id] = hold;
    return hold;
  }

  @override
  Future<Booking> confirm(SpaceHold hold, {required bool useWallet}) async {
    await _db.wait();
    if (!_db.holds.containsKey(hold.id) || hold.isExpired(_db.now)) {
      throw StateError('Your hold expired. Please try again.');
    }
    _db.holds.remove(hold.id);

    final game = _db.game(hold.gameId);
    final quote = _quoteFor(game);
    final walletUsed = quote.walletAppliedPence(useWallet: useWallet);

    _db.games[game.id] = game.copyWith(
      players: [...game.players, _db.me.person],
    );
    if (walletUsed > 0) {
      _db.walletEntries.add(
        WalletEntry(
          label: 'Game booking · ${game.venue.name}',
          type: WalletEntryType.booking,
          amountPence: -walletUsed,
          date: _db.now,
        ),
      );
    }
    _db.changed();

    return Booking(
      id: _db.newId('booking'),
      gameId: game.id,
      playerId: _db.me.id,
      paidPence: quote.totalPence(useWallet: useWallet),
      walletUsedPence: walletUsed,
      createdAt: _db.now,
    );
  }

  @override
  Future<CancelOutcome> cancel(String gameId) async {
    await _db.wait();
    final game = _db.game(gameId);
    _db.games[gameId] = game.copyWith(
      players: game.players.where((p) => p.id != _db.me.id).toList(),
    );

    final insideFreeWindow =
        game.startsAt.difference(_db.now) >= AppConfig.freeCancellation;
    if (insideFreeWindow && game.city.usesWallet) {
      _db.walletEntries.add(
        WalletEntry(
          label: 'Refund · ${game.venue.name}',
          type: WalletEntryType.refund,
          amountPence: game.pricePence,
          date: _db.now,
        ),
      );
    }
    _db.changed();
    return insideFreeWindow
        ? CancelOutcome.refunded
        : CancelOutcome.refundIfFilled;
  }

  @override
  Future<void> joinWaitlist(String gameId) async {
    await _db.wait();
    _db.waitlist.add(gameId);
    _db.changed();
  }
}

class FakePlayerRepository implements PlayerRepository {
  FakePlayerRepository(this._db);
  final FakeDatabase _db;

  static const _gameMilestones = [10, 25, 50, 100, 250];

  @override
  Future<Player> currentPlayer() async {
    await _db.wait();
    return _db.me;
  }

  @override
  Future<HomeSummary> homeSummary() async {
    await _db.wait();
    return HomeSummary(
      stats: _stats(StatsPeriod.season),
      streak: _streak(),
      lastResult: _db.results.isEmpty ? null : _db.results.first,
    );
  }

  @override
  Future<PlayerStats> stats(StatsPeriod period) async {
    await _db.wait();
    return _stats(period);
  }

  @override
  Future<Streak> streak() async {
    await _db.wait();
    return _streak();
  }

  @override
  Future<List<MatchResult>> recentResults() async {
    await _db.wait();
    return List.unmodifiable(_db.results);
  }

  @override
  Future<PostGameSummary> postGame(String gameId) async {
    await _db.wait();
    final result = _db.results.firstWhere(
      (r) => r.gameId == gameId,
      orElse: () => throw StateError('No result for game $gameId yet'),
    );
    return PostGameSummary(
      result: result,
      streakWeeks: _db.streakWeeks,
      unlocked: _db.rewardsByGame[gameId] ?? const [],
      nextMilestone: _nextGamesMilestone(),
    );
  }

  @override
  Future<void> setRole(UserRole role) async {
    _db.me = _db.me.copyWith(role: role);
    _db.changed();
  }

  PlayerStats _stats(StatsPeriod period) {
    final c = _db.counters[period]!;
    return PlayerStats(
      period: period,
      games: c.games,
      goals: c.goals,
      assists: c.assists,
      potm: c.potm,
      wins: c.wins,
      form: List.unmodifiable(_db.form),
      bestVenue: FakeSeed.home(_db.me.city).main.name,
      cityRank: 8,
    );
  }

  Streak _streak() {
    final now = _db.now;
    final sunday = DateTime(now.year, now.month, now.day + (7 - now.weekday));
    return Streak(
      currentWeeks: _db.streakWeeks,
      bestWeeks: _db.bestStreakWeeks,
      lastTwelveWeeks: List.unmodifiable(_db.lastTwelveWeeks),
      playedThisWeek: _db.playedThisWeek,
      weekEndsAt: DateTime(sunday.year, sunday.month, sunday.day, 23, 59),
      nextReward: Milestone(
        title: '10-week streak',
        progress: _db.streakWeeks,
        target: 10,
        rewardLabel: _db.me.isMember ? '£10 wallet credit' : '£5 wallet credit',
        isStreak: true,
      ),
      freezesLeft: _db.me.isMember ? 1 : 0,
    );
  }

  Milestone _nextGamesMilestone() {
    final played = _db.counters[StatsPeriod.career]!.games;
    final target = _gameMilestones.firstWhere(
      (m) => m > played,
      orElse: () => played + 100,
    );
    return Milestone(
      title: '$target games played',
      progress: played,
      target: target,
      rewardLabel: 'A free game',
    );
  }
}

class FakeMatchRepository implements MatchRepository {
  FakeMatchRepository(this._db);
  final FakeDatabase _db;

  @override
  Future<MatchSheet> loadSheet(String gameId) async {
    await _db.wait();
    final existing = _db.submittedSheets[gameId];
    if (existing != null) return existing;

    final game = _db.game(gameId);
    final half = (game.players.length / 2).ceil();
    return MatchSheet(
      game: game,
      lines: [
        for (var i = 0; i < game.players.length; i++)
          MatchLine(
            person: game.players[i],
            team: i < half ? Team.white : Team.orange,
          ),
      ],
    );
  }

  @override
  Future<void> submit(MatchSheet sheet) async {
    await _db.wait();
    final game = sheet.game;
    _db.submittedSheets[game.id] = sheet.copyWith(submitted: true);

    final myLine = sheet.lines.where((l) => l.person.id == _db.me.id);
    if (myLine.isEmpty || !myLine.first.attended) {
      _db.changed();
      return;
    }
    final line = myLine.first;
    final other = line.team == Team.white ? Team.orange : Team.white;
    final result = MatchResult(
      gameId: game.id,
      venueName: game.venue.name,
      format: game.format,
      playedAt: game.startsAt,
      myTeam: line.team,
      myScore: sheet.scoreFor(line.team),
      theirScore: sheet.scoreFor(other),
      goals: line.goals,
      assists: line.assists,
      potm: sheet.potmId == _db.me.id,
    );
    _db.results.insert(0, result);
    _applyToStats(result);
    _db.changed();
  }

  void _applyToStats(MatchResult r) {
    for (final c in _db.counters.values) {
      c
        ..games += 1
        ..goals += r.goals
        ..assists += r.assists
        ..potm += r.potm ? 1 : 0
        ..wins += r.won ? 1 : 0;
    }
    _db.form
      ..add(FormEntry(goals: r.goals, assists: r.assists, won: r.won))
      ..removeAt(0);

    final rewards = <Reward>[];
    if (!_db.playedThisWeek) {
      _db.playedThisWeek = true;
      _db.streakWeeks += 1;
      if (_db.streakWeeks > _db.bestStreakWeeks) {
        _db.bestStreakWeeks = _db.streakWeeks;
      }
      _db.lastTwelveWeeks[_db.lastTwelveWeeks.length - 1] = true;
      rewards.add(
        Reward(
          title: '${_db.streakWeeks}-week streak',
          subtitle: 'Play again next week to keep it going',
        ),
      );
    }
    if (r.potm) {
      rewards.add(
        const Reward(title: 'Player of the match', subtitle: 'Picked by the organiser'),
      );
    }

    final career = _db.counters[StatsPeriod.career]!.games;
    if (career == 25 || career == 50 || career == 100) {
      final credit = _db.me.isMember ? 500 : 250;
      rewards.add(
        Reward(
          title: 'Milestone reached',
          subtitle: '$career games played',
          creditPence: credit,
        ),
      );
      _db.walletEntries.add(
        WalletEntry(
          label: '$career games milestone',
          type: WalletEntryType.reward,
          amountPence: credit,
          date: _db.now,
        ),
      );
    }
    _db.rewardsByGame[r.gameId] = rewards;
  }
}

class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository(this._db);
  final FakeDatabase _db;

  @override
  Future<Wallet> wallet() async {
    await _db.wait();
    final career = _db.counters[StatsPeriod.career]!.games;
    final multiplier = _db.me.isMember ? 2 : 1;
    return Wallet(
      entries: _db.walletEntries.reversed.toList(),
      milestones: [
        Milestone(
          title: career < 25 ? '25 games' : '50 games',
          progress: career,
          target: career < 25 ? 25 : 50,
          rewardLabel: Format.money(250 * multiplier),
        ),
        Milestone(
          title: '10-week streak',
          progress: _db.streakWeeks,
          target: 10,
          rewardLabel: Format.money(500 * multiplier),
          isStreak: true,
        ),
        Milestone(
          title: '10 POTM awards',
          progress: _db.counters[StatsPeriod.career]!.potm,
          target: 10,
          rewardLabel: 'Badge',
        ),
      ],
    );
  }
}

class FakeCompeteRepository implements CompeteRepository {
  FakeCompeteRepository(this._db);
  final FakeDatabase _db;

  @override
  Future<Leaderboard> leaderboard(City city, LeaderboardMetric metric) async {
    await _db.wait();
    final pool = FakeSeed.regularsIn(city);
    final base = switch (metric) {
      LeaderboardMetric.goals => [14, 12, 10, 9, 8, 7, 7, 6, 5, 5, 4, 3],
      LeaderboardMetric.assists => [11, 9, 9, 8, 7, 6, 5, 5, 4, 4, 3, 2],
      LeaderboardMetric.potm => [4, 3, 3, 2, 2, 2, 1, 1, 1, 1, 1, 0],
      LeaderboardMetric.streak => [14, 12, 11, 9, 8, 8, 7, 6, 5, 4, 4, 3],
    };

    final entries = <LeaderboardEntry>[];
    if (city == _db.me.city) {
      // Put Ray in 8th so the "you" row is visible.
      final myValue = switch (metric) {
        LeaderboardMetric.goals => _db.counters[StatsPeriod.month]!.goals + 1,
        LeaderboardMetric.assists => _db.counters[StatsPeriod.month]!.assists + 2,
        LeaderboardMetric.potm => _db.counters[StatsPeriod.month]!.potm,
        LeaderboardMetric.streak => _db.streakWeeks,
      };
      for (var i = 0; i < 7; i++) {
        entries.add(_entry(i + 1, pool[i], base[i]));
      }
      entries.add(
        LeaderboardEntry(position: 8, person: _db.me.person, value: myValue, isMe: true),
      );
      for (var i = 7; i < 10; i++) {
        entries.add(_entry(i + 2, pool[i], base[i + 1]));
      }
    } else {
      for (var i = 0; i < 10; i++) {
        entries.add(_entry(i + 1, pool[i], base[i]));
      }
    }

    return Leaderboard(
      city: city,
      metric: metric,
      monthLabel: _monthName(_db.now.month),
      entries: entries,
      prize: 'Top of the ${metric.label.toLowerCase()} table wins a month of '
          'free games.',
    );
  }

  @override
  Future<Referrals> referrals() async {
    await _db.wait();
    return Referrals(
      code: '${_db.me.firstName.toUpperCase()}24',
      rewardPence: AppConfig.referralRewardPence,
      entries: FakeSeed.referrals,
    );
  }

  LeaderboardEntry _entry(int position, Person person, int value) =>
      LeaderboardEntry(position: position, person: person, value: value, isMe: false);

  static String _monthName(int month) => const [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ][month - 1];
}

class FakeMembershipRepository implements MembershipRepository {
  FakeMembershipRepository(this._db);
  final FakeDatabase _db;

  @override
  Future<MembershipOffer> offer() async {
    await _db.wait();
    return MembershipOffer(
      name: AppConfig.membershipName,
      monthlyPence: AppConfig.membershipMonthlyPence,
      benefits: FakeSeed.membershipBenefits,
      isActive: _db.me.isMember,
    );
  }

  @override
  Future<void> subscribe() async {
    await _db.wait();
    _db.me = _db.me.copyWith(isMember: true);
    _db.changed();
  }
}

class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository(this._db);
  final FakeDatabase _db;

  static const _venueCostPence = {
    GameFormat.fiveASide: 5500,
    GameFormat.sevenASide: 7000,
  };

  @override
  Future<AdminDashboard> dashboard() async {
    await _db.wait();
    final weekAhead = _db.now.add(const Duration(days: 7));

    AdminGameRow row(Game g, {required bool outstanding}) => AdminGameRow(
          game: g,
          revenuePence: g.booked * g.pricePence,
          // Demo venue costs: fixed for UK pitches; elsewhere, 70% of a
          // full game's takings in the local currency.
          venueCostPence: g.city.usesWallet
              ? _venueCostPence[g.format]!
              : (g.capacity * g.pricePence * 0.7).round(),
          resultOutstanding: outstanding,
        );

    final finished = _db.finishedGames.values
        .where((g) => !_db.submittedSheets.containsKey(g.id))
        .map((g) => row(g, outstanding: true));
    final upcoming = _db.games.values
        .where((g) => g.startsAt.isBefore(weekAhead))
        .where((g) => !_db.submittedSheets.containsKey(g.id))
        .map((g) => row(g, outstanding: false));

    return AdminDashboard(
      date: _db.now,
      games: [...finished, ...upcoming]
        ..sort((a, b) => a.game.startsAt.compareTo(b.game.startsAt)),
    );
  }
}

class FakeSafetyRepository implements SafetyRepository {
  FakeSafetyRepository(this._db);
  final FakeDatabase _db;

  @override
  Future<void> report({
    required Person person,
    required ReportReason reason,
    String details = '',
    String? gameId,
  }) async {
    await _db.wait();
    _db.reports.add(
      PlayerReport(
        person: person,
        reason: reason,
        details: details,
        createdAt: _db.now,
        gameId: gameId,
      ),
    );
    _db.changed();
  }

  @override
  Future<void> block(Person person) async {
    await _db.wait();
    if (!_db.blocked.contains(person)) _db.blocked.add(person);
    _db.changed();
  }

  @override
  Future<void> unblock(Person person) async {
    await _db.wait();
    _db.blocked.remove(person);
    _db.changed();
  }

  @override
  Future<List<Person>> blocked() async {
    await _db.wait();
    return List.unmodifiable(_db.blocked);
  }
}

/// Illustrative numbers for the community impact dashboard.
class FakeImpactRepository implements ImpactRepository {
  FakeImpactRepository(this._db);
  final FakeDatabase _db;

  @override
  Future<ImpactDashboard> dashboard(ImpactPeriod period) async {
    await _db.wait();

    // Counts scale with the period; rates stay roughly steady.
    final scale = switch (period) {
      ImpactPeriod.month => 1.0,
      ImpactPeriod.season => 2.6,
      ImpactPeriod.sinceLaunch => 4.1,
    };
    int n(int base) => (base * scale).round();

    final now = _db.now;
    final months = [
      for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i).month,
    ];
    const active = [410, 560, 720, 890, 1060, 1284];

    return ImpactDashboard(
      period: period,
      activePlayers: period == ImpactPeriod.month ? 1284 : n(1284) ~/ 2,
      gamesPlayed: n(212),
      playerHours: n(2310),
      newPlayers: n(318),
      returnersPercent: 41,
      retentionPercent: period == ImpactPeriod.month ? 68 : 64,
      womenPercent: period == ImpactPeriod.month ? 23 : 19,
      womensGames: n(34),
      walkingGames: n(18),
      averageFillPercent: 87,
      monthlyActive: [
        for (var i = 0; i < months.length; i++) (months[i], active[i]),
      ],
      towns: [
        TownImpact(
          city: City.london,
          players: n(512),
          games: n(86),
          growthPercent: 26,
        ),
        TownImpact(
          city: City.cardiff,
          players: n(386),
          games: n(62),
          growthPercent: 18,
        ),
        TownImpact(
          city: City.bristol,
          players: n(168),
          games: n(28),
          growthPercent: 12,
        ),
        TownImpact(
          city: City.nairobi,
          players: n(152),
          games: n(24),
          growthPercent: 44,
        ),
        TownImpact(
          city: City.tbilisi,
          players: n(66),
          games: n(12),
          growthPercent: 38,
        ),
      ],
      sessions: const [
        SessionShare(type: SessionType.open, percent: 52),
        SessionShare(type: SessionType.womens, percent: 18),
        SessionShare(type: SessionType.beginner, percent: 18),
        SessionShare(type: SessionType.walking, percent: 12),
      ],
    );
  }
}

/// The venue owner's side of the demo. Ray stands in for the owner of his
/// two regular venues; the figures are made up but consistent (pitch hire
/// per game in the local currency, fill and players from the games).
class FakeHostRepository implements HostRepository {
  FakeHostRepository(this._db);
  final FakeDatabase _db;

  /// Pitch hire Joga pays the venue per game (local minor units).
  static int pitchHire(City city) => switch (city) {
        City.london => 6500,
        City.bristol => 5000,
        City.cardiff => 4500,
        City.nairobi => 300000,
        City.tbilisi => 8000,
      };

  List<Venue> _venues() {
    final home = FakeSeed.home(_db.me.city);
    return [home.main, home.second];
  }

  @override
  Future<List<Venue>> venues() async {
    await _db.wait();
    return _venues();
  }

  @override
  Future<HostDashboard> dashboard({String? venueId}) async {
    await _db.wait();
    final venues = _venues();
    final venue = venues.firstWhere(
      (v) => v.id == venueId,
      orElse: () => venues.first,
    );
    // The main venue is the busier of the two.
    final main = venue.id == venues.first.id;
    final now = _db.now;
    final today = venue.city.wallClock(now);
    final home = FakeSeed.home(venue.city);
    final regulars = FakeSeed.regularsIn(venue.city);
    final hire = pitchHire(venue.city);

    final createdHere = _db.createdGameIds
        .map((id) => _db.games[id])
        .whereType<Game>()
        .where((g) => g.venue.id == venue.id)
        .length;
    final gamesHosted = (main ? 46 : 34) + createdHere;

    final upcoming = _db.games.values
        .where((g) => g.venue.id == venue.id && g.startsAt.isAfter(now))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

    // Payouts every Friday: the next one is scheduled, earlier ones paid.
    final sinceFriday = (today.weekday - DateTime.friday) % 7;
    final lastFriday = DateTime(today.year, today.month, today.day - sinceFriday);
    final weekly = main ? [11, 12, 11, 12] : [9, 8, 9, 8];
    final payouts = [
      for (var i = 0; i < weekly.length; i++)
        HostPayout(
          date: DateTime(lastFriday.year, lastFriday.month,
              lastFriday.day + 7 - 7 * i),
          games: weekly[i],
          amountMinor: weekly[i] * hire,
          paid: i > 0,
        ),
    ];

    return HostDashboard(
      venue: venue,
      venues: venues,
      month: DateTime(today.year, today.month),
      gamesHosted: gamesHosted,
      fillPercent: main ? 87 : 81,
      playersThrough: (gamesHosted * (main ? 9.0 : 8.6)).round(),
      repeatPercent: main ? 64 : 58,
      noShowPercent: main ? 3 : 4,
      offPeakFilled: main ? 18 : 12,
      paidToYouMinor: gamesHosted * hire,
      fillByDay: main
          ? const [68, 84, 92, 90, 79, 88, 74]
          : const [61, 77, 85, 83, 72, 80, 66],
      upcoming: upcoming.take(6).toList(),
      organisers: [
        HostOrganiser(
          person: home.organiser,
          gamesThisMonth: main ? 22 : 16,
          rating: 4.9,
          noShowPercent: 2,
        ),
        HostOrganiser(
          person: regulars[3],
          gamesThisMonth: main ? 14 : 11,
          rating: 4.8,
          noShowPercent: 3,
        ),
        HostOrganiser(
          person: regulars[6],
          gamesThisMonth: main ? 10 : 7,
          rating: 4.7,
          noShowPercent: 4,
        ),
      ],
      payouts: payouts,
    );
  }

  @override
  Future<Game> createGame(NewGame game) async {
    await _db.wait();
    if (!game.startsAt.isAfter(_db.now)) {
      throw StateError('Pick a kick-off time that is still to come.');
    }
    final created = Game(
      id: _db.newId('g-new'),
      format: game.format,
      venue: game.venue,
      pitch: game.pitch,
      startsAt: game.startsAt,
      duration: const Duration(minutes: 60),
      tags: game.tags.isEmpty ? const [GameTag.mixed] : game.tags,
      pricePence: game.pricePence,
      players: const [],
      organiser: _db.me.person,
      organiserGamesRun: 12,
    );
    _db.games[created.id] = created;
    _db.createdGameIds.add(created.id);
    _db.changed();
    // Demo: players start joining a few seconds later.
    _db.startLiveFill(
      created.id,
      FakeSeed.regularsIn(game.venue.city).reversed.toList(),
    );
    return created;
  }
}
