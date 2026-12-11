// Audits a built NextRep APK's components and its home-screen widget
// (Phase 13E2): the exact component count, the exported allowlist, and the
// read-only Arc Progress widget's provider and info. Used by CI
// (.github/workflows/flutter-ci.yml) and by
// tool/release/prepare_android_release.sh; its rules are tested with
// mutated aapt2 dumps in test/tool/android_component_audit_test.dart.
//
//   dart run tool/release/android_component_audit.dart --aapt2 <aapt2> <apk>
//
// Reads the APK only, through aapt2. Prints every finding; exits 1 if any.

import 'dart:io';

/// Every activity, activity-alias, service, receiver and provider in the
/// merged manifest: v1.3.0's 19 plus the Arc Progress widget's provider.
const expectedComponents = 20;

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

/// The system broadcasts the widget's provider listens to, exactly.
const widgetActions = {
  'android.appwidget.action.APPWIDGET_UPDATE',
  'android.intent.action.TIME_SET',
  'android.intent.action.TIMEZONE_CHANGED',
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

/// The resource id (`@0x7f…`) of the widget info the provider names.
String? widgetInfoResource(XmlNode manifest) {
  for (final c in components(manifest)) {
    if (c.attr('name') != widgetProvider) continue;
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

  final providers = [
    for (final c in all)
      if (c.children.any(
        (m) =>
            m.tag == 'meta-data' &&
            m.attr('name') == 'android.appwidget.provider',
      ))
        c,
  ];
  if (providers.length != 1 ||
      providers.single.attr('name') != widgetProvider) {
    findings.add(
      'Expected exactly one widget provider ($widgetProvider), found '
      '${providers.map((c) => c.attr('name')).toList()}',
    );
  }
  final updaters = [
    for (final c in all)
      if (actionsOf(c).contains('android.appwidget.action.APPWIDGET_UPDATE'))
        c.attr('name'),
  ];
  if (updaters.length > 1 ||
      (updaters.isNotEmpty && updaters.single != widgetProvider)) {
    findings.add('APPWIDGET_UPDATE is received by $updaters');
  }
  final widget = [
    for (final c in all)
      if (c.attr('name') == widgetProvider) c,
  ];
  if (widget.length != 1) {
    findings.add('$widgetProvider is declared ${widget.length} times');
  } else {
    final w = widget.single;
    if (w.tag != 'receiver') findings.add('$widgetProvider is a ${w.tag}');
    if (w.attr('exported') != 'false') {
      findings.add('$widgetProvider must be android:exported="false"');
    }
    if (w.attr('process') != null) {
      findings.add(
        '$widgetProvider must run in the main process, '
        'not ${w.attr('process')}',
      );
    }
    if (w.attr('permission') != null) {
      findings.add('$widgetProvider declares a permission');
    }
    final actions = actionsOf(w);
    if (actions.length != widgetActions.length ||
        !actions.containsAll(widgetActions)) {
      findings.add(
        '$widgetProvider receives $actions, expected $widgetActions',
      );
    }
    if (w.descendants().any((n) => n.tag == 'data' || n.tag == 'category')) {
      findings.add('$widgetProvider filters on data or a category');
    }
  }
  return findings;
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
  final infoId = widgetInfoResource(manifest);
  final infoPath = infoId == null
      ? null
      : resourcePath(await dump(['resources']), infoId);
  if (infoPath == null) {
    findings.add('The widget info resource ($infoId) was not found');
  } else {
    findings.addAll(
      auditWidgetInfo(
        parseXmlTree(await dump(['xmltree', '--file', infoPath])),
      ),
    );
  }

  final count = components(manifest).length;
  if (findings.isEmpty) {
    stdout
      ..writeln('Components: $count (expected $expectedComponents)')
      ..writeln('Exported: ${exportedAllowlist.join(', ')}')
      ..writeln(
        'Widget: $widgetProvider, not exported, main process, '
        '${widgetActions.join(', ')}; info $infoPath: home screen only, '
        'updatePeriodMillis 0, no configuration',
      )
      ..writeln('Component audit passed');
    return;
  }
  for (final f in findings) {
    stdout.writeln('::error::$f');
  }
  exit(1);
}
