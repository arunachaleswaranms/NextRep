import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'winter_focus_ring.dart';

/// The constant text of one help sheet (spec § 9): a topic ("Focus
/// Guard") and two to six short points.
///
/// Points are plain Dart strings shown as they are: no Markdown, HTML,
/// links, images or anything loaded at run time. Help never holds
/// information that must stay visible on its screen (class C, spec § 5.3).
@immutable
class HelpTopic {
  const HelpTopic({required this.topic, required this.points});

  /// What the help is about, e.g. "Focus Guard".
  final String topic;

  /// The sheet's paragraphs or bullets, in order.
  final List<String> points;

  /// "About Focus Guard": the sheet's heading and the button's name.
  String get title => 'About $topic';
}

/// The ⓘ button that opens a [HelpTopic] in a [ContextualHelpSheet]: 48 ×
/// 48 dp, named "About {topic}" with the hint "Opens help", reachable by
/// keyboard (Enter and Space activate it). Placed in an app bar's actions
/// or at the end of a `SectionHeader`, at most one per section.
class ContextualHelpButton extends StatelessWidget {
  const ContextualHelpButton({
    super.key,
    required this.topic,
    this.focusNode,
    this.figure,
  });

  final HelpTopic topic;
  final FocusNode? focusNode;

  /// Drawn above the points: see [ContextualHelpSheet.figure].
  final WidgetBuilder? figure;

  @override
  Widget build(BuildContext context) {
    void open() => ContextualHelpSheet.show(context, topic, figure: figure);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: topic.title,
      onTapHint: 'Opens help',
      onTap: open,
      // One node: the name above, not the tooltip a second time.
      excludeSemantics: true,
      child: IconButton(
        focusNode: focusNode,
        tooltip: topic.title,
        constraints: const BoxConstraints(
          minWidth: WinterSizes.minTarget,
          minHeight: WinterSizes.minTarget,
        ),
        icon: const Icon(Icons.info_outline),
        onPressed: open,
      ),
    );
  }
}

/// A bottom sheet of constant help text (spec § 7.5, § 9): a heading,
/// the points (scrolling when they don't fit, at any text size) and Close.
///
/// It is dismissed by Close, the back button, Esc, a drag down or a tap
/// outside; focus then returns to the help button. It never navigates,
/// makes no network request and takes no client. Under reduced motion it
/// opens and closes without animation.
///
/// Screen readers (spec § 9; Phase 13B, F1): the sheet is one route named
/// "About {topic}", and its heading takes focus when it opens. Flutter's
/// modal sheet already scopes a route, named with the generic "Dialog" on
/// Android; this sheet's own route scope sits inside it, the way an
/// `AlertDialog` sits inside its dialog route. Android announces only the
/// newest route of an update, so "About {topic}" is announced once, never
/// "Dialog" as well.
class ContextualHelpSheet extends StatelessWidget {
  const ContextualHelpSheet({super.key, required this.topic, this.figure});

  final HelpTopic topic;

  /// An optional figure drawn by the app above the points, such as the
  /// Journey's day markers (Phase 13D, "About the Journey"). Built from
  /// constant widgets in code: never an image or anything loaded at run
  /// time, never a control.
  final WidgetBuilder? figure;

  /// Opens [topic] over the current screen. Completes when it closes.
  static Future<void> show(
    BuildContext context,
    HelpTopic topic, {
    WidgetBuilder? figure,
  }) {
    assert(
      topic.points.isNotEmpty && topic.points.length <= 6,
      'A help sheet has one to six points.',
    );
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.winter.surface,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      sheetAnimationStyle: context.motion.reduced
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => ContextualHelpSheet(topic: topic, figure: figure),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: topic.title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The ring's inset (xs) comes out of the gutter, so the heading
            // sits where it always did.
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WinterSpacing.gutterComfortable - WinterSpacing.xs,
              ),
              child: _Heading(topic.title, style: text.titleLarge),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  WinterSpacing.gutterComfortable,
                  WinterSpacing.md,
                  WinterSpacing.gutterComfortable,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (figure case final figure?) ...[
                      figure(context),
                      const SizedBox(height: WinterSpacing.md),
                    ],
                    for (final point in topic.points)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: WinterSpacing.smd,
                        ),
                        // Each point is its own node for screen readers.
                        child: Semantics(
                          container: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ExcludeSemantics(
                                child: Text(
                                  '•',
                                  style: text.bodyLarge?.copyWith(
                                    color: colors.accentSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: WinterSpacing.sm),
                              Expanded(
                                child: Text(
                                  point,
                                  style: text.bodyLarge?.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                WinterSpacing.gutterComfortable,
                WinterSpacing.xs,
                WinterSpacing.gutterComfortable,
                WinterSpacing.md,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sheet's heading: a header for screen readers that takes focus when
/// the sheet opens (spec § 9), so TalkBack and a keyboard both start on it;
/// Tab then reaches Close. With a keyboard the focus ring shows on it.
class _Heading extends StatelessWidget {
  const _Heading(this.title, {required this.style});

  final String title;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    header: true,
    child: WinterFocusRing(
      builder: (context, focusNode, ring) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(WinterRadii.xs),
          border: ring == null ? null : Border.fromBorderSide(ring),
        ),
        child: Focus(
          focusNode: focusNode,
          autofocus: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
            child: Text(title, style: style),
          ),
        ),
      ),
    ),
  );
}
