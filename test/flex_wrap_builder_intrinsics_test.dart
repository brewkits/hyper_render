import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

// A wrapping flex item with a flex-basis is measured for its min-content
// width. A `widgetBuilder` widget may use LayoutBuilder, which cannot answer
// intrinsic queries, so that measurement must not reach it.

Future<void> _pump(WidgetTester tester, String item) async {
  tester.view.physicalSize = const Size(370, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: HyperViewer(
          html: '<div style="display:flex;flex-wrap:wrap;gap:8px">'
              '<div style="flex:1 1 140px">$item</div>'
              '<div style="flex:1 1 140px">Other</div></div>',
          mode: HyperRenderMode.sync,
          selectable: false,
          onLinkTap: (_) {},
          widgetBuilder: (node) => node is AtomicNode && node.tagName == 'img'
              ? LayoutBuilder(
                  builder: (_, __) =>
                      const SizedBox(key: Key('built'), width: 20, height: 20),
                )
              : null,
        ),
      ),
    ),
  ));
  await tester.pump();
}

void main() {
  const items = {
    'a block image': '<img src="https://img.test/a.png">',
    'an image inside a link':
        '<a href="https://example.com"><img src="https://img.test/b.png"> Go</a>',
    'an image in a nested block':
        '<div><p>Text</p><img src="https://img.test/c.png"></div>',
  };

  for (final MapEntry(key: name, value: html) in items.entries) {
    testWidgets('lays out a LayoutBuilder from widgetBuilder: $name',
        (tester) async {
      await _pump(tester, html);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('built')), findsOneWidget);
      // Both items still share one line.
      expect(tester.getTopLeft(find.text('Other', findRichText: true)).dy, 0);
    });
  }

  const wrap = 'display:flex;flex-wrap:wrap';
  const others = {
    'the image as a flex item itself':
        '<div style="$wrap"><img src="https://img.test/d.png" '
            'style="flex:1 1 140px"><div style="flex:1 1 140px">Other</div></div>',
    'a wrapping flex nested in an item':
        '<div style="$wrap"><div style="flex:1 1 140px"><div style="$wrap">'
            '<div style="flex:1 1 40px"><p>Text</p>'
            '<img src="https://img.test/e.png"></div></div></div></div>',
  };

  for (final MapEntry(key: name, value: html) in others.entries) {
    testWidgets('lays out a LayoutBuilder from widgetBuilder: $name',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HyperViewer(
              html: html,
              mode: HyperRenderMode.sync,
              selectable: false,
              widgetBuilder: (node) =>
                  node is AtomicNode && node.tagName == 'img'
                      ? LayoutBuilder(
                          builder: (_, __) => const SizedBox(
                              key: Key('built'), width: 20, height: 20),
                        )
                      : null,
            ),
          ),
        ),
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('built')), findsOneWidget);
    });
  }
}
