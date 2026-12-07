import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

const _containers = {
  'flex': 'display: flex',
  'grid': 'display: grid; grid-template-columns: 1fr',
};

String _card(String containerStyle) => '<div style="$containerStyle">'
    '<div>'
    '<h3>Title</h3>'
    '<p>Read <a href="https://example.com/more">more</a> here</p>'
    '</div>'
    '</div>';

Future<List<String>> _pumpCard(WidgetTester tester, String style) async {
  final taps = <String>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: HyperViewer(
        html: _card(style),
        mode: HyperRenderMode.sync,
        selectable: false,
        onLinkTap: taps.add,
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return taps;
}

void main() {
  for (final MapEntry(key: name, value: style) in _containers.entries) {
    group('inline content of a $name item', () {
      testWidgets('lays out as one paragraph', (tester) async {
        await _pumpCard(tester, style);

        expect(find.text('Read more here', findRichText: true), findsOneWidget);
      });

      testWidgets('calls onLinkTap when a link is tapped', (tester) async {
        final taps = await _pumpCard(tester, style);

        await tester.tapOnText(find.textRange.ofSubstring('more'));

        expect(taps, ['https://example.com/more']);
      });

      testWidgets('underlines link text', (tester) async {
        await _pumpCard(tester, style);

        final paragraph = tester
            .widget<RichText>(find.text('Read more here', findRichText: true));
        final decorations = <String, TextDecoration?>{};
        paragraph.text.visitChildren((span) {
          if (span is TextSpan && span.text != null) {
            decorations[span.text!] = span.style?.decoration;
          }
          return true;
        });

        expect(decorations['more'], TextDecoration.underline);
        expect(decorations['Read '], isNot(TextDecoration.underline));
        expect(decorations[' here'], isNot(TextDecoration.underline));
      });

      testWidgets('exposes links and headings to screen readers',
          (tester) async {
        final semantics = tester.ensureSemantics();
        final taps = await _pumpCard(tester, style);

        expect(
          tester.getSemantics(find.text('Title', findRichText: true)),
          isSemantics(label: 'Title', isHeader: true),
        );
        final link = find.semantics.byLabel('more');
        expect(
          link.evaluate().single,
          isSemantics(isLink: true, hasTapAction: true),
        );
        tester.semantics.tap(link);
        expect(taps, ['https://example.com/more']);

        semantics.dispose();
      });

      testWidgets('keeps an image inside a link and makes it tappable',
          (tester) async {
        final taps = <String>[];
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: HyperViewer(
              html: '<div style="$style"><div>'
                  '<a href="https://example.com/card">'
                  '<img src="https://example.com/a.png"> Open</a>'
                  '</div></div>',
              mode: HyperRenderMode.sync,
              selectable: false,
              onLinkTap: taps.add,
              widgetBuilder: (node) =>
                  node is AtomicNode && node.tagName == 'img'
                      ? const SizedBox(
                          key: Key('card-image'), width: 40, height: 40)
                      : null,
            ),
          ),
        ));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('card-image')), findsOneWidget);

        await tester.tap(find.byKey(const Key('card-image')));
        expect(taps, ['https://example.com/card']);

        await tester.tapOnText(find.textRange.ofSubstring('Open'));
        expect(taps, hasLength(2));
      });

      testWidgets('an image outside a link is not tappable', (tester) async {
        final taps = <String>[];
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: HyperViewer(
              html: '<div style="$style"><div>'
                  '<span><img src="https://example.com/a.png"> Plain</span>'
                  '</div></div>',
              mode: HyperRenderMode.sync,
              selectable: false,
              onLinkTap: taps.add,
              widgetBuilder: (node) =>
                  node is AtomicNode && node.tagName == 'img'
                      ? const SizedBox(
                          key: Key('card-image'), width: 40, height: 40)
                      : null,
            ),
          ),
        ));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('card-image')), findsOneWidget);
        await tester.tap(find.byKey(const Key('card-image')),
            warnIfMissed: false);
        expect(taps, isEmpty);
      });
    });
  }
}
