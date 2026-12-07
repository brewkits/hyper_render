import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

/// Pixel-level checks for RenderHyperBox paint paths that "does not throw"
/// tests cannot see: each case renders, rasterizes, and counts pixels of
/// the colour that path is supposed to draw.
void main() {
  final boundaryKey = GlobalKey();

  Future<ui.Image> render(
    WidgetTester tester,
    String html, {
    bool debugBounds = false,
    String? customCss,
    void Function(RenderHyperBox box)? before,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: RepaintBoundary(
          key: boundaryKey,
          child: SizedBox(
            width: 400,
            height: 300,
            child: HyperViewer(
              html: html,
              customCss: customCss,
              mode: HyperRenderMode.sync,
              selectable: true,
              debugShowHyperRenderBounds: debugBounds,
              selectionColor: const Color(0xFF00FF00),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    if (before != null) {
      before(tester
          .renderObject<RenderHyperBox>(find.byType(HyperRenderWidget).first));
      await tester.pumpAndSettle();
    }
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    late ui.Image image;
    await tester.runAsync(() async {
      image = await boundary.toImage();
    });
    return image;
  }

  /// Pixels within [tolerance] per channel of [color] (alpha ignored).
  /// The boundary has no background, so translucent paints keep their own
  /// RGB rather than blending toward white.
  Future<int> countPixels(WidgetTester tester, ui.Image image, Color color,
      {int tolerance = 40}) async {
    late ByteData data;
    await tester.runAsync(() async {
      data =
          (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
    });
    final r = (color.r * 255).round(),
        g = (color.g * 255).round(),
        b = (color.b * 255).round();
    var n = 0;
    for (var i = 0; i < data.lengthInBytes; i += 4) {
      if ((data.getUint8(i) - r).abs() <= tolerance &&
          (data.getUint8(i + 1) - g).abs() <= tolerance &&
          (data.getUint8(i + 2) - b).abs() <= tolerance) {
        n++;
      }
    }
    return n;
  }

  Future<Set<int>> rowsWithColor(
      WidgetTester tester, ui.Image image, Color color) async {
    late ByteData data;
    await tester.runAsync(() async {
      data =
          (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
    });
    final r = (color.r * 255).round(),
        g = (color.g * 255).round(),
        b = (color.b * 255).round();
    final rows = <int>{};
    for (var i = 0; i < data.lengthInBytes; i += 4) {
      if ((data.getUint8(i) - r).abs() <= 40 &&
          (data.getUint8(i + 1) - g).abs() <= 40 &&
          (data.getUint8(i + 2) - b).abs() <= 40) {
        rows.add(i ~/ 4 ~/ image.width);
      }
    }
    return rows;
  }

  const red = Color(0xFFFF0000);

  for (final style in ['solid', 'dashed', 'dotted', 'double']) {
    testWidgets('block border-style: $style paints the border colour',
        (tester) async {
      final image = await render(
          tester,
          '<div style="border: 6px $style #ff0000; padding: 8px">'
          'Bordered</div>');
      final borderPixels = await countPixels(tester, image, red);
      // A 6px border around a ~400px-wide box: hundreds of red pixels even
      // for dotted/dashed (which leave gaps) — none would mean not painted.
      expect(borderPixels, greaterThan(200), reason: style);
    });
  }

  testWidgets('a side border without a colour paints black on a blockquote',
      (tester) async {
    const black = Color(0xFF000000);
    const indigo = Color(0xFF6366F1);
    final plain = await render(tester, '<blockquote>Quote</blockquote>');
    final plainBlack = await countPixels(tester, plain, black, tolerance: 10);
    final styled = await render(tester,
        '<blockquote style="border-left: 4px solid">Quote</blockquote>');
    expect(await countPixels(tester, plain, indigo), greaterThan(100));
    expect(await countPixels(tester, styled, indigo), 0);
    expect(await countPixels(tester, styled, black, tolerance: 10),
        greaterThan(plainBlack + 100));
  });

  testWidgets('a side border without a colour keeps the colour the page set',
      (tester) async {
    final image = await render(
        tester,
        '<div style="border: 2px solid #ff0000; border-top: 4px solid; '
        'padding: 8px">x</div>');
    expect(await countPixels(tester, image, red), greaterThan(200));
  });

  testWidgets('dashed leaves gaps a solid border does not', (tester) async {
    final solid = await countPixels(
        tester,
        await render(tester,
            '<div style="border: 6px solid #ff0000; padding: 8px">x</div>'),
        red);
    final dashed = await countPixels(
        tester,
        await render(tester,
            '<div style="border: 6px dashed #ff0000; padding: 8px">x</div>'),
        red);
    expect(dashed, lessThan(solid));
  });

  testWidgets('block background and rounded border', (tester) async {
    final image = await render(
        tester,
        '<div style="background-color: #00ff00; border: 2px solid #0000ff; '
        'border-radius: 12px; padding: 20px">Box</div>');
    expect(await countPixels(tester, image, const Color(0xFF00FF00)),
        greaterThan(2000));
    expect(await countPixels(tester, image, const Color(0xFF0000FF)),
        greaterThan(100));
  });

  testWidgets('inline background and border on a span', (tester) async {
    // Padding: the test font (Ahem) draws glyphs as solid em boxes, which
    // would hide a background drawn at exactly the glyph box.
    final image = await render(
        tester,
        '<p>Before <span style="background-color: #ffff00; padding: 6px; '
        'border: 3px solid #ff00ff">highlighted</span> after</p>');
    expect(await countPixels(tester, image, const Color(0xFFFFFF00)),
        greaterThan(100));
    expect(await countPixels(tester, image, const Color(0xFFFF00FF)),
        greaterThan(100));
  });

  // Transparent text: solid test-font glyphs would cover the line.
  const redLine = 'color: transparent; text-decoration-color: #ff0000';
  const decorated = {
    'a[href]': '<a href="https://example.com" style="$redLine">two words</a>',
    'u': '<u style="$redLine">two words</u>',
    's': '<s style="$redLine">two words</s>',
    'del': '<del style="$redLine">two words</del>',
    'span with text-decoration':
        '<span style="text-decoration: underline; $redLine">two words</span>',
  };
  for (final MapEntry(key: name, value: inline) in decorated.entries) {
    testWidgets('$name draws its decoration across the text inside it',
        (tester) async {
      final image =
          await render(tester, '<p style="font-size: 40px">$inline</p>');
      // "two words" is 360px wide; a 1px line across all of it is 360px.
      expect(await countPixels(tester, image, red), greaterThan(300));
    });
  }

  testWidgets('a link underline reaches nested elements that remove theirs',
      (tester) async {
    final image = await render(
        tester,
        '<p style="font-size: 40px">'
        '<a href="https://example.com" style="$redLine">'
        '<strong style="text-decoration: none">two words</strong></a></p>');
    expect(await countPixels(tester, image, red), greaterThan(300));
  });

  testWidgets('a link underline has the link colour', (tester) async {
    final image = await render(
        tester,
        '<p style="font-size: 40px">'
        '<a href="https://example.com" style="color: #ff0000">'
        '<span style="color: transparent">two words</span></a></p>');
    expect(await countPixels(tester, image, red), greaterThan(300));
  });

  const blockLine = 'font-size: 40px; text-decoration: underline; $redLine';
  const throughBlocks = {
    'a block inside a link':
        '<a href="https://example.com" style="font-size: 40px; $redLine">'
            '<div>two words</div></a>',
    'a paragraph inside a decorated div':
        '<div style="$blockLine"><p>two words</p></div>',
    'a block item of a decorated flex container':
        '<div style="display: flex; $blockLine"><div>two words</div></div>',
    'a block item of a decorated grid container':
        '<div style="display: grid; $blockLine"><div>two words</div></div>',
    'an inline-block item of a decorated flex container':
        '<div style="display: flex; $blockLine">'
            '<span style="display: inline-block">two words</span></div>',
    'an inline-block item of a decorated grid container':
        '<div style="display: grid; $blockLine">'
            '<span style="display: inline-block">two words</span></div>',
    'a floated item of a decorated flex container':
        '<div style="display: flex; $blockLine">'
            '<div style="float: left">two words</div></div>',
    'a table cell inside a decorated div': '<div style="$blockLine">'
        '<table><tr><td>two words</td></tr></table></div>',
    'a cell of a decorated table':
        '<table style="$blockLine"><tr><td>two words</td></tr></table>',
  };
  for (final MapEntry(key: name, value: html) in throughBlocks.entries) {
    testWidgets('the decoration reaches the text of $name', (tester) async {
      final image = await render(tester, html);
      expect(await countPixels(tester, image, red), greaterThan(300));
    });
  }

  const outOfLine = {
    'a float': 'float: left',
    'an inline-block': 'display: inline-block',
    'an absolutely positioned element': 'position: absolute',
    'a fixed-position element': 'position: fixed',
  };
  for (final MapEntry(key: name, value: style) in outOfLine.entries) {
    testWidgets('$name inside a decorated block does not get the line',
        (tester) async {
      final image = await render(
          tester,
          '<div style="$blockLine">'
          '<span style="$style; color: #0000ff">two words</span></div>');
      // Blue glyphs show the text is drawn; a line would show between words.
      expect(await countPixels(tester, image, const Color(0xFF0000FF)),
          greaterThan(1000));
      expect(await countPixels(tester, image, red), 0);
    });
  }

  testWidgets('a float inside a decorated block keeps its own line',
      (tester) async {
    final image = await render(
        tester,
        '<div style="$blockLine">'
        '<span style="float: left; text-decoration: underline; '
        'color: transparent; text-decoration-color: #0000ff">two words</span>'
        '</div>');
    expect(await countPixels(tester, image, const Color(0xFF0000FF)),
        greaterThan(300));
  });

  testWidgets('another viewer draws the same text without the line',
      (tester) async {
    // Text painters are cached across viewers by text and style.
    final decorated = await render(tester,
        '<p style="font-size: 40px"><u style="$redLine">two words</u></p>');
    expect(await countPixels(tester, decorated, red), greaterThan(300));
    await tester.pumpWidget(const SizedBox());
    final plain = await render(
        tester, '<p style="font-size: 40px; color: transparent">two words</p>');
    expect(await countPixels(tester, plain, red), 0);
  });

  testWidgets('another viewer draws its own line on the same text',
      (tester) async {
    final underlined = await render(tester,
        '<p style="font-size: 40px"><u style="$redLine">two words</u></p>');
    await tester.pumpWidget(const SizedBox());
    final struck = await render(tester,
        '<p style="font-size: 40px"><s style="$redLine">two words</s></p>');
    final underlineRows = await rowsWithColor(tester, underlined, red);
    final strikeRows = await rowsWithColor(tester, struck, red);
    expect(underlineRows, isNotEmpty);
    expect(strikeRows, isNotEmpty);
    expect(strikeRows.intersection(underlineRows), isEmpty);
  });

  testWidgets('another viewer draws the same line in its own colour',
      (tester) async {
    final redUnderline = await render(tester,
        '<p style="font-size: 40px"><u style="$redLine">two words</u></p>');
    expect(await countPixels(tester, redUnderline, red), greaterThan(300));
    await tester.pumpWidget(const SizedBox());
    final blueUnderline = await render(
        tester,
        '<p style="font-size: 40px"><u style="color: transparent; '
        'text-decoration-color: #0000ff">two words</u></p>');
    expect(await countPixels(tester, blueUnderline, const Color(0xFF0000FF)),
        greaterThan(300));
    expect(await countPixels(tester, blueUnderline, red), 0);
  });

  testWidgets('customCss can remove the link underline', (tester) async {
    const link = '<p style="font-size: 40px">'
        '<a href="https://example.com" style="$redLine">two words</a></p>';
    final underlined = await render(tester, link);
    expect(await countPixels(tester, underlined, red), greaterThan(300));
    final plain =
        await render(tester, link, customCss: 'a { text-decoration: none }');
    expect(await countPixels(tester, plain, red), 0);
  });

  testWidgets('debugShowHyperRenderBounds outlines line rows', (tester) async {
    const html = '<p>Debug bounds paint outlines</p>';
    final plain = await render(tester, html);
    final debug = await render(tester, html, debugBounds: true);
    // Line rows are outlined in 0x66007BFF. (Fragment outlines sit under
    // the solid test-font glyphs, so count the line colour.)
    const lineBlue = Color(0xFF007BFF);
    expect(await countPixels(tester, plain, lineBlue, tolerance: 10), 0);
    expect(await countPixels(tester, debug, lineBlue, tolerance: 10),
        greaterThan(300));
  });

  testWidgets('selection highlight is painted behind selected text',
      (tester) async {
    // Transparent text: solid test-font glyphs would cover the highlight.
    const html =
        '<p style="color: transparent">Select all of this text please</p>';
    final before = await render(tester, html);
    final after = await render(tester, html, before: (b) => b.selectAll());
    const green = Color(0xFF00FF00); // selectionColor passed to the viewer
    final c0 = await countPixels(tester, before, green, tolerance: 10);
    final c1 = await countPixels(tester, after, green, tolerance: 10);
    expect(c0, 0);
    expect(c1, greaterThan(1000));
  });

  testWidgets('a float with an unloaded image paints its placeholder',
      (tester) async {
    final image = await render(
        tester,
        '<img src="https://example.invalid/a.png" width="120" height="80" '
        'style="float: left"><p>Text flows beside the float.</p>');
    // The placeholder is a light-grey box; plain white would mean nothing
    // was drawn where the float sits.
    expect(
        await countPixels(tester, image, const Color(0xFFEEEEEE),
            tolerance: 18),
        greaterThan(500));
  });
}
