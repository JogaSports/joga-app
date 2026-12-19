import 'enums.dart';
import 'game.dart';
import 'person.dart';
import 'venue.dart';

/// A game an organiser or venue puts on Joga.
class NewGame {
  const NewGame({
    required this.venue,
    required this.pitch,
    required this.startsAt,
    required this.format,
    required this.pricePence,
    required this.tags,
  });

  final Venue venue;
  final String pitch;
  final DateTime startsAt;
  final GameFormat format;

  /// Per player, in the venue city's currency (minor units).
  final int pricePence;
  final List<GameTag> tags;
}

/// A weekly payment to the venue for pitch hire.
class HostPayout {
  const HostPayout({
    required this.date,
    required this.games,
    required this.amountMinor,
    required this.paid,
  });

  final DateTime date;
  final int games;
  final int amountMinor;

  /// False for the next scheduled payout.
  final bool paid;
}

/// An organiser who runs games at the venue.
class HostOrganiser {
  const HostOrganiser({
    required this.person,
    required this.gamesThisMonth,
    required this.rating,
    required this.noShowPercent,
  });

  final Person person;
  final int gamesThisMonth;

  /// Average player rating out of 5.
  final double rating;
  final int noShowPercent;
}

/// A venue owner's view of their pitches on Joga, for the current month.
class HostDashboard {
  const HostDashboard({
    required this.venue,
    required this.venues,
    required this.month,
    required this.gamesHosted,
    required this.fillPercent,
    required this.playersThrough,
    required this.repeatPercent,
    required this.noShowPercent,
    required this.offPeakFilled,
    required this.paidToYouMinor,
    required this.fillByDay,
    required this.upcoming,
    required this.organisers,
    required this.payouts,
  });

  final Venue venue;

  /// Every venue this host has on Joga, to switch between.
  final List<Venue> venues;

  /// First day of the month the figures cover.
  final DateTime month;
  final int gamesHosted;

  /// Average spaces booked across those games.
  final int fillPercent;

  /// Player visits (bookings) this month.
  final int playersThrough;

  /// Players who came back for another game this month.
  final int repeatPercent;
  final int noShowPercent;

  /// Pitch slots that were empty last year, now filled by Joga games.
  final int offPeakFilled;

  /// Pitch hire Joga pays the venue this month.
  final int paidToYouMinor;

  /// Average fill by weekday, Monday first (percent).
  final List<int> fillByDay;
  final List<Game> upcoming;
  final List<HostOrganiser> organisers;

  /// Most recent first; the first may be the next scheduled payout.
  final List<HostPayout> payouts;

  Currency get currency => venue.city.currency;
}
