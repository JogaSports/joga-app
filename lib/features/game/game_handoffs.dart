import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/platform/device_actions.dart';
import '../../data/models/models.dart';

/// "Get directions" and "Add to calendar", shared by game details, booking
/// confirmed and game day.
abstract final class GameHandoffs {
  /// Opens Google Maps (or the Maps app) at the venue.
  static Future<void> directions(BuildContext context, Venue venue) async {
    final messenger = ScaffoldMessenger.of(context);
    final s = context.s;
    final opened = await DeviceActions.openMaps(venue.address)
        .catchError((Object _) => false);
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(s.mapsFailed)));
    }
  }

  /// Saves a calendar invite for the game, with a reminder two hours
  /// before kick-off.
  static Future<void> calendar(BuildContext context, Game game) async {
    final messenger = ScaffoldMessenger.of(context);
    final s = context.s;
    final outcome = await DeviceActions.addToCalendar(
      id: game.id,
      title: 'Joga · ${s.format(game.format)} at ${game.venue.name}',
      location: '${game.venue.name}, ${game.venue.address}',
      details: '${game.pitch}. ${game.venue.surface}. Arrive 10 minutes '
          'early to warm up. Open the Joga app for teams and updates.',
      startsAt: game.startsAt,
      duration: game.duration,
    );
    final message = switch (outcome) {
      ShareOutcome.downloaded || ShareOutcome.shared => s.calendarSaved,
      ShareOutcome.unavailable => s.notOnThisDevice,
      _ => null,
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
