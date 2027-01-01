import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/data/github_release_feed.dart';
import 'package:nextrep/data/platform_app_info.dart';
import 'package:nextrep/domain/update/release_version.dart';
import 'package:nextrep/domain/update/update_checker.dart';
import 'package:nextrep/features/about/about_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../support/updates.dart';

/// Phase 12I: the v1.3.0 release identity (`1.3.0+4`), and how this build
/// behaves against GitHub while v1.2.0 is still the latest published
/// release, after v1.3.0 is published, and against a synthetic later
/// release. GitHub is always [FakeGitHubClient]; no test reaches the
/// network, and no release here is real.
///
/// Phase 13I (v1.4.0) moved the source on to `1.4.0+5`. The checks that
/// pinned *this source* to 1.3.0 (pubspec, `appVersion`, Gradle, the schema
/// and backup formats, the manifest, the version a fresh export records)
/// moved, with the same strictness and the new values, to
/// `phase13i_release_test.dart`. What stays here is the published v1.3.0
/// install (1.3.0, build 4): its version comparisons, its update-check
/// answers and its About screen, which v1.3.0 users still run.

const _release = ReleaseVersion(1, 3, 0);
const _published = ReleaseVersion(1, 2, 0);
const _check = 'Check for updates';
const _upToDate = "You're using the latest published version.";
const _newer = 'This build is newer than the latest published release.';

Widget _about({
  required FakeGitHubClient github,
  required FakeInstalledAppSource installed,
}) => ProviderScope(
  overrides: [
    ambientMotionProvider.overrideWithValue(false),
    installedAppSourceProvider.overrideWithValue(installed),
    externalLinksProvider.overrideWithValue(FakeExternalLinks()),
    releaseFeedProvider.overrideWithValue(
      GitHubReleaseFeed(client: () => github),
    ),
  ],
  retry: (_, _) => null,
  child: MaterialApp(theme: buildWinterTheme(), home: const AboutScreen()),
);

/// The published v1.3.0 APK as Android reports it (versionName 1.3.0,
/// versionCode 4).
FakeInstalledAppSource _v130() =>
    FakeInstalledAppSource(version: '1.3.0', buildNumber: '4');

Future<UpdateCheckResult> _checkAgainst(Map<String, Object?> latest) =>
    UpdateChecker(
      GitHubReleaseFeed(
        client: () =>
            FakeGitHubClient(() async => githubResponse(200, json: latest)),
      ),
    ).check(_release);

