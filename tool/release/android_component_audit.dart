// Audits a built NextRep APK's components and its home-screen widgets
// (Phases 13E2, 13E3 and 13I-B): the exact components by name, the exported
// allowlist, the exact permissions, the launcher activity's filter, and
// both widget providers and their infos. Used by CI
// (.github/workflows/flutter-ci.yml) and by
// tool/release/prepare_android_release.sh; its rules are tested with
// mutated aapt2 dumps in test/tool/android_component_audit_test.dart.
//
//   dart run tool/release/android_component_audit.dart --aapt2 <aapt2> <apk>
//
// Reads the APK only, through aapt2. Prints every finding; exits 1 if any.

import 'dart:io';

/// Every activity, activity-alias, service, receiver and provider in the
/// merged manifest, by name: v1.3.0's 19 and the two widgets' providers
/// (13E2, 13E3). The interactive widget's receiver, the 22nd in 13E3–13H,
/// is gone (13I-B).
const expectedComponentNames = {
  'com.nextrep.nextrep.MainActivity',
  'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver',
  'com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver',
  'com.nextrep.nextrep.widget.ArcProgressWidgetProvider',
  'com.nextrep.nextrep.widget.QuickHydrationWidgetProvider',
  'com.nextrep.nextrep.focusguard.FocusGuardCheckProvider',
  'androidx.startup.InitializationProvider',
  'androidx.work.impl.background.systemalarm.SystemAlarmService',
  'androidx.work.impl.background.systemjob.SystemJobService',
  r'androidx.work.impl.utils.ForceStopRunnable$BroadcastReceiver',
  r'androidx.work.impl.background.systemalarm.ConstraintProxy$BatteryChargingProxy',
  r'androidx.work.impl.background.systemalarm.ConstraintProxy$BatteryNotLowProxy',
  r'androidx.work.impl.background.systemalarm.ConstraintProxy$StorageNotLowProxy',
  r'androidx.work.impl.background.systemalarm.ConstraintProxy$NetworkStateProxy',
  'androidx.work.impl.background.systemalarm.RescheduleReceiver',
  'androidx.work.impl.background.systemalarm.ConstraintProxyUpdateReceiver',
  'androidx.work.impl.diagnostics.DiagnosticsReceiver',
  'dev.fluttercommunity.plus.share.ShareFileProvider',
  'dev.fluttercommunity.plus.share.SharePlusPendingIntent',
  'androidx.room.MultiInstanceInvalidationService',
  'androidx.profileinstaller.ProfileInstallReceiver',
};

/// How many there are: none may be declared twice.
const expectedComponents = 21;

/// The permissions the APK requests, exactly (unchanged since v1.3.0).
const expectedPermissions = {
  'android.permission.INTERNET',
  'android.permission.RECEIVE_BOOT_COMPLETED',
  'android.permission.VIBRATE',
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.PACKAGE_USAGE_STATS',
  'android.permission.WAKE_LOCK',
  'com.nextrep.nextrep.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION',
};

/// The components other apps may start, exactly (unchanged since v1.3.0):
/// the launcher activity, and three library components each guarded by a
/// system-only permission.
const exportedAllowlist = {
  'com.nextrep.nextrep.MainActivity',
  'androidx.work.impl.background.systemjob.SystemJobService',
  'androidx.work.impl.diagnostics.DiagnosticsReceiver',
  'androidx.profileinstaller.ProfileInstallReceiver',
};

const widgetProvider = 'com.nextrep.nextrep.widget.ArcProgressWidgetProvider';

/// The NextRep Water widget (read-only since Phase 13I-B); the class keeps
/// its first name.
const waterProvider = 'com.nextrep.nextrep.widget.QuickHydrationWidgetProvider';

const mainActivity = 'com.nextrep.nextrep.MainActivity';

/// The interactive widget's "+1" receiver, removed in Phase 13I-B. An APK
/// that declares it again, anywhere, fails.
const removedReceiver = 'WidgetActionReceiver';

