import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/app_scope.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';

/// For venue owners: how their pitches are doing on Joga this month (fill,
/// players, payouts, repeat players, no-shows), what's coming up, and the
/// organisers running games there. Organisers see their own games here too.
class HostDashboardScreen extends StatefulWidget {
  const HostDashboardScreen({super.key});

  @override
  State<HostDashboardScreen> createState() => _HostDashboardScreenState();
}

class _HostDashboardScreenState extends State<HostDashboardScreen> {
  String? _venueId;

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final host = context.services.host;
    return AsyncView<HostDashboard>(
      key: ValueKey(_venueId),
      load: () => host.dashboard(venueId: _venueId),
      builder: (context, data) {
        final currency = data.currency;
        return LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 900;
            final people = [
              StatTile(value: '${data.fillPercent}%', label: 'Pitch fill'),
              StatTile(value: '${data.gamesHosted}', label: 'Games'),
              StatTile(
                value: Format.count(data.playersThrough),
                label: 'Players',
              ),
            ];
            final money = [
              StatTile(
                value: Format.moneyShort(data.paidToYouMinor, currency),
                label: 'Paid to you',
                valueColor: AppColors.lime,
              ),
              StatTile(
                value: '${data.repeatPercent}%',
                label: 'Come back',
              ),
              StatTile(
                value: '${data.noShowPercent}%',
                label: 'No-shows',
              ),
            ];
            return JogaScaffold(
              showBack: true,
              padding: EdgeInsets.fromLTRB(
                wide ? Space.xxl : Space.gutter,
                Space.sm,
                wide ? Space.xxl : Space.gutter,
                Space.xl,
              ),
              bottom: JogaButton(
                label: 'Create a game',
                icon: Icons.add_rounded,
                onPressed: () => context.push(Routes.newGame),
              ),
              children: [
                Row(
                  children: [
                    const Expanded(child: Headline('Your pitches')),
                    JogaChip(
                      label: _months[data.month.month - 1],
                      tone: ChipTone.muted,
                    ),
                  ],
                ),
                if (data.venues.length > 1)
                  ChipRow(
                    children: [
                      for (final venue in data.venues)
                        JogaChip.filter(
                          label: venue.name,
                          selected: venue.id == data.venue.id,
                          onTap: () => setState(() => _venueId = venue.id),
                        ),
                    ],
                  ),
                Text(
                  '${data.venue.name} · ${data.venue.address}',
                  style: AppText.small,
                ),
                if (wide)
                  StatRow(tiles: [...people, ...money])
                else ...[
                  StatRow(tiles: people),
                  StatRow(tiles: money),
                ],
                JogaCard(
                  tone: CardTone.lime,
                  child: Row(
                    children: [
                      Text(
                        '${data.offPeakFilled}',
                        style: AppText.h1.copyWith(color: AppColors.lime),
                      ),
                      const SizedBox(width: Space.md),
                      const Expanded(
                        child: Text(
                          'Off-peak slots filled this month. Pitch time that '
                          'sat empty last year, now booked out by Joga '
                          'players.',
                          style: AppText.smallStrong,
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionLabel('Fill by day'),
                JogaCard(child: _FillByDay(percents: data.fillByDay)),
                SectionLabel(
                  'Coming up',
                  action: 'Create a game',
                  onAction: () => context.push(Routes.newGame),
                ),
                if (data.upcoming.isEmpty)
                  const EmptyState(
                    icon: Icons.event_available_rounded,
                    title: 'No games yet',
                    message: 'Create one and it goes live in Find straight '
                        'away.',
                  )
                else
                  for (final game in data.upcoming)
                    GameListTile(
                      game: game,
                      onTap: () => context.push(Routes.game(game.id)),
                    ),
                const SectionLabel('Organisers here'),
                JogaCard(
                  child: Column(
                    children: [
                      for (final o in data.organisers)
                        _OrganiserRow(organiser: o),
                    ],
                  ),
                ),
                const SectionLabel('Payouts'),
                JogaCard(
                  child: Column(
                    children: [
                      for (final p in data.payouts)
                        _PayoutRow(payout: p, currency: currency),
                    ],
                  ),
                ),
                const Text(
                  'Joga pays pitch hire every Friday for every game played '
                  'at your venue. Players pay Joga when they book, so you '
                  'never chase money.',
                  style: AppText.tiny,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Seven bars, Monday to Sunday, with the busiest day in lime.
class _FillByDay extends StatelessWidget {
  const _FillByDay({required this.percents});

  final List<int> percents;

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _barHeight = 96.0;

  @override
  Widget build(BuildContext context) {
    final best = percents.reduce((a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < percents.length; i++)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${percents[i]}%', style: AppText.tiny),
                const SizedBox(height: Space.xs),
                Container(
                  height: _barHeight * percents[i] / 100,
                  margin: const EdgeInsets.symmetric(horizontal: Space.xs),
                  decoration: BoxDecoration(
                    color: percents[i] == best
                        ? AppColors.lime
                        : AppColors.limeDeep,
                    borderRadius: BorderRadius.circular(Radii.sm),
                  ),
                ),
                const SizedBox(height: Space.xs),
                Text(_days[i], style: AppText.smallStrong),
              ],
            ),
          ),
      ],
    );
  }
}

class _OrganiserRow extends StatelessWidget {
  const _OrganiserRow({required this.organiser});

  final HostOrganiser organiser;

  @override
  Widget build(BuildContext context) {
    final o = organiser;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        children: [
          PersonAvatar(person: o.person, size: 36),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${o.person.firstName} ${o.person.lastName}',
                  style: AppText.bodyStrong,
                ),
                Text(
                  '${o.gamesThisMonth} games this month · '
                  '${o.noShowPercent}% no-shows',
                  style: AppText.small,
                ),
              ],
            ),
          ),
          const Icon(Icons.star_rounded, size: 18, color: AppColors.fire),
          const SizedBox(width: Space.xxs),
          Text(o.rating.toStringAsFixed(1), style: AppText.bodyStrong),
        ],
      ),
    );
  }
}

class _PayoutRow extends StatelessWidget {
  const _PayoutRow({required this.payout, required this.currency});

  final HostPayout payout;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Format.shortDate(payout.date), style: AppText.bodyStrong),
                Text('${payout.games} games', style: AppText.small),
              ],
            ),
          ),
          Text(
            Format.money(payout.amountMinor, currency),
            style: AppText.bodyStrong,
          ),
          const SizedBox(width: Space.sm),
          JogaChip(
            label: payout.paid ? 'Paid' : 'Scheduled',
            tone: payout.paid ? ChipTone.muted : ChipTone.selected,
          ),
        ],
      ),
    );
  }
}
