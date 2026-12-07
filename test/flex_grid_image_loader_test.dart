import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

// `imageLoader` must reach images inside flex and grid items, as it does for
// images in the main document.

Future<ui.Image> _image(WidgetTester tester) async {
  final image = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
        .drawRect(const Rect.fromLTWH(0, 0, 4, 4), Paint()..color = Colors.red);
    return recorder.endRecording().toImage(4, 4);
  });
  return image!;
}

Future<void> _pump(
  WidgetTester tester,
  String html,
  HyperImageLoader? loader,
) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: HyperViewer(
        html: html,
        mode: HyperRenderMode.sync,
        selectable: false,
        imageLoader: loader,
      ),
    ),
  ));
  await tester.pump();
}

/// The default `HyperImage` builds an `Image.network`. With an `imageLoader`
/// that widget must not be built: the render box also loads every `<img>`
/// through the loader on its own, so "the loader was called" alone proves
/// nothing about the widget.
void _expectNoDefaultImage() =>
    expect(find.byType(Image), findsNothing, reason: 'Image.network was built');

void main() {
  // The queue is a process-wide singleton and the recording loaders below never
  // complete, so each test starts from a clean one.
  setUp(LazyImageQueue.instance.resetForTesting);
  tearDown(LazyImageQueue.instance.resetForTesting);

  const containers = {
    'flex': 'display: flex',
    'grid': 'display: grid; grid-template-columns: 1fr',
  };

  for (final MapEntry(key: name, value: style) in containers.entries) {
    group('$name item', () {
      testWidgets('uses imageLoader for a direct image', (tester) async {
        final requested = <String>[];
        await _pump(
          tester,
          '<div style="$style"><img src="https://img.test/$name-direct.png" '
          'width="40" height="40"></div>',
          (src, onLoad, onError) => requested.add(src),
        );

        expect(requested, ['https://img.test/$name-direct.png']);
        _expectNoDefaultImage();
      });

      testWidgets('uses imageLoader for an image in a nested block',
          (tester) async {
        final requested = <String>[];
        await _pump(
          tester,
          '<div style="$style"><div><p>Photo</p>'
          '<img src="https://img.test/$name-nested.png" width="40" '
          'height="40"></div></div>',
          (src, onLoad, onError) => requested.add(src),
        );

        expect(requested, ['https://img.test/$name-nested.png']);
        _expectNoDefaultImage();
      });

      testWidgets('uses imageLoader for an image inside a link',
          (tester) async {
        final requested = <String>[];
        await _pump(
          tester,
          '<div style="$style"><div><a href="https://e.com">'
          '<img src="https://img.test/$name-link.png" width="40" '
          'height="40"> Open</a></div></div>',
          (src, onLoad, onError) => requested.add(src),
        );

        expect(requested, ['https://img.test/$name-link.png']);
        _expectNoDefaultImage();
      });

      testWidgets('draws the image the loader returns', (tester) async {
        final image = await _image(tester);
        await _pump(
          tester,
          '<div style="$style"><img src="https://img.test/$name-draw.png" '
          'width="40" height="40"></div>',
          (src, onLoad, onError) => onLoad(image.clone()),
        );
        await tester.pump();

        _expectNoDefaultImage();
        expect(find.byType(RawImage), findsOneWidget);
        // The pixels are the loader's 4x4 image. A grid column may stretch the
        // width, so only the height is checked.
        expect(tester.widget<RawImage>(find.byType(RawImage)).image?.width, 4);
        expect(tester.getSize(find.byType(RawImage)).height, 40);
      });

      testWidgets('shows an error placeholder when the loader fails',
          (tester) async {
        await _pump(
          tester,
          '<div style="$style"><img src="https://img.test/$name-fail.png" '
          'width="40" height="40"></div>',
          (src, onLoad, onError) => onError(StateError('offline')),
        );
        await tester.pump();

        _expectNoDefaultImage();
        expect(find.byIcon(Icons.broken_image), findsOneWidget);
      });
    });
  }

  testWidgets('without imageLoader a flex image keeps the default widget',
      (tester) async {
    await _pump(
      tester,
      '<div style="display: flex"><img src="https://img.test/default.png" '
      'width="40" height="40"></div>',
      null,
    );

    expect(find.byType(HyperImage), findsOneWidget);
    expect(find.byType(RawImage), findsNothing);
  });
}
