import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'reduced_motion.dart';

/// A habit's icon in its accent colour, keyed by `Habit.iconKey`. Custom
/// artwork can replace the mapping later without changing the domain.
class HabitIcon extends StatelessWidget {
  const HabitIcon({
    super.key,
    required this.iconKey,
    this.active = false,
    this.accent,
    this.fill,
  });

  final String iconKey;

  /// Fills the badge (e.g. when completed) and adds a small check.
  final bool active;

  /// How full the badge is towards today's target, `0..1`, for a count or
  /// minutes habit (Phase 13C motion addendum): Water's glass fills as
  /// glasses are logged. It rises from the bottom and eases to a new value
  /// (immediate under reduced motion); a first build shows the value as it
  /// is, so nothing replays. Null draws no fill.
  final double? fill;

  /// Defaults to the habit's accent from [WinterHabitAccents].
  final Color? accent;

  /// The badge's width and height.
  static const double extent = 46;

  static const Map<String, IconData> _icons = {
    'workout': Icons.fitness_center_rounded,
    'water': Icons.water_drop_rounded,
    'learning': Icons.menu_book_rounded,
    'english': Icons.translate_rounded,
    'no_junk_food': Icons.no_food_rounded,
    'sleep': Icons.bedtime_rounded,
    'meditation': Icons.self_improvement_rounded,
    'journal': Icons.edit_note_rounded,
    'walk': Icons.directions_walk_rounded,
    'music': Icons.music_note_rounded,
    'code': Icons.code_rounded,
    'nature': Icons.park_rounded,
    'heart': Icons.favorite_rounded,
    'star': Icons.star_rounded,
    'hair_care': Icons.content_cut_rounded,
    'skin_care': Icons.face_retouching_natural_rounded,
    'fruit': Icons.eco_rounded,
    'nuts_seeds': Icons.grain_rounded,
    'mobility': Icons.accessibility_new_rounded,
    'reading': Icons.auto_stories_rounded,
  };

  /// Whether [iconKey] has its own glyph (anything else gets a fallback).
  static bool hasIcon(String iconKey) => _icons.containsKey(iconKey);

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final tint = accent ?? WinterHabitAccents.of(iconKey);
    return SizedBox.square(
      dimension: extent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: context.motion.standard,
            width: extent,
            height: extent,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: active ? 0.28 : 0.14),
              borderRadius: BorderRadius.circular(WinterRadii.button),
              border: Border.all(
                color: tint.withValues(alpha: active ? 0.8 : 0.3),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (fill case final fill?)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(WinterRadii.button),
                      child: SettlingTweenBuilder<double>(
                        tween: Tween(end: fill.isNaN ? 0 : fill.clamp(0, 1)),
                        duration: context.motion.progress,
                        curve: WinterCurves.enter,
                        builder: (context, level, _) => Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: level,
                            widthFactor: 1,
                            child: ColoredBox(
                              color: tint.withValues(alpha: 0.16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Icon(
                  _icons[iconKey] ?? Icons.check_circle_outline_rounded,
                  color: tint,
                ),
              ],
            ),
          ),
          if (active)
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: colors.success,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
