import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_router.dart';

/// Opens About from a page without a header (onboarding and the
/// first habit setup).
class AboutLink extends StatelessWidget {
  const AboutLink({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => context.push(AppRoutes.about),
    icon: const Icon(Icons.info_outline_rounded),
    label: const Text('About NextRep'),
  );
}