/// The system broadcasts the Arc Progress provider listens to, exactly.
const widgetActions = {
  'android.appwidget.action.APPWIDGET_UPDATE',
  'android.intent.action.TIME_SET',
  'android.intent.action.TIMEZONE_CHANGED',
};

/// Each widget provider and the broadcasts it listens to, exactly. NextRep
/// Water's re-renders on time changes and at midnight come through
/// Arc Progress's provider (one alarm, no second time-change receiver).
const widgetProviders = {
  widgetProvider: widgetActions,
  waterProvider: {'android.appwidget.action.APPWIDGET_UPDATE'},
};

const _componentTags = {
  'activity',
  'activity-alias',
  'service',
  'receiver',
  'provider',
};

/// One element of an `aapt2 dump xmltree` listing.
final class XmlNode {
  XmlNode(this.tag, this.depth);

  final String tag;
  final int depth;
  final attributes = <String, String>{};
  final children = <XmlNode>[];

  /// An attribute by its short name (`exported`, `name`), raw value
  /// (`true`, `0x00000001`, `"text"` unquoted, `@0x7f100000`).
  String? attr(String name) => attributes[name];

  Iterable<XmlNode> descendants() sync* {
    for (final child in children) {
      yield child;
      yield* child.descendants();
    }
  }
}

final _element = RegExp(r'^(\s*)E: ([\w-]+) \(line=\d+\)');
final _attribute = RegExp(
  r'^\s*A: (?:http://schemas\.android\.com/apk/res/android:)?([\w:]+)(?:\(0x[0-9a-f]+\))?=(.*)$',
);

/// Parses aapt2's xmltree text into elements (namespace lines ignored).
XmlNode parseXmlTree(String dump) {
  final root = XmlNode('#root', -1);
  final stack = <XmlNode>[root];
  for (final line in dump.split('\n')) {
    final e = _element.firstMatch(line);
    if (e != null) {
      final node = XmlNode(e[2]!, e[1]!.length);
      while (stack.last.depth >= node.depth) {
        stack.removeLast();
      }
      stack.last.children.add(node);
      stack.add(node);
      continue;
    }
    final a = _attribute.firstMatch(line);
    if (a != null && stack.length > 1) {
      var value = a[2]!;
      // "text" (Raw: "text") → text
      final quoted = RegExp(r'^"([^"]*)"').firstMatch(value);
      if (quoted != null) value = quoted[1]!;
      stack.last.attributes[a[1]!] = value;
    }
  }
  return root;
}

List<XmlNode> components(XmlNode manifest) => [
  for (final node in manifest.descendants())
    if (_componentTags.contains(node.tag)) node,
];

Set<String> actionsOf(XmlNode component) => {
  for (final node in component.descendants())
    if (node.tag == 'action' && node.attr('name') != null) node.attr('name')!,
};

/// The resource id (`@0x7f…`) of the widget info [provider] names.
String? widgetInfoResource(
  XmlNode manifest, [
  String provider = widgetProvider,
]) {
  for (final c in components(manifest)) {
    if (c.attr('name') != provider) continue;
    for (final m in c.children) {
      if (m.tag == 'meta-data' &&
          m.attr('name') == 'android.appwidget.provider') {
        return m.attr('resource');
      }
    }
  }
  return null;
}

/// The packaged path of resource [id] (`@0x7f100000`) in an
/// `aapt2 dump resources` listing (release paths may be shortened).
String? resourcePath(String resourcesDump, String id) {
  final hex = id.replaceFirst('@', '');
  final lines = resourcesDump.split('\n');
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].trim().startsWith('resource $hex ')) {
      for (var j = i + 1; j < lines.length && j <= i + 4; j++) {
        final file = RegExp(r'\(file\) (\S+) type=XML').firstMatch(lines[j]);
        if (file != null) return file[1];
      }
    }
  }
  return null;
}

