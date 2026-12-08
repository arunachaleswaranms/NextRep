import '../widgets/contextual_help.dart';

/// The eight contextual-help topics of v1.4 (spec § 9; Phase 13D).
///
/// Constant text only: no Markdown, HTML, links, images or anything loaded
/// at run time, and no network. Each point restates a classified sentence
/// of spec § 5.2 (the E-number in its comment) or the screen's existing
/// behaviour; none describes anything the app doesn't do. A topic never
/// holds a sentence that must stay visible on its screen (class C, § 5.3).
abstract final class HelpTopics {
  /// Habit Setup and its habit form (E10, E13, E14 second sentence).
  static const habitSetup = HelpTopic(
    topic: 'habit setup',
    points: [
      // E10
      'Hold and drag a habit to put your habits in your order.',
      // E13
      'Done / not done habits ask for the same on normal and Minimum Days.',
      // The form's two goals (existing behaviour).
      'Count and minutes habits have a daily goal and a smaller Minimum Day '
          'goal.',
      // E14, second sentence
      'Clock-time habits keep the same target on a Minimum Day.',
    ],
  );

  /// Your habits and the habit edit sheet (E31's default variant, E13,
  /// E32).
  static const editingHabits = HelpTopic(
    topic: 'editing habits',
    points: [
      // E31 (default variant)
      'Goal and on/off changes start tomorrow, so today stays as it began.',
      'Renames apply now. Past days keep the goals they had.',
      // E13
      'Done / not done habits ask for the same on normal and Minimum Days.',
      // E32, resolved here (PHASE_13C.md § 14.1)
      'Clock-time habits keep the same target on a Minimum Day.',
    ],
  );

  /// Journey's legend (the former "Legend" sheet; E39, E38 second
  /// sentence). Its markers are drawn above these points.
  static const journey = HelpTopic(
    topic: 'the Journey',
    points: [
      'Each marker is one day of your Arc. Its shape and icon show how the '
          'day went, so colour is never the only sign.',
      // E39
      'Tap any day up to today for its details. Flags mark milestones of '
          'the climb.',
      // E38, second sentence
      "In a seasonal Arc joined late, the days before you joined don't "
          'count against you.',
      'Path and Calendar show the same days in two layouts.',
    ],
  );

  /// Weekly Review (E41).
  static const weeklyReviews = HelpTopic(
    topic: 'weekly reviews',
    points: [
      'A review counts finished days. Today is added once it ends.',
      'Viewing a review never changes XP or progress.',
    ],
  );

  /// Insights (E42, E43).
  static const insights = HelpTopic(
    topic: 'Insights',
    points: [
      // E42
      'Consistency counts every full day (Perfect Days and completed '
          'Minimum Days) out of every day climbed, across all Arcs.',
      'A running Arc counts up to today.',
      // E43
      'For each habit, only days it was turned on count. A Minimum Day done '
          'at the minimum counts as done.',
    ],
  );

  /// Achievements (E47).
  static const achievements = HelpTopic(
    topic: 'achievements',
    points: [
      'Achievements are collectibles for showing up.',
      'They never change your XP.',
    ],
  );

  /// Hydration Coach's pace logic (spec § 2.23; PHASE_11B.md). E56 and E57
  /// stay on its screen.
  static const hydrationCoach = HelpTopic(
    topic: 'Hydration Coach',
    points: [
      "It paces against your Arc's own Water target for the day, the Minimum "
          'Day target included. It never sets a separate goal.',
      'Across your active hours it expects a little more Water at a few '
          "checkpoints, and nudges only if you're behind at one.",
      'On pace, ahead or done means no nudge. Once you reach the day\'s '
          'target, the rest of the day\'s nudges are cancelled.',
      'Just logged Water? The next 45 minutes are left alone.',
      'The reminder style sets the most nudges a day. Checkpoint times '
          'shift a little from day to day.',
    ],
  );

  /// Focus Guard: the former "How it works" card (E63 lines 1–3, line 4
  /// repeated; spec § 5.4) and the generic battery guidance (J5).
  static const focusGuard = HelpTopic(
    topic: 'Focus Guard',
    points: [
      // E63 line 1, with J1's honesty: no exact timing.
      'Android checks usage in the background when it can. Checks are '
          'usually about 15 minutes apart, but your phone may delay them.',
      // E63 line 2
      'If NextRep is force-stopped, checks resume when you open it again.',
      // E63 line 3
      'At most one reminder a day. Reaching the budget never affects your '
          'habits, XP or streaks.',
      // E63 line 4: also visible in the Usage Access step (class C).
      "Today's usage is read from Android when needed. It is not stored as "
          'usage history or sent anywhere.',
      // J5
      "Some phones limit background work for apps you haven't opened "
          'recently. If reminders come late, allow NextRep to run in the '
          "background in your phone's battery settings.",
      'Focus Guard is a gentle reminder. It never blocks or closes an app.',
    ],
  );

  /// All eight, for tests and the copy inventory.
  static const all = [
    habitSetup,
    editingHabits,
    journey,
    weeklyReviews,
    insights,
    achievements,
    hydrationCoach,
    focusGuard,
  ];
}
