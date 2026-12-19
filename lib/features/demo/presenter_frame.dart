import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import 'pitch_stories.dart';

/// Wraps the whole app.
///
/// On a laptop or projector it shows the app inside an iPhone-sized frame,
/// with a presenter panel beside it: the two pitch walkthroughs, the demo
/// city and a reset, so a live demo never gets stuck. On a phone or a
/// smaller screen, a floating Pitch button gives the same controls.
///
/// Demo only. In the real app, return [child] (keep the reduce-motion
/// part).
class PresenterFrame extends StatefulWidget {
  const PresenterFrame({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  static const _screen = Size(390, 844);
  static const _bezel = 12.0;
  static const _minWidth = 760.0;
  static const _panelWidth = 1120.0;

  @override
  State<PresenterFrame> createState() => _PresenterFrameState();
}

class _PresenterFrameState extends State<PresenterFrame> {
  final _pitch = PitchController();

  /// Where the presenter dragged the Pitch button on a phone (top-left
  /// corner), or null for the default spot.
  Offset? _pillAt;

  @override
  void dispose() {
    _pitch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.services.settings;
    final router = widget.router;
    final child = widget.child;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final media = MediaQuery.of(context);
        final reduceMotion = settings.reduceMotion || media.disableAnimations;
        final app = MediaQuery(
          data: media.copyWith(disableAnimations: reduceMotion),
          child: child,
        );

        // The presenter tools are for the fake-data demo only. Real-backend
        // builds keep the phone frame without them.
        final demo = context.services.resetDemo != null;
        final pill = demo && settings.pitchButton;

        final wide = media.size.width >= PresenterFrame._minWidth &&
            media.size.height >= 560;
        if (!wide || !settings.phoneFrame) {
          if (!pill) return app;
          // Phone: the Pitch button floats bottom left, above the tab bar.
          // Drag it anywhere if it covers something.
          final size = media.size;
          final at = _pillAt ??
              Offset(Space.md, size.height - media.padding.bottom - 74 - 40);
          return Stack(
            children: [
              Positioned.fill(child: app),
              Positioned(
                left: at.dx,
                top: at.dy,
                child: GestureDetector(
                  onPanUpdate: (drag) => setState(() {
                    final moved = at + drag.delta;
                    _pillAt = Offset(
                      moved.dx.clamp(0.0, size.width - 60),
                      moved.dy.clamp(media.padding.top, size.height - 48),
                    );
                  }),
                  child: _PitchPill(pitch: _pitch, router: router),
                ),
              ),
            ],
          );
        }

        final showPanel =
            demo && media.size.width >= PresenterFrame._panelWidth;
        return ColoredBox(
          color: const Color(0xFF050605),
          child: Stack(
            children: [
              const Positioned.fill(child: _Backdrop()),
              Row(
                children: [
                  if (showPanel)
                    SizedBox(
                      width: 340,
                      child: _PresenterPanel(pitch: _pitch, router: router),
                    ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.xl),
                        child: FittedBox(
                          child: _Device(
                            child: MediaQuery(
                              data: media.copyWith(
                                size: PresenterFrame._screen,
                                padding: const EdgeInsets.only(
                                  top: 47,
                                  bottom: 30,
                                ),
                                viewPadding: const EdgeInsets.only(
                                  top: 47,
                                  bottom: 30,
                                ),
                                viewInsets: EdgeInsets.zero,
                                disableAnimations: reduceMotion,
                              ),
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (showPanel) const SizedBox(width: 340),
                ],
              ),
              // Medium screens: the Pitch button, top left of the window.
              if (pill && !showPanel)
                Positioned(
                  top: Space.lg,
                  left: Space.lg,
                  child: _PitchPill(pitch: _pitch, router: router),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Jumps straight to [path] from the presenter panel.
///
/// The sign-in guard would otherwise bounce the jump: app screens redirect
/// to Welcome when signed out, and Welcome redirects to Home when signed
/// in. So this signs in as Ray for app screens, and
/// signs out for Welcome, before navigating.
Future<void> presenterJump(
  BuildContext context,
  GoRouter router,
  String path,
) async {
  final auth = context.services.auth;
  final wantsSignedOut = Routes.signedOutOnly.contains(path);
  final open = Routes.open.contains(path);
  if (wantsSignedOut && auth.status != AuthStatus.signedOut) {
    await auth.signOut();
  } else if (!wantsSignedOut && !open && !auth.isSignedIn) {
    await auth.signInWithApple();
  }
  router.go(path);
}

/// iPhone-style frame with a status bar and dynamic island.
class _Device extends StatelessWidget {
  const _Device({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const screen = PresenterFrame._screen;
    const bezel = PresenterFrame._bezel;
    return Container(
      width: screen.width + bezel * 2,
      height: screen.height + bezel * 2,
      padding: const EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D1E),
        borderRadius: BorderRadius.circular(56),
        border: Border.all(color: const Color(0xFF34393A), width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.lime.withValues(alpha: 0.08),
            blurRadius: 80,
            spreadRadius: 4,
          ),
          const BoxShadow(
            color: Colors.black,
            blurRadius: 40,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(44),
        child: Stack(
          children: [
            Positioned.fill(child: child),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: _StatusBar()),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: 'Barlow',
      fontWeight: FontWeight.w700,
      fontSize: 15,
      color: AppColors.textPrimary,
    );
    return ExcludeSemantics(
      child: SizedBox(
        height: 47,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 120,
              height: 34,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 30),
              child: Row(
                children: [
                  Text('9:41', style: style),
                  Spacer(),
                  Icon(
                    Icons.signal_cellular_alt_rounded,
                    size: 17,
                    color: AppColors.textPrimary,
                  ),
                  SizedBox(width: 5),
                  Icon(
                    Icons.wifi_rounded,
                    size: 17,
                    color: AppColors.textPrimary,
                  ),
                  SizedBox(width: 5),
                  Icon(
                    Icons.battery_full_rounded,
                    size: 19,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle floodlight glow behind the phone.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.2, -0.6),
          radius: 1.1,
          colors: [
            AppColors.lime.withValues(alpha: 0.07),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

/// Left of the phone on a laptop: the pitch controls, plus the phone frame
/// switch.
class _PresenterPanel extends StatelessWidget {
  const _PresenterPanel({required this.pitch, required this.router});

  final PitchController pitch;
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final services = context.services;
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xxl, Space.xxl, 0, Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const JogaLogo(size: 30),
            const SizedBox(height: Space.lg),
            Headline(s.presenterTitle, style: AppText.h2),
            const SizedBox(height: Space.xs),
            Text(s.presenterHint, style: AppText.small),
            const SizedBox(height: Space.lg),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(right: Space.sm),
                children: [_PitchControls(pitch: pitch, router: router)],
              ),
            ),
            const SizedBox(height: Space.sm),
            _PanelLink(
              icon: Icons.fullscreen_rounded,
              label: s.phoneFrame,
              trailing: Switch(
                value: services.settings.phoneFrame,
                onChanged: (v) => services.settings.phoneFrame = v,
              ),
              onTap: () => services.settings.phoneFrame = false,
            ),
            const SizedBox(height: Space.sm),
            Text(s.demoData, style: AppText.tiny),
          ],
        ),
      ),
    );
  }
}

/// The two walkthroughs (story toggle, numbered steps, Next step), the
/// demo city, All screens and Reset. Used in the laptop panel and in the
/// phone's Pitch sheet. [onJump] runs after any jump (the sheet closes).
class _PitchControls extends StatelessWidget {
  const _PitchControls({
    required this.pitch,
    required this.router,
    this.onJump,
  });

  final PitchController pitch;
  final GoRouter router;
  final VoidCallback? onJump;

  void _go(BuildContext context, PitchStep? step) {
    if (step == null) return;
    onJump?.call();
    presenterJump(context, router, step.path);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final services = context.services;
    return ListenableBuilder(
      listenable: pitch,
      builder: (context, _) {
        final steps = pitch.steps;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final story in PitchStory.values)
                  JogaChip.filter(
                    label: story.label,
                    selected: story == pitch.story,
                    onTap: () => pitch.pick(story),
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            for (var i = 0; i < steps.length; i++)
              _StepTile(
                number: i + 1,
                step: steps[i],
                current: i == pitch.step,
                onTap: () => _go(context, pitch.goTo(i)),
              ),
            const SizedBox(height: Space.sm),
            FilledButton.icon(
              onPressed: pitch.atEnd ? null : () => _go(context, pitch.next()),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(s.nextStep),
            ),
            if (services.setDemoCity != null) ...[
              const SizedBox(height: Space.xl),
              Text(s.demoCityLabel.toUpperCase(), style: AppText.label),
              const SizedBox(height: Space.xs),
              _CityPicker(router: router, onJump: onJump),
            ],
            const SizedBox(height: Space.xl),
            Text(s.jumpTo.toUpperCase(), style: AppText.label),
            _PanelLink(
              icon: Icons.grid_view_rounded,
              label: s.allScreens,
              onTap: () {
                onJump?.call();
                presenterJump(context, router, Routes.demo);
              },
            ),
            if (services.resetDemo != null)
              _PanelLink(
                icon: Icons.restart_alt_rounded,
                label: s.resetDemo,
                onTap: () {
                  onJump?.call();
                  services.resetDemo!();
                  pitch.finish();
                  router.go(Routes.welcome);
                },
              ),
          ],
        );
      },
    );
  }
}

/// Phones and smaller screens: a lime pill. Before a story starts it says
/// "Pitch" and opens the controls. During a story it shows the step and a
/// Next button for one-thumb presenting. Drag it to move it; long-press
/// hides it (Profile › Demo tools brings it back).
class _PitchPill extends StatelessWidget {
  const _PitchPill({required this.pitch, required this.router});

  final PitchController pitch;
  final GoRouter router;

  void _open(BuildContext context) {
    // This sits above the app's Navigator, so the sheet opens from the
    // Navigator's own context.
    final navigatorContext = router.routerDelegate.navigatorKey.currentContext;
    if (navigatorContext == null) return;
    pitch.sheetOpen = true;
    showModalBottomSheet<void>(
      context: navigatorContext,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            0,
            Space.gutter,
            Space.xxl,
          ),
          children: [
            Headline(context.s.presenterTitle, style: AppText.h2),
            const SizedBox(height: Space.md),
            _PitchControls(
              pitch: pitch,
              router: router,
              onJump: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    ).whenComplete(() => pitch.sheetOpen = false);
  }

  void _hide(BuildContext context) {
    context.services.settings.pitchButton = false;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text(
          'Pitch button hidden. Turn it back on in Profile › Demo tools.',
        ),
      ),
    );
  }

  void _next(BuildContext context) {
    if (pitch.atEnd) {
      pitch.finish();
      return;
    }
    final step = pitch.next();
    if (step != null) presenterJump(context, router, step.path);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: pitch,
      builder: (context, _) {
        const text = TextStyle(
          color: AppColors.onLime,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        );
        Widget segment({
          required Widget child,
          required VoidCallback onTap,
          required String label,
        }) =>
            Semantics(
              button: true,
              label: label,
              child: InkWell(
                onTap: onTap,
                onLongPress: () => _hide(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.sm,
                  ),
                  child: child,
                ),
              ),
            );

        if (pitch.sheetOpen) return const SizedBox.shrink();
        return Material(
          color: AppColors.lime,
          shape: const StadiumBorder(),
          elevation: 6,
          clipBehavior: Clip.antiAlias,
          child: pitch.started
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    segment(
                      label: 'Open pitch controls',
                      onTap: () => _open(context),
                      child: Text(
                        '${pitch.step! + 1}/${pitch.steps.length}',
                        style: text,
                      ),
                    ),
                    Container(width: 1, height: 22, color: AppColors.onLime),
                    segment(
                      label: pitch.atEnd ? 'Finish' : 'Next step',
                      onTap: () => _next(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(pitch.atEnd ? 'Done' : 'Next', style: text),
                          const SizedBox(width: 2),
                          Icon(
                            pitch.atEnd
                                ? Icons.check_rounded
                                : Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.onLime,
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : segment(
                  label: 'Open pitch controls',
                  onTap: () => _open(context),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.play_arrow_rounded,
                        size: 18,
                        color: AppColors.onLime,
                      ),
                      SizedBox(width: 4),
                      Text('Pitch', style: text),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// A numbered walkthrough step. The current one shows its talking point.
class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.step,
    required this.current,
    required this.onTap,
  });

  final int number;
  final PitchStep step;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: current ? AppColors.lime : Colors.transparent,
                border: Border.all(
                  color: current ? AppColors.lime : AppColors.textMuted,
                ),
              ),
              child: Text(
                '$number',
                style: AppText.tiny.copyWith(
                  color: current ? AppColors.onLime : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 3),
                  Text(
                    step.title,
                    style: AppText.bodyStrong.copyWith(
                      color: current
                          ? AppColors.lime
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (current) ...[
                    const SizedBox(height: 2),
                    Text(step.say, style: AppText.small),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Moves the demo player to another city. His games, history and wallet
/// are rebuilt there, and the app opens on Home to show it.
class _CityPicker extends StatelessWidget {
  const _CityPicker({required this.router, this.onJump});

  final GoRouter router;
  final VoidCallback? onJump;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final services = context.services;
    return ListenableBuilder(
      listenable: services.changes,
      builder: (context, _) {
        final current = services.demoCity?.call() ?? City.london;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final city in City.values)
                  JogaChip.filter(
                    label: s.city(city),
                    selected: city == current,
                    onTap: () {
                      if (city == current) return;
                      onJump?.call();
                      services.setDemoCity!(city);
                      presenterJump(context, router, Routes.home);
                    },
                  ),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text(s.demoCityHint(s.city(current)), style: AppText.tiny),
          ],
        );
      },
    );
  }
}

class _PanelLink extends StatelessWidget {
  const _PanelLink({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.lime),
            const SizedBox(width: Space.md),
            Expanded(child: Text(label, style: AppText.bodyStrong)),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