/// Every rule the manifest breaks; empty when it passes.
List<String> auditManifest(XmlNode manifest) {
  final findings = <String>[];
  final all = components(manifest);
  if (all.length != expectedComponents) {
    findings.add(
      'Expected $expectedComponents components, found ${all.length}: '
      '${all.map((c) => c.attr('name')).join(', ')}',
    );
  }
  final names = [for (final c in all) c.attr('name') ?? '?'];
  for (final extra in names.toSet().difference(expectedComponentNames)) {
    findings.add('Unexpected component: $extra');
  }
  for (final missing in expectedComponentNames.difference(names.toSet())) {
    findings.add('Expected component missing: $missing');
  }
  for (final name in names) {
    if (name.endsWith('.$removedReceiver')) {
      findings.add('The interactive widget receiver is back: $name');
    }
  }
  final exported = {
    for (final c in all)
      if (c.attr('exported') == 'true') c.attr('name') ?? '?',
  };
  for (final extra in exported.difference(exportedAllowlist)) {
    findings.add('Exported component outside the allowlist: $extra');
  }
  for (final missing in exportedAllowlist.difference(exported)) {
    findings.add('Allowlisted component no longer exported: $missing');
  }
  for (final c in all) {
    if (c.descendants().any((n) => n.tag == 'intent-filter') &&
        c.attr('exported') == null) {
      findings.add(
        '${c.attr('name')} has an intent filter but no explicit '
        'android:exported',
      );
    }
  }

  final permissions = {
    for (final n in manifest.descendants())
      if ((n.tag == 'uses-permission' || n.tag == 'uses-permission-sdk-23') &&
          n.attr('name') != null)
        n.attr('name')!,
  };
  for (final extra in permissions.difference(expectedPermissions)) {
    findings.add('Unexpected permission: $extra');
  }
  for (final missing in expectedPermissions.difference(permissions)) {
    findings.add('Expected permission missing: $missing');
  }

  final providers = {
    for (final c in all)
      if (c.children.any(
        (m) =>
            m.tag == 'meta-data' &&
            m.attr('name') == 'android.appwidget.provider',
      ))
        c.attr('name'),
  };
  if (providers.length != widgetProviders.length ||
      !providers.containsAll(widgetProviders.keys)) {
    findings.add(
      'Expected exactly the widget providers ${widgetProviders.keys.toList()}, '
      'found ${providers.toList()}',
    );
  }
  final updaters = {
    for (final c in all)
      if (actionsOf(c).contains('android.appwidget.action.APPWIDGET_UPDATE'))
        c.attr('name'),
  };
  if (updaters.difference(widgetProviders.keys.toSet()).isNotEmpty) {
    findings.add('APPWIDGET_UPDATE is received by ${updaters.toList()}');
  }
  for (final MapEntry(key: name, value: expected) in widgetProviders.entries) {
    final declared = [
      for (final c in all)
        if (c.attr('name') == name) c,
    ];
    if (declared.length != 1) {
      findings.add('$name is declared ${declared.length} times');
      continue;
    }
    final w = declared.single;
    _privateMainProcessReceiver(w, name, findings);
    final actions = actionsOf(w);
    if (actions.length != expected.length || !actions.containsAll(expected)) {
      findings.add('$name receives $actions, expected $expected');
    }
    if (w.descendants().any((n) => n.tag == 'data' || n.tag == 'category')) {
      findings.add('$name filters on data or a category');
    }
  }

  // The launcher activity takes no other intent from outside: "Open Water"
  // is NextRep's own explicit intent and needs no filter.
  for (final c in all) {
    if (c.attr('name') != mainActivity) continue;
    final filters = c.descendants().where((n) => n.tag == 'intent-filter');
    final actions = actionsOf(c);
    if (filters.length != 1 ||
        actions.length != 1 ||
        !actions.contains('android.intent.action.MAIN') ||
        c.descendants().any((n) => n.tag == 'data')) {
      findings.add('$mainActivity filters on more than MAIN: $actions');
    }
  }
  return findings;
}