void main() {
  group('release identity', () {
    test('v1.2.0 < v1.3.0, by version and by tag; numeric ordering', () {
      expect(_published < _release, isTrue);
      expect(ReleaseVersion.tryParseTag('v1.2.0')! < _release, isTrue);
      expect(ReleaseVersion.tryParseTag('v1.3.0'), _release);
      expect(_release.tag, 'v1.3.0');
      expect(const ReleaseVersion(1, 3, 1) > _release, isTrue);
      expect(const ReleaseVersion(1, 10, 0) > _release, isTrue);
      expect(const ReleaseVersion(1, 2, 9) < _release, isTrue);
    });
  });

  group('installed version comes from the platform', () {
    test('the v1.3.0 APK reports 1.3.0 (4)', () async {
      PackageInfo.setMockInitialValues(
        appName: 'NextRep',
        packageName: 'com.nextrep.nextrep',
        version: '1.3.0',
        buildNumber: '4',
        buildSignature: '',
      );
      final app = await const PlatformInstalledAppSource().read();
      expect((app.version, app.buildNumber), ('1.3.0', '4'));
      expect(app.releaseVersion, _release);
    });
  });

  group('v1.3.0 against GitHub', () {
    test('before publication (latest v1.2.0): this build is newer, never '
        'an update or up to date', () async {
      final result = await _checkAgainst(releaseJson(tag: 'v1.2.0'));
      expect(result, isA<NewerBuildInstalled>());
      final newer = result as NewerBuildInstalled;
      expect(newer.installed, _release);
      expect(newer.latest, _published);
    });

    test('a v1.2.0 draft or prerelease is still invalid', () async {
      for (final json in [
        releaseJson(tag: 'v1.2.0', draft: true),
        releaseJson(tag: 'v1.2.0', prerelease: true),
      ]) {
        expect(await _checkAgainst(json), isA<CheckInvalidRelease>());
      }
    });

    test('after publication (latest v1.3.0): up to date', () async {
      final result = await _checkAgainst(releaseJson(tag: 'v1.3.0'));
      expect(result, isA<UpToDate>());
      expect((result as UpToDate).latest, _release);
    });

    test('a synthetic future v1.3.1 / v1.4.0 / v1.10.0 with both official '
        'assets: available, pointing at its official page', () async {
      for (final tag in ['v1.3.1', 'v1.4.0', 'v1.10.0']) {
        final result = await _checkAgainst(releaseJson(tag: tag));
        expect(result, isA<UpdateAvailable>(), reason: tag);
        final available = result as UpdateAvailable;
        expect(available.installed, _release);
        expect(available.latest.tag, tag);
        expect(
          available.releasePage.toString(),
          'https://github.com/arunachaleswaranms/NextRep/releases/tag/$tag',
        );
      }
    });

    test('a future v1.4.0 missing either asset: not ready', () async {
      for (final assets in [
        const <Object>[],
        [androidAssets('v1.4.0').first],
        [androidAssets('v1.4.0').last],
        androidAssets('v1.4.0', apkState: 'starter'),
        androidAssets('v1.4.0', checksumState: 'starter'),
        androidAssets('v1.3.0'), // another release's files
      ]) {
        expect(
          await _checkAgainst(releaseJson(tag: 'v1.4.0', assets: assets)),
          isA<ReleaseNotReady>(),
        );
      }
    });

    test('drafts, prereleases and malformed future releases are rejected, '
        'never up to date or available', () async {
      for (final json in [
        releaseJson(tag: 'v1.3.0', draft: true),
        releaseJson(tag: 'v1.3.0', prerelease: true),
        releaseJson(tag: 'v1.4.0', draft: true),
        releaseJson(tag: 'v1.4.0', prerelease: true),
        releaseJson(tag: 'v1.4.0-rc1'),
        releaseJson(tag: '1.4.0'),
        releaseJson(tag: 'v1.4.0', prerelease: 'false'),
        releaseJson(htmlUrl: 'https://evil.example/releases/tag/v1.4.0'),
      ]) {
        expect(await _checkAgainst(json), isA<CheckInvalidRelease>());
      }
    });
  });

  group('About on v1.3.0', () {
    Future<void> setPhone(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Future<void> shutDown(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }

    Future<void> tapCheck(WidgetTester tester) async {
      final button = find.ancestor(
        of: find.text(_check),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('before publication: Version 1.3.0 / Build 4, no request '
        'until the tap, then exactly one, "newer than published v1.2.0"', (
      tester,
    ) async {
      final github = FakeGitHubClient(
        () async => githubResponse(200, json: releaseJson(tag: 'v1.2.0')),
      );
      await setPhone(tester);
      await tester.pumpWidget(_about(github: github, installed: _v130()));
      await tester.pumpAndSettle();
      expect(find.text('Version 1.3.0'), findsOneWidget);
      expect(find.text('Build 4'), findsOneWidget);
      await tester.pump(const Duration(minutes: 5));
      expect(github.requests, isEmpty);

      await tapCheck(tester);
      expect(github.requests, hasLength(1));
      expect(find.text(_newer), findsOneWidget);
      expect(
        find.text('Installed: v1.3.0 · Latest published: v1.2.0'),
        findsOneWidget,
      );
      expect(find.text(_upToDate), findsNothing);
      expect(find.textContaining('is available'), findsNothing);
      await tester.pump(const Duration(minutes: 5));
      expect(github.requests, hasLength(1));
      await shutDown(tester);
    });

    testWidgets('after publication: "latest published v1.3.0"', (tester) async {
      final github = FakeGitHubClient(
        () async => githubResponse(200, json: releaseJson(tag: 'v1.3.0')),
      );
      await setPhone(tester);
      await tester.pumpWidget(_about(github: github, installed: _v130()));
      await tester.pumpAndSettle();
      await tapCheck(tester);
      expect(github.requests, hasLength(1));
      expect(find.text(_upToDate), findsOneWidget);
      expect(find.text('Latest published: v1.3.0'), findsOneWidget);
      await shutDown(tester);
    });

    testWidgets('a synthetic future v1.4.0: available', (tester) async {
      final github = FakeGitHubClient(
        () async => githubResponse(200, json: releaseJson(tag: 'v1.4.0')),
      );
      await setPhone(tester);
      await tester.pumpWidget(_about(github: github, installed: _v130()));
      await tester.pumpAndSettle();
      await tapCheck(tester);
      expect(find.text('NextRep v1.4.0 is available.'), findsOneWidget);
      expect(
        find.text('Installed: v1.3.0 · Available: v1.4.0'),
        findsOneWidget,
      );
      await shutDown(tester);
    });
  });
}
