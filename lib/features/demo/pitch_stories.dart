import 'package:flutter/foundation.dart';

import '../../core/router/routes.dart';
import '../../data/fake/fake_seed.dart';

/// One stop in a pitch walkthrough: where to go and what to say there.
class PitchStep {
  const PitchStep(this.title, this.say, this.path);

  final String title;

  /// A one-line talking point for the presenter.
  final String say;
  final String path;
}

/// The two pitch walkthroughs in the presenter panel. Demo only.
///
/// Player story: for investors, the loop that brings players back every
/// week. Host story: for venues and organisers, how games are run and
/// what they get out of it.
enum PitchStory {
  player('Player story'),
  host('Host story');

  const PitchStory(this.label);
  final String label;

  List<PitchStep> get steps => switch (this) {
        PitchStory.player => _player,
        PitchStory.host => _host,
      };

  static final _player = <PitchStep>[
    const PitchStep(
      'Welcome',
      'Sign up in seconds with Apple, Google or email.',
      Routes.welcome,
    ),
    const PitchStep(
      'Home',
      'Next game, streak and stats at a glance.',
      Routes.home,
    ),
    const PitchStep(
      'Find a game',
      'Games tonight, tomorrow and this weekend, with inclusive filters.',
      Routes.find,
    ),
    PitchStep(
      'Game details',
      "Who's playing, the organiser's record and venue access. One space "
          'left.',
      Routes.game(FakeSeed.lastSpaceGameId),
    ),
    PitchStep(
      'Book in two taps',
      'Space held for 5 minutes, wallet credit applied automatically.',
      Routes.checkout(FakeSeed.lastSpaceGameId),
    ),
    PitchStep(
      'Game day',
      'Countdown, teams on the pitch, directions and calendar.',
      Routes.gameDay(FakeSeed.tonightGameId),
    ),
    PitchStep(
      'After the game',
      'Score, goals, player of the match, rewards, and a card to share.',
      Routes.postGame(FakeSeed.lastPlayedGameId),
    ),
    const PitchStep(
      'Stats',
      'Every game builds a record players want to keep growing.',
      Routes.stats,
    ),
    const PitchStep(
      'Streak',
      'Play once a week to keep it alive. Rewards at milestones.',
      Routes.streak,
    ),
    const PitchStep(
      'City leaderboard',
      'Monthly tables with prizes, per city.',
      Routes.leaderboard,
    ),
    const PitchStep(
      'Wallet',
      'Credit from refunds, referrals and milestones keeps money in Joga.',
      Routes.wallet,
    ),
    const PitchStep(
      'Joga+',
      'Membership: no booking fees and a streak freeze each month.',
      Routes.membership,
    ),
  ];

  static final _host = <PitchStep>[
    const PitchStep(
      'Your pitches',
      'The venue owner sees fill, players, payouts, repeat players and '
          'no-shows for each venue.',
      Routes.host,
    ),
    const PitchStep(
      'Create a game',
      'Pick a pitch and a slot, set the price. Tap Put it live and watch '
          'players book it.',
      Routes.newGame,
    ),
    PitchStep(
      'Game day',
      'Teams are picked and players get reminders. Fewer no-shows.',
      Routes.gameDay(FakeSeed.tonightGameId),
    ),
    PitchStep(
      'Match control',
      'From the touchline: attendance, goals and player of the match.',
      Routes.matchControl(FakeSeed.tonightGameId),
    ),
    PitchStep(
      'Players get their stats',
      "Results land in every player's app, which brings them back.",
      Routes.postGame(FakeSeed.lastPlayedGameId),
    ),
    const PitchStep(
      'Joga operations',
      "Today's games across venues: fill, revenue, venue cost and margin.",
      Routes.admin,
    ),
    const PitchStep(
      'Community impact',
      "Players reached, women's and walking football, retention. "
          'Exportable for partners and funders.',
      Routes.impact,
    ),
  ];
}

/// Which walkthrough the presenter is on, and which step. Shared by the
/// laptop panel and the phone's Pitch button, so both stay in step.
class PitchController extends ChangeNotifier {
  PitchStory _story = PitchStory.player;
  int? _step;
  bool _sheetOpen = false;

  /// True while the phone's pitch sheet is showing (the pill hides).
  bool get sheetOpen => _sheetOpen;
  set sheetOpen(bool value) {
    _sheetOpen = value;
    notifyListeners();
  }

  PitchStory get story => _story;

  /// The step last opened, or null before the story has started.
  int? get step => _step;

  List<PitchStep> get steps => _story.steps;
  bool get started => _step != null;
  bool get atEnd => _step != null && _step! >= steps.length - 1;

  void pick(PitchStory story) {
    _story = story;
    _step = null;
    notifyListeners();
  }

  /// Marks step [index] as current and returns it (null if out of range).
  PitchStep? goTo(int index) {
    if (index < 0 || index >= steps.length) return null;
    _step = index;
    notifyListeners();
    return steps[index];
  }

  /// Moves on one step and returns it (null at the end).
  PitchStep? next() => goTo((_step ?? -1) + 1);

  /// Back to the start of the story (after a reset, or when it's done).
  void finish() {
    _step = null;
    notifyListeners();
  }
}