/// A receiver that only the system and NextRep itself can reach.
void _privateMainProcessReceiver(
  XmlNode c,
  String name,
  List<String> findings,
) {
  if (c.tag != 'receiver') findings.add('$name is a ${c.tag}');
  if (c.attr('exported') != 'false') {
    findings.add('$name must be android:exported="false"');
  }
  if (c.attr('process') != null) {
    findings.add(
      '$name must run in the main process, not ${c.attr('process')}',
    );
  }
  if (c.attr('permission') != null) {
    findings.add('$name declares a permission');
  }
}

/// Every rule the widget info XML breaks; empty when it passes.
List<String> auditWidgetInfo(XmlNode info) {
  final findings = <String>[];
  final providers = [
    for (final n in info.descendants())
      if (n.tag == 'appwidget-provider') n,
  ];
  if (providers.length != 1) {
    return ['The widget info is not one appwidget-provider element'];
  }
  final p = providers.single;
  if (p.attr('widgetCategory') != '0x00000001') {
    findings.add(
      'widgetCategory must be home_screen only (0x00000001), '
      'found ${p.attr('widgetCategory')}',
    );
  }
  if (p.attr('updatePeriodMillis') != '0') {
    findings.add(
      'updatePeriodMillis must be 0, found '
      '${p.attr('updatePeriodMillis')}',
    );
  }
  if (p.attr('configure') != null) {
    findings.add('The widget declares a configuration activity');
  }
  return findings;
}

Future<void> main(List<String> args) async {
  if (args.length != 3 || args[0] != '--aapt2') {
    stderr.writeln('usage: android_component_audit.dart --aapt2 <aapt2> <apk>');
    exit(2);
  }
  final aapt2 = args[1];
  final apk = args[2];

  Future<String> dump(List<String> arguments) async {
    final result = await Process.run(aapt2, ['dump', ...arguments, apk]);
    if (result.exitCode != 0) {
      stderr.writeln(
        'aapt2 dump ${arguments.join(' ')} failed: ${result.stderr}',
      );
      exit(2);
    }
    return result.stdout as String;
  }

  final manifest = parseXmlTree(
    await dump(['xmltree', '--file', 'AndroidManifest.xml']),
  );
  final findings = auditManifest(manifest);
  final resources = await dump(['resources']);
  final infoPaths = <String, String>{};
  for (final provider in widgetProviders.keys) {
    final infoId = widgetInfoResource(manifest, provider);
    final infoPath = infoId == null ? null : resourcePath(resources, infoId);
    if (infoPath == null) {
      findings.add(
        'The widget info resource of $provider ($infoId) was not found',
      );
      continue;
    }
    infoPaths[provider] = infoPath;
    findings.addAll([
      for (final f in auditWidgetInfo(
        parseXmlTree(await dump(['xmltree', '--file', infoPath])),
      ))
        '$provider: $f',
    ]);
  }

  final count = components(manifest).length;
  if (findings.isEmpty) {
    stdout
      ..writeln('Components: $count (expected $expectedComponents)')
      ..writeln('Exported: ${exportedAllowlist.join(', ')}')
      ..writeln('Permissions: ${expectedPermissions.join(', ')}')
      ..writeln(
        'Widgets: ${[for (final MapEntry(:key, :value) in widgetProviders.entries) '$key (${value.join(', ')}; info ${infoPaths[key]})'].join('; ')}: '
        'not exported, main process, home screen only, updatePeriodMillis 0, '
        'no configuration',
      )
      ..writeln('No $removedReceiver; $mainActivity filters on MAIN only')
      ..writeln('Component audit passed');
    return;
  }
  for (final f in findings) {
    stdout.writeln('::error::$f');
  }
  exit(1);
}
