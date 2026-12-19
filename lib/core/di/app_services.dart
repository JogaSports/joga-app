import 'package:flutter/foundation.dart';

import '../../data/fake/fake_database.dart';
import '../../data/fake/fake_repositories.dart';
import '../../data/models/models.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/compete_repository.dart';
import '../../data/repositories/games_repository.dart';
import '../../data/repositories/host_repository.dart';
import '../../data/repositories/impact_repository.dart';
import '../../data/repositories/match_repository.dart';
import '../../data/repositories/membership_repository.dart';
import '../../data/repositories/player_repository.dart';
import '../../data/repositories/safety_repository.dart';
import '../../data/repositories/wallet_repository.dart';
import '../settings/app_settings.dart';
import '../widgets/avatar.dart';

/// Every repository the app uses, in one place.
///
/// Screens only ever talk to these interfaces. [AppServices.fake] runs the
/// demo on dummy data; `buildSupabaseServices()` (data/supabase/) builds the
/// real-backend versions. `main.dart` picks one from `Env.useFake`.
class AppServices {
  AppServices({
    required this.auth,
    required this.games,
    required this.bookings,
    required this.player,
    required this.matches,
    required this.wallet,
    required this.compete,
    required this.membership,
    required this.admin,
    required this.safety,
    required this.impact,
    required this.host,
    required this.settings,
    required this.changes,
    this.resetDemo,
    this.demoCity,
    this.setDemoCity,
  });

  /// Demo mode: everything runs in memory with dummy data for Ray.
  factory AppServices.fake({
    Duration latency = const Duration(milliseconds: 120),
  }) {
    final db = FakeDatabase(latency: latency);
    final settings = AppSettings();
    return AppServices(
      auth: FakeAuthRepository(db),
      games: FakeGamesRepository(db),
      bookings: FakeBookingRepository(db),
      player: FakePlayerRepository(db),
      matches: FakeMatchRepository(db),
      wallet: FakeWalletRepository(db),
      compete: FakeCompeteRepository(db),
      membership: FakeMembershipRepository(db),
      admin: FakeAdminRepository(db),
      safety: FakeSafetyRepository(db),
      impact: FakeImpactRepository(db),
      host: FakeHostRepository(db),
      settings: settings,
      changes: db,
      resetDemo: () {
        settings.resetForDemo();
        PersonAvatar.photos.value = const {};
        db.reset();
      },
      demoCity: () => db.homeCity,
      setDemoCity: db.setHomeCity,
    );
  }

  final AuthRepository auth;
  final GamesRepository games;
  final BookingRepository bookings;
  final PlayerRepository player;
  final MatchRepository matches;
  final WalletRepository wallet;
  final CompeteRepository compete;
  final MembershipRepository membership;
  final AdminRepository admin;
  final SafetyRepository safety;
  final ImpactRepository impact;

  /// Venue owners and organisers: their dashboard and creating games.
  final HostRepository host;

  /// Language, notification and accessibility preferences.
  final AppSettings settings;

  /// Fires whenever data changes, so open screens reload. In the real app
  /// this is driven by Supabase realtime or by the repositories after
  /// writes.
  final Listenable changes;

  /// Demo only: puts all data back to the start and signs out. Null in the
  /// real app.
  final VoidCallback? resetDemo;

  /// Demo only: the city the demo player lives in. Read it inside a
  /// listener on [changes]. Null in the real app.
  final City Function()? demoCity;

  /// Demo only: moves the demo player to another city and rebuilds his
  /// games and history there. Null in the real app.
  final void Function(City city)? setDemoCity;
}
