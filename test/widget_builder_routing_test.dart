import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

const _customKey = ValueKey('custom-img');

// <svg><rect width="10" height="10"/></svg>, base64-encoded.
const _svgDataUri = 'data:image/svg+xml;base64,'
    'PHN2Zz48cmVjdCB3aWR0aD0iMTAiIGhlaWdodD0iMTAiLz48L3N2Zz4=';

Widget? _customImage(UDTNode node) {
  if (node is AtomicNode && node.tagName == 'img') {
    return const SizedBox(key: _customKey, width: 10, height: 10);
  }
  return null;
}

Future<ui.Image> _fakeImage() {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    Uint8List.fromList(List.filled(4 * 2 * 2, 255)),
    2,
    2,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

void _fakeLoader(
  String src,
  void Function(ui.Image image) onLoad,
  void Function(Object error) onError,
) {
  _fakeImage().then(onLoad);
}

void main() {
  setUp(() => LazyImageQueue.instance.resetForTesting());
  tearDown(() => LazyImageQueue.instance.resetForTesting());

  group('widgetBuilder for images inside flex and grid containers', () {
    for (final display in [DisplayType.flex, DisplayType.grid]) {
      testWidgets('builds an <img> inside display: ${display.name}',
          (tester) async {
        final doc = DocumentNode(children: [
          BlockNode(
            tagName: 'div',
            style: ComputedStyle(display: display),
            children: [
              AtomicNode(tagName: 'img', src: 'https://example.com/a.png'),
            ],
          ),
        ]);

        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: HyperRenderWidget(
              document: doc,
              widgetBuilder: _customImage,
              imageLoader: _fakeLoader,
            ),
          ),
        ));
        await tester.pump();

        expect(find.byKey(_customKey), findsOneWidget);
        expect(find.byType(HyperImage), findsNothing);
      });
    }
  });

  group('HyperViewer widgetBuilder and the built-in SVG builder', () {
    testWidgets('widgetBuilder builds an <img> with an SVG source',
        (tester) async {
      final doc = DocumentNode(children: [
        BlockNode.p(children: [
          AtomicNode(tagName: 'img', src: 'https://example.com/icon.svg'),
        ]),
      ]);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: HyperViewer.fromNode(
            document: doc,
            widgetBuilder: _customImage,
            imageLoader: _fakeLoader,
          ),
        ),
      ));
      await tester.pump();

      expect(find.byKey(_customKey), findsOneWidget);
      expect(find.byType(SvgPicture), findsNothing);
    });

    testWidgets('an SVG the builder skips still renders with flutter_svg',
        (tester) async {
      final doc = DocumentNode(children: [
        BlockNode.p(children: [
          AtomicNode(tagName: 'img', src: _svgDataUri),
        ]),
      ]);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: HyperViewer.fromNode(
            document: doc,
            widgetBuilder: (_) => null,
            imageLoader: _fakeLoader,
          ),
        ),
      ));
      await tester.pump();

      expect(find.byType(SvgPicture), findsOneWidget);
    });
  });

  group('nested renderers keep widgetBuilder and imageLoader', () {
    final containers = <String, UDTNode Function(UDTNode img)>{
      'a table cell': (img) => TableNode(children: [
            TableRowNode(children: [
              TableCellNode(children: [img]),
            ]),
          ]),
      'a float block': (img) => BlockNode(
            tagName: 'div',
            style: ComputedStyle(float: HyperFloat.left),
            children: [img],
          ),
      'a <details> body': (img) => BlockNode(
            tagName: 'details',
            attributes: {'open': ''},
            children: [
              BlockNode(tagName: 'summary', children: [TextNode('More')]),
              BlockNode.p(children: [img]),
            ],
          ),
    };

    for (final MapEntry(key: name, value: wrap) in containers.entries) {
      testWidgets('builds and loads an <img> inside $name', (tester) async {
        final doc = DocumentNode(children: [
          wrap(AtomicNode(tagName: 'img', src: 'https://example.com/a.png')),
        ]);

        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: HyperRenderWidget(
              document: doc,
              widgetBuilder: _customImage,
              imageLoader: _fakeLoader,
            ),
          ),
        ));
        await tester.pump();

        expect(find.byKey(_customKey), findsOneWidget);
        expect(find.byType(HyperImage), findsNothing);
        final boxes = tester
            .renderObjectList<RenderHyperBox>(find.byType(HyperRenderWidget))
            .toList();
        expect(boxes.length, greaterThan(1));
        for (final box in boxes) {
          expect(box.imageLoader, same(_fakeLoader));
        }
      });
    }
  });
}
