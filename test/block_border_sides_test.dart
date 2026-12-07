// Top, right and bottom borders of a canvas block, measured through painted
// pixels. The test font has 16px square glyphs, so "AAA" covers x 0–47 of the
// first 16px line and hides any border drawn underneath it.

import 'package:flutter_test/flutter_test.dart';

import 'support/geometry_probe.dart';

/// The built-in `hr` border color, #DDDDDD.
bool _isRuleGrey(int r, int g, int b) => r == 0xDD && g == 0xDD && b == 0xDD;

bool _isBlack(int r, int g, int b) => r == 0 && g == 0 && b == 0;

void main() {
  group('<hr>', () {
    testWidgets('the default rule paints a 1px line', (tester) async {
      await pumpHtml(tester, '<p>A</p><hr><p>B</p>');
      final rule = (await capture(tester)).extent(_isRuleGrey);
      // "A" sits at y 16–31; the 16px margins collapse to one gap before it.
      expect(rule, isNotNull);
      expect(rule!.top, 48);
      expect(rule.height, 1);
      expect(rule.left, 0);
      expect(rule.right, 399);
    });

    testWidgets('border:0;border-top paints the top border', (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><hr style="border:0;border-top:1px solid $probeRed"><p>B</p>',
      );
      final red = (await capture(tester)).extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 48);
      expect(red.height, 1);
      expect(red.width, 400);
    });

    testWidgets('border:none;border-top paints the top border', (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><hr style="border:none;border-top:1px solid $probeRed">'
        '<p>B</p>',
      );
      final red = (await capture(tester)).extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 48);
      expect(red.height, 1);
      expect(red.width, 400);
    });

    testWidgets('border-style:none after border-top paints no rule',
        (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><hr style="border-top:1px solid $probeRed;border-style:none">'
        '<p>B</p>',
      );
      expect((await capture(tester)).extent(isRed), isNull);
    });

    testWidgets('margin moves the rule', (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><hr style="margin:40px 0;border:0;'
        'border-top:1px solid $probeRed"><p>B</p>',
      );
      expect((await capture(tester)).extent(isRed)?.top, 72);
    });

    testWidgets('painting the rule does not move the text', (tester) async {
      await pumpHtml(tester, '<p>A</p><hr style="border:0"><p>B</p>');
      final plain = fragmentTopLeft(tester, 'B');
      await pumpHtml(tester, '<p>A</p><hr><p>B</p>');
      expect(fragmentTopLeft(tester, 'B'), plain);
    });
  });

  group('one side of a block', () {
    testWidgets('border-top paints along the top edge', (tester) async {
      await pumpHtml(
          tester,
          '<div style="border-top:2px solid $probeRed">AAA'
          '</div>');
      final red = (await capture(tester)).extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 0);
      expect(red.bottom, 1);
      expect(red.left, 48);
      expect(red.right, 399);
    });

    testWidgets('border:none;border-top paints along the top edge',
        (tester) async {
      await pumpHtml(
        tester,
        '<div style="border:none;border-top:2px solid $probeRed">AAA</div>',
      );
      final red = (await capture(tester)).extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 0);
      expect(red.bottom, 1);
      expect(red.left, 48);
      expect(red.right, 399);
    });

    testWidgets('border-bottom paints along the bottom edge', (tester) async {
      await pumpHtml(
        tester,
        '<div style="border-bottom:2px solid $probeRed;padding-bottom:4px">AAA'
        '</div>',
      );
      final red = (await capture(tester)).extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 18);
      expect(red.bottom, 19);
      expect(red.left, 0);
      expect(red.right, 399);
    });

    testWidgets('border-right paints along the right edge', (tester) async {
      await pumpHtml(
          tester, '<div style="border-right:2px solid $probeRed">AAA</div>');
      final red = (await capture(tester)).extent(isRed);
      expect(red, isNotNull);
      expect(red!.left, 398);
      expect(red.right, 399);
      expect(red.top, 0);
      expect(red.bottom, 15);
    });

    testWidgets('a side border paints next to a background', (tester) async {
      await pumpHtml(
        tester,
        '<div style="background:rgb(0,0,255);border-top:2px solid $probeRed;'
        'padding-top:4px">AAA</div>',
      );
      final pixels = await capture(tester);
      final red = pixels.extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 0);
      expect(red.bottom, 1);
      expect(pixels.extent(isBlue)?.top, 2);
    });

    testWidgets('a flex container draws its top border once', (tester) async {
      await pumpHtml(
        tester,
        '<div style="display:flex;margin-top:20px;'
        'border-top:2px solid $probeRed"><div>A</div></div>',
      );
      expect((await capture(tester)).extent(isRed)?.height, 2);
    });

    testWidgets('a grid container paints its top border', (tester) async {
      await pumpHtml(
        tester,
        '<div style="display:grid;margin-top:20px;'
        'border-top:2px solid $probeRed"><div>A</div></div>',
      );
      final red = (await capture(tester)).extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 20);
      expect(red.height, 2);
    });

    testWidgets('border-left:none keeps the border-top color', (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><div style="border-top:2px solid $probeRed;border-left:none">'
        'AAA</div>',
      );
      final pixels = await capture(tester);
      expect(pixels.extent(_isBlack), isNull);
      final red = pixels.extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 48);
      expect(red.height, 2);
      expect(red.right, 399);
    });

    testWidgets('border-left:0 keeps the border color', (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><div style="border:2px solid $probeRed;border-left:0">AAA'
        '</div>',
      );
      final pixels = await capture(tester);
      expect(pixels.extent(_isBlack), isNull);
      final red = pixels.extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 48);
      expect(red.right, 399);
    });

    testWidgets('border-bottom:none keeps the border-top color',
        (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><div style="border-top:2px solid $probeRed;'
        'border-bottom:none">AAA</div>',
      );
      final pixels = await capture(tester);
      expect(pixels.extent(_isBlack), isNull);
      final red = pixels.extent(isRed);
      expect(red, isNotNull);
      expect(red!.top, 48);
      expect(red.height, 2);
      expect(red.right, 399);
    });

    testWidgets('a hidden border-top paints nothing', (tester) async {
      await pumpHtml(
        tester,
        '<p>A</p><div style="border-top:2px hidden $probeRed">AAA</div>',
      );
      final pixels = await capture(tester);
      expect(pixels.extent(isRed), isNull);
      expect(pixels.extent(_isBlack), isNull);
    });
  });
}
