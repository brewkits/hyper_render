import 'package:flutter/material.dart';
import 'package:hyper_render/hyper_render.dart';

import 'demo_colors.dart';

// Flex / Grid content cards
//
// Content cards are often laid out with `display: flex` or `display: grid`.
// This demo shows that the text and images inside those items behave like the
// rest of the document:
//   * text and inline children flow as one paragraph (no line per element),
//   * links are tappable and reach `onLinkTap`,
//   * `widgetBuilder` is asked for images inside flex/grid items and for SVG
//     sources, so an app can route every image through its own cache.
//
// The images are replaced by `widgetBuilder` with local widgets, so the demo
// needs no network.

class FlexGridContentDemo extends StatefulWidget {
  const FlexGridContentDemo({super.key});

  @override
  State<FlexGridContentDemo> createState() => _FlexGridContentDemoState();
}

class _FlexGridContentDemoState extends State<FlexGridContentDemo> {
  final _log = <String>[];
  final _builderSeen = <String>[];

  static const _card =
      'padding:12px;background:#f1f5f9;border:1px solid #cbd5e1;'
      'border-radius:8px;color:#1e293b;';

  static const _flexCard = '''
<div style="display:flex;gap:12px;$_card">
  <div>
    <h3 style="margin:0 0 6px 0">Release notes</h3>
    <p style="margin:0">Read the <a href="https://example.com/changelog">full changelog</a>
      or jump to the <a href="https://example.com/migration">migration guide</a> for details.</p>
  </div>
</div>''';

  static const _linkedImageCard = '''
<div style="display:flex;gap:12px;$_card">
  <div>
    <a href="https://example.com/article">
      <img src="https://example.com/cover.png" width="96" height="64">
      Open the article
    </a>
  </div>
</div>''';

  static const _gridCard = '''
<div style="display:grid;grid-template-columns:1fr 1fr;gap:12px">
  <div style="$_card">
    <h3 style="margin:0 0 6px 0">Docs</h3>
    <p style="margin:0">Start with the <a href="https://example.com/docs">guide</a>.</p>
  </div>
  <div style="$_card">
    <h3 style="margin:0 0 6px 0">Issues</h3>
    <p style="margin:0">Report a bug on <a href="https://example.com/issues">GitHub</a>.</p>
  </div>
</div>''';

  static const _svgCard = '''
<div style="display:flex;gap:12px;$_card">
  <div>
    <img src="https://example.com/icon.svg" width="48" height="48">
    <p style="margin:6px 0 0 0">An SVG source and a PNG source in a flex item.</p>
    <img src="https://example.com/photo.png" width="96" height="48">
  </div>
</div>''';

  Widget? _widgetBuilder(UDTNode node) {
    if (node is! AtomicNode || node.tagName != 'img') return null;
    final src = node.src ?? '';
    final isSvg = src.toLowerCase().endsWith('.svg');
    final label = isSvg ? 'svg → builder' : 'img → builder';
    if (!_builderSeen.contains(src)) {
      // Record after the frame so the list updates without rebuilding mid-layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_builderSeen.contains(src)) {
          setState(() => _builderSeen.add(src));
        }
      });
    }
    return Container(
      width: node.intrinsicWidth ?? 96,
      height: node.intrinsicHeight ?? 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isSvg ? const Color(0xFFFDE68A) : const Color(0xFFBFDBFE),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, color: Color(0xFF1E293B)),
        textAlign: TextAlign.center,
      ),
    );
  }

  void _onLinkTap(String url) => setState(() => _log.insert(0, url));

  Widget _viewer(String title, String note, String html) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(note, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            HyperViewer(
              html: html,
              mode: HyperRenderMode.sync,
              selectable: false,
              onLinkTap: _onLinkTap,
              widgetBuilder: _widgetBuilder,
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Scaffold(
      appBar: buildDemoAppBar(
        context,
        title: 'Flex & Grid Content',
        accent: DemoColors.secondary,
      ),
      body: Column(
        children: [
          // Pinned so a tap or an image handed to widgetBuilder is visible
          // without scrolling.
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'onLinkTap: ${_log.isEmpty ? 'tap a link' : _log.first}',
                      key: const Key('link-log'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: small,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'widgetBuilder images: ${_builderSeen.length}',
                    key: const Key('builder-log'),
                    style: small,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _viewer(
                  'Text and links in a flex item',
                  'One paragraph, links tappable. Screen readers announce the '
                      'heading and the links.',
                  _flexCard,
                ),
                _viewer(
                  'Image inside a link',
                  'The image stays inside the link and taps like the text.',
                  _linkedImageCard,
                ),
                _viewer(
                  'Grid items',
                  'Each grid item lays out its text as one paragraph.',
                  _gridCard,
                ),
                _viewer(
                  'widgetBuilder sees SVG and flex images',
                  'Both images below are handed to widgetBuilder, which here '
                      'replaces them with local widgets.',
                  _svgCard,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
