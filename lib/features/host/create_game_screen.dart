import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';

/// A venue owner or organiser puts a new game on Joga: pitch, slot, format,
/// price and who it's for. It shows in Find as soon as it's created.
class CreateGameScreen extends StatelessWidget {
  const CreateGameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final host = context.services.host;
    return AsyncView<List<Venue>>(
      load: host.venues,
      builder: (context, venues) => _CreateGameForm(venues: venues),
    );
  }
}

class _CreateGameForm extends StatefulWidget {
  const _CreateGameForm({required this.venues});

  final List<Venue> venues;

  @override
  State<_CreateGameForm> createState() => _CreateGameFormState();
}

class _CreateGameFormState extends State<_CreateGameForm> {
  static const _pitches = ['Pitch 1', 'Pitch 2', 'Pitch 3'];

  /// Kick-off times offered, as (hour, minute) on the venue's clock.
  static const _times = [
    (18, 0), (18, 30), (19, 0), (19, 30),
    (20, 0), (20, 30), (21, 0), (21, 30),
  ];

  late Venue _venue = widget.venues.first;
  String _pitch = _pitches.first;
  int _day = 0;
  (int, int) _time = (19, 0);
  GameFormat _format = GameFormat.fiveASide;
  late int _price = _defaultPrice(_venue.city, _format);
  final Set<GameTag> _tags = {GameTag.mixed};
  bool _saving = false;

  /// The organiser shown on the preview card (the signed-in player).
  late final Future<Player> _me = context.services.player.currentPlayer();

  City get _city => _venue.city;

  @override
  void initState() {
    super.initState();
    _pickFirstFreeSlot();
  }

  /// Price steps: 50p, 50 shillings, 1 lari.
  static int _step(City city) => switch (city.currency) {
        Currency.gbp => 50,
        Currency.kes => 5000,
        Currency.gel => 100,
      };

  static int _defaultPrice(City city, GameFormat format) => switch (city) {
        City.london => 900,
        City.bristol => 750,
        City.cardiff => 800,
        City.nairobi => format == GameFormat.sevenASide ? 50000 : 40000,
        City.tbilisi => 1500,
      };

  DateTime _kickOff(int day, (int, int) time) {
    final today = _city.wallClock(DateTime.now());
    return _city.instantAt(
        today.year, today.month, today.day + day, time.$1, time.$2);
  }

  /// Too late to book: under 30 minutes to kick-off.
  bool _tooLate(int day, (int, int) time) => _kickOff(day, time)
      .isBefore(DateTime.now().add(const Duration(minutes: 30)));

  /// If the chosen time has gone today, move to the next free slot.
  void _pickFirstFreeSlot() {
    if (!_tooLate(_day, _time)) return;
    for (final time in _times) {
      if (!_tooLate(_day, time)) {
        _time = time;
        return;
      }
    }
    _day += 1;
    _time = (19, 0);
  }

  String _dayLabel(int day) {
    if (day == 0) return 'Today';
    if (day == 1) return 'Tomorrow';
    final today = _city.wallClock(DateTime.now());
    return Format.shortDate(DateTime(today.year, today.month, today.day + day));
  }

  static String _timeLabel((int, int) t) =>
      '${t.$1.toString().padLeft(2, '0')}:${t.$2.toString().padLeft(2, '0')}';

  NewGame get _newGame => NewGame(
        venue: _venue,
        pitch: _pitch,
        startsAt: _kickOff(_day, _time),
        format: _format,
        pricePence: _price,
        tags: _tags.toList(),
      );

  /// How the game will look in Find.
  Game _preview(Person organiser) => Game(
        id: 'preview',
        format: _format,
        venue: _venue,
        pitch: _pitch,
        startsAt: _kickOff(_day, _time),
        duration: const Duration(minutes: 60),
        tags: _tags.isEmpty ? const [GameTag.mixed] : _tags.toList(),
        pricePence: _price,
        players: const [],
        organiser: organiser,
        organiserGamesRun: 12,
      );

  Future<void> _create() async {
    setState(() => _saving = true);
    final services = context.services;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final game = await services.host.createGame(_newGame);
      router.pushReplacement(Routes.game(game.id));
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Your game is live. Players can book it now.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message =
          error is StateError ? error.message : context.s.somethingWrong;
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final currency = _city.currency;
    final tooLate = _tooLate(_day, _time);

    return JogaScaffold(
      showBack: true,
      bottom: JogaButton(
        label: 'Put it live',
        icon: Icons.bolt_rounded,
        loading: _saving,
        onPressed: tooLate ? null : _create,
      ),
      children: [
        const Headline('Create a game'),
        Text(
          'It goes live straight away: players in ${s.city(_city)} see it '
          'in Find and can book a space.',
          style: AppText.small,
        ),
        if (widget.venues.length > 1) ...[
          const SectionLabel('Venue'),
          ChipRow(
            children: [
              for (final venue in widget.venues)
                JogaChip.filter(
                  label: venue.name,
                  selected: venue.id == _venue.id,
                  onTap: () => setState(() => _venue = venue),
                ),
            ],
          ),
        ],
        const SectionLabel('Pitch'),
        ChipRow(
          children: [
            for (final pitch in _pitches)
              JogaChip.filter(
                label: pitch,
                selected: pitch == _pitch,
                onTap: () => setState(() => _pitch = pitch),
              ),
          ],
        ),
        const SectionLabel('Day'),
        ChipRow(
          children: [
            for (var day = 0; day < 7; day++)
              JogaChip.filter(
                label: _dayLabel(day),
                selected: day == _day,
                onTap: () => setState(() {
                  _day = day;
                  _pickFirstFreeSlot();
                }),
              ),
          ],
        ),
        SectionLabel('Kick-off · ${s.city(_city)} time'),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final time in _times)
              if (!_tooLate(_day, time))
                JogaChip.filter(
                  label: _timeLabel(time),
                  selected: time == _time,
                  onTap: () => setState(() => _time = time),
                ),
          ],
        ),
        const SectionLabel('Format'),
        ChipRow(
          children: [
            for (final format in GameFormat.values)
              if (format.sport == Sport.football)
                JogaChip.filter(
                  label: s.format(format),
                  selected: format == _format,
                  onTap: () => setState(() {
                    _format = format;
                    _price = _defaultPrice(_city, format);
                  }),
                ),
          ],
        ),
        const SectionLabel('Price per player'),
        JogaCard(
          child: Row(
            children: [
              IconButton.outlined(
                onPressed: _price > _step(_city)
                    ? () => setState(() => _price -= _step(_city))
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      Format.money(_price, currency),
                      style: AppText.number,
                    ),
                    Text(
                      'Full game: ${Format.moneyShort(_price * _format.capacity, currency)}',
                      style: AppText.tiny,
                    ),
                  ],
                ),
              ),
              IconButton.outlined(
                onPressed: () => setState(() => _price += _step(_city)),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
        const SectionLabel("Who it's for"),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final tag in GameTag.values)
              JogaChip.filter(
                label: s.tag(tag),
                selected: _tags.contains(tag),
                onTap: () => setState(() {
                  if (!_tags.remove(tag)) _tags.add(tag);
                }),
              ),
          ],
        ),
        const SectionLabel('How it looks in Find'),
        FutureBuilder<Player>(
          future: _me,
          builder: (context, me) => me.hasData
              ? GameCard(game: _preview(me.data!.person))
              : const SizedBox(height: 120),
        ),
        if (tooLate)
          Text(
            'Pick a kick-off at least 30 minutes from now.',
            style: AppText.small.copyWith(color: AppColors.danger),
          ),
      ],
    );
  }
}
