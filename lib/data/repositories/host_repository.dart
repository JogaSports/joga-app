import '../models/models.dart';

/// For venue owners and organisers: their dashboard, and putting new games
/// on Joga.
abstract interface class HostRepository {
  /// This month's figures for one of the host's venues (the first if
  /// [venueId] is null).
  Future<HostDashboard> dashboard({String? venueId});

  /// Venues the host can put games on.
  Future<List<Venue>> venues();

  /// Puts a new game on Joga. It shows in Find straight away.
  Future<Game> createGame(NewGame game);
}
