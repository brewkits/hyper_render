import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

DocumentNode _resolve(String html, {bool dark = false, String css = ''}) {
  final document = HtmlAdapter().parse(html);
  final resolver = StyleResolver()..darkSurface = dark;
  if (css.isNotEmpty) resolver.parseCss(css);
  resolver.resolveStyles(document);
  return document;
}

UDTNode _first(DocumentNode document, String tag) {
  UDTNode? found;
  document.traverse((n) {
    if (n.tagName == tag) found ??= n;
  });
  return found!;
}

TextNode _text(DocumentNode document) {
  TextNode? found;
  document.traverse((n) {
    if (n is TextNode && n.text.trim().isNotEmpty) found ??= n;
  });
  return found!;
}

const _table = '<hr><table><thead><tr><th>H</th></tr></thead></table>';

/// Color of the pixel at ([x], [y]) of the viewer painted on white.
Future<Color> _pixel(WidgetTester tester, String html, int x, int y) async {
  final key = GlobalKey();
  await tester.pumpWidget(MaterialApp(
    home: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: key,
        child: Container(
          color: Colors.white,
          width: 200,
          height: 120,
          child: HyperViewer(html: html, mode: HyperRenderMode.sync),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final data = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return image.toByteData(format: ui.ImageByteFormat.rawRgba);
  });
  final i = (y * 200 + x) * 4;
  return Color.fromARGB(
      255, data!.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
}

void main() {
  group('dark surface (#62)', () {
    test('dims the rule and the header cell background', () {
      final light = _resolve(_table);
      final dark = _resolve(_table, dark: true);

      expect(_first(light, 'hr').style.borderColor, const Color(0xFFDDDDDD));
      expect(_first(dark, 'hr').style.borderColor, const Color(0xFF3F3F46));
      for (final tag in ['th', 'thead']) {
        expect(
            _first(dark, tag).style.backgroundColor, const Color(0xFF2A2A2E));
      }
    });

    test('keeps a light header cell under a dark text color from the page', () {
      final dark = _resolve(_table, dark: true, css: 'th { color: #222222 }');

      expect(_first(dark, 'th').style.backgroundColor, const Color(0xFFF5F5F5));
    });

    testWidgets('dims the table grid unless CSS sets a colour', (tester) async {
      Future<Color> grid(ThemeData theme, String css) async {
        await tester.pumpWidget(MaterialApp(
          theme: theme,
          themeAnimationDuration: Duration.zero,
          home: Scaffold(
            body: HyperViewer(
              key: UniqueKey(),
              html: '<table><tr><td>a</td></tr></table>',
              customCss: css,
              mode: HyperRenderMode.sync,
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final table = tester.widget(find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_HyperTableWidget'));
        return (table as dynamic).borderColor as Color;
      }

      expect(await grid(ThemeData.light(), ''), const Color(0xFFE0E0E0));
      expect(await grid(ThemeData.dark(), ''), const Color(0xFF3F3F46));
      expect(await grid(ThemeData.dark(), 'td { border-color: #ff0000 }'),
          const Color(0xFFFF0000));
    });

    test('page CSS still wins', () {
      final dark = _resolve(_table,
          dark: true,
          css: 'th { background-color: #ff0000 } hr { border-color: #00ff00 }');

      expect(_first(dark, 'th').style.backgroundColor, const Color(0xFFFF0000));
      expect(_first(dark, 'hr').style.borderColor, const Color(0xFF00FF00));
    });
  });

  group('bottom margin (#63)', () {
    // A 20px box (explicit line-height) followed by a 30px margin.
    const box = '<div style="font-size:10px;line-height:2;margin:0 0 30px 0;'
        'background:#ff0000">x</div><p>next</p>';

    testWidgets('is not covered by the background', (tester) async {
      expect(await _pixel(tester, box, 150, 10), const Color(0xFFFF0000));
      expect(await _pixel(tester, box, 150, 35), Colors.white);
    });
  });

  group('text-decoration-style (#64)', () {
    test('is parsed and reaches the text inside the element', () {
      for (final MapEntry(key: css, value: expected) in {
        'dotted': TextDecorationStyle.dotted,
        'dashed': TextDecorationStyle.dashed,
        'double': TextDecorationStyle.double,
        'wavy': TextDecorationStyle.wavy,
        'solid': TextDecorationStyle.solid,
      }.entries) {
        final document = _resolve('<span style="text-decoration:underline;'
            'text-decoration-style:$css"><b>t</b></span>');
        final style = _text(document).style;

        expect(style.textDecorationStyle, expected, reason: css);
        expect(style.toTextStyle().decorationStyle, expected);
      }
    });

    test('an unknown value is ignored', () {
      final document =
          _resolve('<u style="text-decoration-style:zigzag">t</u>');

      expect(_text(document).style.textDecorationStyle, isNull);
    });
  });
}
