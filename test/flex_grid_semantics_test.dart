import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

// Content that a child widget renders (flex/grid items, table cells,
// <details>) is announced by that widget. The label RenderHyperBox builds for
// the whole document must not repeat it, or a screen reader reads it twice.

List<String> _labels(WidgetTester tester) {
  final labels = <String>[];
  void visit(SemanticsNode node) {
    final label = node.getSemanticsData().label;
    if (label.isNotEmpty) labels.add(label);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  final owner = tester.binding.renderViews.single.owner!;
  visit(owner.semanticsOwner!.rootSemanticsNode!);
  return labels;
}

int _count(List<String> labels, String word) =>
    labels.fold(0, (sum, l) => sum + word.allMatches(l).length);

Future<List<String>> _pump(WidgetTester tester, String html) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: HyperViewer(
          html: html,
          mode: HyperRenderMode.sync,
          selectable: false,
          onLinkTap: (_) {},
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return _labels(tester);
}

void main() {
  late SemanticsHandle semantics;
  setUp(() => semantics = SemanticsBinding.instance.ensureSemantics());
  tearDown(() => semantics.dispose());

  const containers = {
    'flex': 'display: flex',
    'grid': 'display: grid; grid-template-columns: 1fr',
  };

  for (final MapEntry(key: name, value: style) in containers.entries) {
    group('$name item', () {
      testWidgets('announces its text once', (tester) async {
        final labels = await _pump(
          tester,
          '<div style="$style"><div><h3>Heading</h3>'
          '<p>Read <a href="https://e.com">more</a> here</p></div></div>',
        );

        expect(_count(labels, 'Heading'), 1, reason: '$labels');
        expect(_count(labels, 'here'), 1, reason: '$labels');
      });

      testWidgets('announces an image alt once', (tester) async {
        final labels = await _pump(
          tester,
          '<div style="$style"><img src="https://img.test/cat-$name.png" '
          'alt="Sleeping cat" width="40" height="40"></div>',
        );

        expect(_count(labels, 'Sleeping cat'), 1, reason: '$labels');
      });

      testWidgets('stays silent for a decorative image (alt="")',
          (tester) async {
        final labels = await _pump(
          tester,
          '<div style="$style"><img src="https://img.test/deco-$name.png" '
          'alt="" width="40" height="40"><p>Caption</p></div>',
        );

        expect(_count(labels, 'Image'), 0, reason: '$labels');
        expect(_count(labels, 'Caption'), 1, reason: '$labels');
      });

      testWidgets('text outside the container is still announced',
          (tester) async {
        final labels = await _pump(
          tester,
          '<p>Intro paragraph</p><div style="$style"><div>Inside</div></div>',
        );

        expect(_count(labels, 'Intro paragraph'), 1, reason: '$labels');
        expect(_count(labels, 'Inside'), 1, reason: '$labels');
      });
    });
  }

  testWidgets('a table cell announces its text once', (tester) async {
    final labels = await _pump(
      tester,
      '<table><tr><td>Cellular</td><td>Other</td></tr></table>',
    );

    expect(_count(labels, 'Cellular'), 1, reason: '$labels');
    expect(_count(labels, 'Other'), 1, reason: '$labels');
  });

  testWidgets('an open <details> announces its text once', (tester) async {
    final labels = await _pump(
      tester,
      '<details open><summary>Summed</summary><p>Hidden body</p></details>',
    );

    expect(_count(labels, 'Summed'), 1, reason: '$labels');
    expect(_count(labels, 'Hidden body'), 1, reason: '$labels');
  });
}
