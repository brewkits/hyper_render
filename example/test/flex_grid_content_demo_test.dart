import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example/flex_grid_content_demo.dart';

void main() {
  testWidgets('links in flex and grid items reach onLinkTap', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FlexGridContentDemo()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tapOnText(find.textRange.ofSubstring('full changelog'));
    await tester.pump();

    expect(
      tester.widget<Text>(find.byKey(const Key('link-log'))).data,
      contains('https://example.com/changelog'),
    );

    await tester.scrollUntilVisible(find.text('Grid items'), 300,
        scrollable: find.byType(Scrollable).first);
    // The title is visible; bring the cards below it on screen too.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pump();
    await tester.tapOnText(find.textRange.ofSubstring('GitHub'));
    await tester.pump();

    expect(
      tester.widget<Text>(find.byKey(const Key('link-log'))).data,
      contains('https://example.com/issues'),
    );
  });

  testWidgets('widgetBuilder sees flex images and SVG sources', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FlexGridContentDemo()));
    await tester.pump(const Duration(milliseconds: 100));
    // Both flex images and the SVG source are only built once scrolled to,
    // so scroll to the last card and count what widgetBuilder saw.
    await tester.scrollUntilVisible(
        find.text('widgetBuilder sees SVG and flex images'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 100));

    // cover.png (linked image), icon.svg and photo.png
    expect(find.text('svg → builder'), findsOneWidget);
    expect(find.text('img → builder'), findsWidgets);
    expect(
      tester.widget<Text>(find.byKey(const Key('builder-log'))).data,
      contains('images: 3'),
    );
  });
}
