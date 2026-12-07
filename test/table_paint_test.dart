import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

const _defaultGrid = Color(0xFFE0E0E0);
const _cssGrid = Color(0xFF3355AA);
const _headerBackground = Color(0xFFFFCC00);

Future<void> _pumpTable(WidgetTester tester, String html, {String? css}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: HyperViewer(
        html: html,
        customCss: css,
        mode: HyperRenderMode.sync,
        selectable: false,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

/// Rects the table paints in [color], in global coordinates.
List<Rect> _paintedRects(WidgetTester tester, Color color) {
  final table = tester.renderObject<RenderBox>(find.byType(HyperTable));
  final canvas = TestRecordingCanvas();
  table.paint(
      TestRecordingPaintingContext(canvas), table.localToGlobal(Offset.zero));
  return [
    for (final call in canvas.invocations)
      if (call.invocation.memberName == #drawRect &&
          (call.invocation.positionalArguments[1] as Paint).color.toARGB32() ==
              color.toARGB32())
        call.invocation.positionalArguments[0] as Rect,
  ];
}

Rect _textRect(WidgetTester tester, String text) =>
    tester.getRect(find.text(text, findRichText: true));

void main() {
  group('table grid colour', () {
    const table = '<table><tr><th>Head</th></tr><tr><td>Cell</td></tr></table>';

    testWidgets('uses the border-color of the cells', (tester) async {
      await _pumpTable(tester, table, css: 'th, td { border-color: #3355AA; }');

      expect(_paintedRects(tester, _cssGrid), isNotEmpty);
      expect(_paintedRects(tester, _defaultGrid), isEmpty);
    });

    testWidgets('uses the border-color of the table', (tester) async {
      await _pumpTable(tester, table,
          css: 'table { border: 1px solid #3355AA; }');

      expect(_paintedRects(tester, _cssGrid), isNotEmpty);
      expect(_paintedRects(tester, _defaultGrid), isEmpty);
    });

    testWidgets('keeps the default colour without border CSS', (tester) async {
      await _pumpTable(tester, table);

      expect(_paintedRects(tester, _defaultGrid), isNotEmpty);
    });

    testWidgets('keeps the default colour when cell borders are none',
        (tester) async {
      await _pumpTable(tester, table, css: 'td { border: none; }');

      expect(_paintedRects(tester, _defaultGrid), isNotEmpty);
    });

    testWidgets('keeps the default colour when a header drops one border',
        (tester) async {
      await _pumpTable(tester, table, css: 'th { border-bottom: none; }');

      expect(_paintedRects(tester, _defaultGrid), isNotEmpty);
    });

    testWidgets('keeps the default colour when a cell border is zero wide',
        (tester) async {
      await _pumpTable(tester, table, css: 'td { border-top: 0; }');

      expect(_paintedRects(tester, _defaultGrid), isNotEmpty);
    });

    testWidgets('keeps the default colour when the border has no colour',
        (tester) async {
      await _pumpTable(tester, table, css: 'td { border: 1px solid; }');

      expect(_paintedRects(tester, _defaultGrid), isNotEmpty);
    });

    testWidgets('keeps the cell colour after a side border without colour',
        (tester) async {
      await _pumpTable(tester, table,
          css: 'td { border: 1px solid #3355AA; border-top: none; }');

      expect(_paintedRects(tester, _cssGrid), isNotEmpty);
      expect(_paintedRects(tester, _defaultGrid), isEmpty);
    });

    testWidgets('keeps the cell colour when the left border is none',
        (tester) async {
      await _pumpTable(tester, table,
          css: 'td { border: 1px solid #3355AA; border-left: none; }');

      expect(_paintedRects(tester, _cssGrid), isNotEmpty);
      expect(_paintedRects(tester, _defaultGrid), isEmpty);
    });

    testWidgets('keeps the cell colour when only horizontal borders remain',
        (tester) async {
      await _pumpTable(tester, table,
          css: 'td { border: 1px solid #3355AA; '
              'border-left: none; border-right: none; }');

      expect(_paintedRects(tester, _cssGrid), isNotEmpty);
      expect(_paintedRects(tester, _defaultGrid), isEmpty);
    });

    testWidgets('keeps the default colour when the border style is none',
        (tester) async {
      await _pumpTable(tester, table,
          css: 'td { border-style: none; border-color: #3355AA; }');

      expect(_paintedRects(tester, _defaultGrid), isNotEmpty);
      expect(_paintedRects(tester, _cssGrid), isEmpty);
    });

    testWidgets('keeps the default colour when the border shorthand is none',
        (tester) async {
      await _pumpTable(tester, table, css: 'td { border: 1px none #3355AA; }');

      expect(_paintedRects(tester, _defaultGrid), isNotEmpty);
      expect(_paintedRects(tester, _cssGrid), isEmpty);
    });

    testWidgets('uses an rgb() border colour written with spaces',
        (tester) async {
      await _pumpTable(tester, table,
          css: 'td { border: 1px solid rgb(51, 85, 170); }');

      expect(_paintedRects(tester, _cssGrid), isNotEmpty);
      expect(_paintedRects(tester, _defaultGrid), isEmpty);
    });
  });

  group('collapsed table grid', () {
    testWidgets('draws no line through a cell that spans two columns',
        (tester) async {
      await _pumpTable(
          tester,
          '<table>'
          '<tr><td>A</td><td>B</td></tr>'
          '<tr><td colspan="2">spans both columns</td></tr>'
          '</table>');

      final cell = _textRect(tester, 'spans both columns');
      final lines = _paintedRects(tester, _defaultGrid);

      expect(lines, isNotEmpty);
      expect(lines.where((line) => line.overlaps(cell)), isEmpty);
    });

    testWidgets('draws no line through a cell that spans two rows',
        (tester) async {
      await _pumpTable(
          tester,
          '<table>'
          '<tr><td rowspan="2">one<br>two<br>three<br>four</td><td>A</td></tr>'
          '<tr><td>B</td></tr>'
          '</table>');

      final cell = _textRect(tester, 'one\ntwo\nthree\nfour');
      final lines = _paintedRects(tester, _defaultGrid);

      expect(lines, isNotEmpty);
      expect(lines.where((line) => line.overlaps(cell)), isEmpty);
    });
  });

  group('table cell background', () {
    testWidgets('fills the width of the column', (tester) async {
      await _pumpTable(
          tester,
          '<table>'
          '<tr><th style="background-color: #FFCC00">A</th></tr>'
          '<tr><td>a much longer cell</td></tr>'
          '</table>');

      final background = _paintedRects(tester, _headerBackground).single;
      final below = _textRect(tester, 'a much longer cell');

      expect(background.left, lessThanOrEqualTo(below.left));
      expect(background.right, greaterThanOrEqualTo(below.right));
    });

    testWidgets('fills the height of the row', (tester) async {
      await _pumpTable(
          tester,
          '<table><tr>'
          '<th style="background-color: #FFCC00">A</th>'
          '<td>one<br>two<br>three</td>'
          '</tr></table>');

      final background = _paintedRects(tester, _headerBackground).single;
      final beside = _textRect(tester, 'one\ntwo\nthree');

      expect(background.top, lessThanOrEqualTo(beside.top));
      expect(background.bottom, greaterThanOrEqualTo(beside.bottom));
    });
  });
}
