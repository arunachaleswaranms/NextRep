import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/features/share/widgets/share_card_frame.dart';

/// Phase 13B (DS10): ShareCardPill now draws through the shared
/// StatusChip. Share art is rendered to an image, so the pill must stay
/// pixel-for-pixel what it was. This is the Phase 13A implementation,
/// copied verbatim, to compare against.
class _PillBefore13B extends StatelessWidget {
  const _PillBefore13B({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(WinterRadii.pill),
      border: Border.all(color: color.withValues(alpha: 0.7)),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.6,
        color: color,
      ),
    ),
  );
}

final _theme = buildWinterTheme();

Future<Uint8List> _render(WidgetTester tester, Widget pill) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      theme: _theme,
      home: Builder(
        // As ShareCardFrame renders it: fixed text size.
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.noScaling, boldText: false),
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: WinterColors.night.surface,
                child: Padding(padding: const EdgeInsets.all(8), child: pill),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final size = '${image.width}x${image.height}';
    image.dispose();
    return (size, data!.buffer.asUint8List());
  });
  return Uint8List.fromList([...bytes!.$1.codeUnits, 0, ...bytes.$2]);
}

void main() {
  const cases = [
    ('MINIMUM DAY', Color(0xFF7FD1C8)),
    ('FROZEN', Color(0xFF9DB7FF)),
    ('A LONGER STATUS LABEL', Color(0xFFFFC46B)),
  ];

  for (final (label, color) in cases) {
    testWidgets('ShareCardPill "$label" is pixel-identical to Phase 13A', (
      tester,
    ) async {
      final before = await _render(
        tester,
        _PillBefore13B(label: label, color: color),
      );
      final after = await _render(
        tester,
        ShareCardPill(label: label, color: color),
      );
      expect(after.length, before.length, reason: 'image size changed');
      expect(after, before);
    });
  }
}
