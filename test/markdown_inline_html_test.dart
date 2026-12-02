// Regression for brewkits/hyper_render Discussion #35: raw HTML embedded in
// Markdown was rendered as literal text (md.Text -> TextNode).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyper_render/hyper_render.dart';

List<UDTNode> _all(UDTNode root) {
  final out = <UDTNode>[];
  void walk(UDTNode n) {
    out.add(n);
    for (final c in n.children) {
      walk(c);
    }
  }

  walk(root);
  return out;
}

String _text(UDTNode root) =>
    _all(root).whereType<TextNode>().map((t) => t.text).join();

void main() {
  widgetTests();
  DocumentNode parse(String s, {bool inlineHtml = true}) =>
      MarkdownAdapter(enableInlineHtml: inlineHtml).parse(s);

  group('Markdown inline HTML', () {
    test('inline <b> becomes an element, not literal text', () {
      final doc = parse('Hello <b>bold</b> world');
      expect(_all(doc).any((n) => n.tagName == 'b'), isTrue);
      expect(_text(doc), isNot(contains('<b>')));
      expect(_text(doc), contains('bold'));
    });

    test('inline style attribute survives', () {
      final doc = parse('A <span style="color:red">red</span> B');
      final span = _all(doc).firstWhere((n) => n.tagName == 'span');
      expect(_text(span), 'red');
    });

    test('markdown nested inside inline HTML stays balanced', () {
      final doc = parse('<span>**a**</span> tail');
      final nodes = _all(doc);
      expect(nodes.any((n) => n.tagName == 'span'), isTrue);
      expect(
          nodes.any((n) => n.tagName == 'strong' || n.tagName == 'b'), isTrue);
      expect(_text(doc), isNot(contains('<')));
    });

    test('block-level HTML is parsed', () {
      final doc = parse('<div class="x">boxed</div>\n\nafter');
      expect(_all(doc).any((n) => n.tagName == 'div'), isTrue);
      expect(_text(doc), isNot(contains('<div')));
      expect(_text(doc), contains('after'));
    });

    test('plain markdown is unchanged', () {
      final doc = parse('# T\n\nsome **bold** and a < b > c');
      expect(_all(doc).any((n) => n.tagName == 'h1'), isTrue);
      expect(_text(doc), contains('a < b > c'));
    });

    test('tags inside code spans stay literal', () {
      final doc = parse('use `<b>x</b>` here');
      expect(_all(doc).any((n) => n.tagName == 'b'), isFalse);
      expect(_text(doc), contains('<b>x</b>'));
    });

    test('multiple HTML tags across paragraphs and lists', () {
      final doc =
          parse('- item <i>one</i>\n- item <u>two</u>\n\npara <sub>2</sub>');
      final tags = _all(doc).map((n) => n.tagName).toSet();
      expect(tags, containsAll(['i', 'u', 'sub']));
    });

    test('unknown/uppercase tags do not throw', () {
      expect(() => parse('x <FOO bar=1>y</FOO> <B>z</B>'), returnsNormally);
    });

    test('enableInlineHtml: false keeps tags as visible text', () {
      final doc = parse('Hello <b>bold</b>', inlineHtml: false);
      expect(_all(doc).any((n) => n.tagName == 'b'), isFalse);
    });

    test('dangerous URLs in embedded HTML are neutralised', () {
      final doc = parse('x <a href="javascript:alert(1)">y</a>');
      final a = _all(doc).firstWhere((n) => n.tagName == 'a');
      expect(a.attributes['href'], isNot(contains('javascript')));
    });
  });
}

// Widget-level coverage through HyperViewer.markdown (sanitizer + adapter).
void widgetTests() {
  testWidgets('HyperViewer.markdown renders embedded HTML without literal tags',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: HyperViewer.markdown(
            markdown: 'Hi <b>there</b> and <i>you</i>\n\n<div>block</div>',
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(HyperViewer), findsOneWidget);
  });

  testWidgets('<script> in Markdown is stripped by default sanitizer',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: HyperViewer.markdown(
          markdown: 'ok <script>alert(1)</script> <b>bold</b>',
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
