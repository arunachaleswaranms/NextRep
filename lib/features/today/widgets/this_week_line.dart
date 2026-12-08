import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/winter_tokens.dart';
import '../../../core/time/local_date.dart';
import '../../../domain/review/weekly_review.dart';
import '../../../shared/widgets/winter_card.dart';
import '../../review/weekly_review_controller.dart';

/// Today's read-only "This week" line (UI_UX_V1_4_SPEC § 7.1; Phase 13C):
/// "Week 3 · 2 of 4 full days". Tapping it opens this week's Weekly Review
/// on its existing route.
///
/// Every number comes from the Weekly Review's own read model
/// ([weeklyReviewSourceProvider]): the week a review opens on by default
/// ([ArcWeeks.defaultWeek]), its full days `F` (Perfect Days and completed
/// Minimum Days) over its settled days `N`. Today is never among them: it
/// counts once it ends. There is no second week or statistics calculation
/// here, and reading it writes nothing.
///
/// Shown only once that model has loaded for [today]: nothing while it
/// loads, if it fails, while it still describes another date (just after
/// midnight) or when no week can be reviewed. It is not Weekly Focus.
class ThisWeekLine extends ConsumerWidget {
  const ThisWeekLine({super.key, required this.today});

  /// Today's date as Today shows it.
  final LocalDate today;

  /// The line's text for [review]: "Week 3 · 2 of 4 full days" ("1 full
  /// day" for one settled day), or, before the week has a settled day,
  /// that today counts once it ends.
  static String label(WeeklyReview review) {
    final counted = review.countedDays;
    if (counted == 0) {
      return 'Week ${review.number} · Today counts once it ends';
    }
    final days = counted == 1 ? 'day' : 'days';
    return 'Week ${review.number} · ${review.fullDays} of $counted full $days';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(weeklyReviewSourceProvider(null)).value;
    if (source == null || source.history.today != today) {
      return const SizedBox.shrink();
    }
    final week = source.weeks.defaultWeek;
    if (week == null) return const SizedBox.shrink();
    final review = source.review(week);
    final text = label(review);
    final colors = context.winter;
    void open() => context.push(AppRoutes.activeReview(week));
    return Padding(
      padding: const EdgeInsets.only(top: WinterSpacing.sm),
      // One node: the label, and the tap that opens the review. It excludes
      // the card's own semantics, so it carries the action itself (for
      // TalkBack, Switch Access and Voice Access).
      child: Semantics(
        button: true,
        label: text,
        onTap: open,
        onTapHint: "open this week's review",
        excludeSemantics: true,
        child: WinterCard(
          padding: const EdgeInsets.symmetric(
            horizontal: WinterSpacing.md,
            vertical: WinterSpacing.smd,
          ),
          onTap: open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: WinterSizes.minTarget - 2 * WinterSpacing.smd,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_view_week_rounded,
                  size: 20,
                  color: colors.accentSecondary,
                ),
                const SizedBox(width: WinterSpacing.smd),
                Expanded(
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.textPrimary),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
