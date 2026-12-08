import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/winter_arc/winter_arc_session.dart';
import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/winter_background.dart';
import '../settings/settings_hub_screen.dart';
import 'arc_history_controller.dart';
import 'widgets/arc_history_tile.dart';
import '../../app/theme/winter_text.dart';
import '../../shared/widgets/section_header.dart';

/// Arc History: every started arc, newest first. The History tab while an
/// arc runs; a full-screen page from the summary otherwise.
///
/// The active arc opens Today. A completed arc opens its read-only overview
/// by id, so it always shows that arc and never a newer one.
class ArcHistoryScreen extends ConsumerWidget {
  const ArcHistoryScreen({super.key, this.standalone = false});

  /// A full-screen page with a back button rather than a tab.
  final bool standalone;

  void _open(BuildContext context, WinterArcSession session) {
    if (session.status == WinterArcStatus.active) {
      context.go(AppRoutes.today);
    } else {
      context.push(AppRoutes.arc(session.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(arcHistoryProvider);
    return Scaffold(
      appBar: standalone
          ? AppBar(
              title: const Text('Arc History'),
              backgroundColor: Colors.transparent,
              // Every setting through the hub (Phase 13D, spec § 8).
              actions: const [SettingsButton()],
            )
          : null,
      extendBodyBehindAppBar: standalone,
      body: WinterBackground(
        child: SafeArea(
          child: switch (sessions) {
            AsyncData(:final value) => CustomScrollView(
              slivers: [
                if (!standalone)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      WinterSpacing.lg,
                      WinterSpacing.md,
                      WinterSpacing.lg,
                      WinterSpacing.sm,
                    ),
                    // The heading and Settings: one action instead of four
                    // since Phase 13D (spec § 8). On one line when they
                    // fit; otherwise the action moves under the heading
                    // rather than squeeze it (Phase 13C). E48's intro was
                    // removed (class A).
                    sliver: SliverToBoxAdapter(
                      child: OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        overflowAlignment: OverflowBarAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: WinterSpacing.smd,
                            ),
                            child: SectionHeader(
                              title: 'ARC HISTORY',
                              titleStyle: context.winterText.kicker,
                            ),
                          ),
                          const SettingsButton(),
                        ],
                      ),
                    ),
                  ),
                if (value.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      WinterSpacing.md,
                      WinterSpacing.xs,
                      WinterSpacing.md,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => context.push(AppRoutes.insights),
                          icon: const Icon(Icons.insights_rounded),
                          label: const Text('Insights'),
                        ),
                      ),
                    ),
                  ),
                if (value.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateView(
                      icon: Icons.landscape_outlined,
                      title: 'No arcs yet.',
                      message:
                          'Every Winter Arc you start is kept here, newest '
                          'first.',
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    WinterSpacing.md,
                    WinterSpacing.sm,
                    WinterSpacing.md,
                    WinterSpacing.xl,
                  ),
                  sliver: SliverList.builder(
                    itemCount: value.length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: WinterSpacing.sm),
                      child: ArcHistoryTile(
                        key: ValueKey(value[index].id),
                        session: value[index],
                        onTap: () => _open(context, value[index]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            AsyncError(:final error, :final stackTrace) => FailureView(
              failure: toAppFailure(error, stackTrace),
              onRetry: () => ref.invalidate(arcHistoryProvider),
            ),
            _ => const LoadingView(),
          },
        ),
      ),
    );
  }
}
