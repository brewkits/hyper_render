// `package:flutter/material.dart` is deprecated from Flutter 3.47 (moved to
// `material_ui`), but this package supports Flutter >=3.10 where that package
// does not exist, so the import must stay.
// ignore_for_file: deprecated_member_use

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/animation_controller.dart';
import '../core/hyper_render_config.dart';
import '../core/image_provider.dart';
import '../core/lazy_image_queue.dart';
import '../core/render_formula.dart';
import '../core/render_hyper_box.dart';
import '../core/render_media.dart';
import '../core/render_table.dart';
import '../interfaces/code_highlighter.dart';
import '../interfaces/image_clipboard.dart';
import '../interfaces/node_plugin.dart';
import '../model/computed_style.dart';
import '../util/html_whitespace.dart';
import '../model/node.dart';
import 'code_block_widget.dart';
import 'css_border.dart';
import 'error_boundary_widget.dart';
import 'flex_container_widget.dart';
import 'grid_container_widget.dart';
import 'hyper_details_widget.dart';

/// Image action types for context menu
enum ImageAction {
  /// Copy image URL to clipboard
  copyUrl,

  /// Copy image data (requires ImageClipboardHandler)
  copyImage,

  /// Save image to device (requires ImageClipboardHandler)
  saveImage,

  /// Share image (requires ImageClipboardHandler)
  shareImage,
}

/// Callback for custom image action handling
/// Return true if the action was handled, false to use default behavior
typedef ImageActionCallback = Future<bool> Function(
  ImageAction action,
  String imageUrl,
  BuildContext context,
);

/// HyperRenderWidget - MultiChildRenderObjectWidget for custom HTML rendering
///
/// This widget uses the custom RenderHyperBox for layout and painting,
/// enabling advanced features like:
/// - Float layout (text wrap around images)
/// - Margin collapsing
/// - Custom inline background/border
/// - CJK line-breaking (Kinsoku)
/// - Text selection with drag support
/// - Async image loading
///
/// ## Basic Usage
/// ```dart
/// HyperRenderWidget(
///   document: documentNode,
///   baseStyle: TextStyle(fontSize: 16),
///   onLinkTap: (url) => launchUrl(Uri.parse(url)),
/// )
/// ```
///
/// ## With Selection
/// ```dart
/// HyperRenderWidget(
///   document: documentNode,
///   selectable: true, // Enable text selection
/// )
/// ```
///
class HyperRenderWidget extends MultiChildRenderObjectWidget {
  /// The parsed document tree to render
  final DocumentNode document;

  /// Base text style for the content
  final TextStyle baseStyle;

  /// Callback when a link is tapped
  final HyperLinkTapCallback? onLinkTap;

  /// Custom widget builder for embedded content (images, videos, etc.)
  final HyperWidgetBuilder? widgetBuilder;

  /// Custom image loader for loading images
  /// If not provided, uses the default NetworkImage-based loader
  final HyperImageLoader? imageLoader;

  /// Whether text selection is enabled
  final bool selectable;

  /// Text direction for layout
  final TextDirection textDirection;

  /// Color for text selection highlight
  final Color? selectionColor;

  /// Callback when selection changes (e.g., to show context menu)
  final VoidCallback? onSelectionChanged;

  /// Draw debug bounds around each fragment and line row.
  /// See [RenderHyperBox.debugShowBounds].
  final bool debugShowBounds;

  /// When false, `backdrop-filter` and CSS `filter` effects skip
  /// `canvas.saveLayer`. Disable on low-end devices to avoid rasterization
  /// overhead from complex compositing layers.
  /// See [RenderHyperBox.enableComplexFilters].
  final bool enableComplexFilters;

  /// When true, suppresses the top margin of the first block element.
  /// Set to `true` for all virtualized sections except the first so that
  /// CSS margin collapsing works correctly across section boundaries.
  /// See [RenderHyperBox.suppressFirstBlockMarginTop].
  final bool suppressFirstBlockMarginTop;

  /// Called after each layout pass with anchor id→yOffset map and heading list.
  /// Used by [HyperViewerController] to power [scrollToId] and TOC generation.
  final void Function(
    Map<String, double> offsets,
    List<({int level, String text, String? cssId, double yOffset})> headings,
  )? onAnchorLayout;

  /// Called after each layout pass with floats that overhang the section bottom.
  /// Pass the list to the next section's [initialFloats] for cross-chunk float
  /// continuity.  Receives an empty list when no floats dangle.
  final void Function(List<FloatCarryover> carryovers)? onFloatCarryover;

  /// Engine configuration — tunable cache sizes and concurrency.
  /// See [HyperRenderConfig] for all options and defaults.
  final HyperRenderConfig config;

  /// Floats inherited from the previous virtualized section.
  ///
  /// When non-empty, the render object seeds its left/right float lists from
  /// these carryovers before processing fragments, so text wraps correctly
  /// alongside a float element that began in the preceding chunk.
  ///
  /// Obtain the value for section N from [RenderHyperBox.danglingFloats] after
  /// section N-1 has completed layout, and pass it here for section N.
  final List<FloatCarryover> initialFloats;

  /// Custom plugin registry for overriding the rendering of specific HTML tags.
  ///
  /// Plugins are checked **before** any built-in rendering logic, so they can
  /// intercept built-in tags (e.g. replace `<table>` with a custom widget) or
  /// handle custom/unknown tags (e.g. `<math>`, `<figure>`, `<badge>`).
  ///
  /// See [HyperNodePlugin] for the block vs inline distinction.
  final HyperPluginRegistry? pluginRegistry;

  /// Called synchronously with the [RenderHyperBox] right after it is created
  /// or updated. Allows the parent to keep a registry of section render boxes
  /// for cross-section communication (e.g. synchronous float-carryover propagation
  /// from section N to section N+1 within the same layout pass — avoids the
  /// 1-frame flash that an `addPostFrameCallback` + `setState` round-trip causes).
  final void Function(RenderHyperBox box)? onRenderBoxReady;

  /// Overrides the system accessibility text scaling applied to all rendered
  /// text (WCAG 2.1 AA §1.4.4). When `null` (the default), the scaler is read
  /// from `MediaQuery.textScalerOf(context)` so content honours the device's
  /// "large text" setting the same way Flutter's own `Text` does. Pass
  /// [TextScaler.noScaling] to opt a specific viewer out of system scaling.
  final TextScaler? textScaler;

  /// Creates a HyperRenderWidget
  ///
  /// The [document] parameter is required and contains the parsed UDT tree.
  /// Use [HtmlAdapter], [DeltaAdapter], or [MarkdownAdapter] to parse content.
  HyperRenderWidget({
    super.key,
    required this.document,
    this.baseStyle = const TextStyle(fontSize: 16, color: Color(0xFF1F2937)),
    this.onLinkTap,
    this.widgetBuilder,
    this.imageLoader,
    this.selectable = true,
    this.textDirection = TextDirection.ltr,
    this.selectionColor,
    this.onSelectionChanged,
    this.debugShowBounds = false,
    this.enableComplexFilters = true,
    this.suppressFirstBlockMarginTop = false,
    this.onAnchorLayout,
    this.onFloatCarryover,
    this.config = HyperRenderConfig.defaults,
    this.initialFloats = const [],
    this.pluginRegistry,
    this.onRenderBoxReady,
    this.textScaler,
  }) : super(
            children: _buildChildren(document, widgetBuilder,
                selectable: selectable,
                onLinkTap: onLinkTap,
                imageLoader: imageLoader,
                codeHighlighter: config.codeHighlighter,
                keyframeRegistry: config.keyframeRegistry,
                pluginRegistry: pluginRegistry,
                rtl: textDirection == TextDirection.rtl));

  /// Build child widgets for atomic elements (images, tables, etc.)
  static List<Widget> _buildChildren(
    DocumentNode document,
    HyperWidgetBuilder? widgetBuilder, {
    bool selectable = true,
    void Function(String)? onLinkTap,
    HyperImageLoader? imageLoader,
    CodeHighlighter? codeHighlighter,
    Map<String, HyperKeyframes> keyframeRegistry = const {},
    HyperPluginRegistry? pluginRegistry,
    bool rtl = false,
  }) {
    final children = <Widget>[];
    _collectAtomicChildren(document, children, widgetBuilder,
        selectable: selectable,
        onLinkTap: onLinkTap,
        imageLoader: imageLoader,
        codeHighlighter: codeHighlighter,
        keyframeRegistry: keyframeRegistry,
        pluginRegistry: pluginRegistry,
        rtl: rtl);
    return children;
  }

  static void _collectAtomicChildren(
    UDTNode node,
    List<Widget> children,
    HyperWidgetBuilder? widgetBuilder, {
    bool selectable = true,
    void Function(String)? onLinkTap,
    HyperImageLoader? imageLoader,
    CodeHighlighter? codeHighlighter,
    Map<String, HyperKeyframes> keyframeRegistry = const {},
    HyperPluginRegistry? pluginRegistry,
    bool rtl = false,
  }) {
    Widget? childWidget;

    // Plugin registry check: highest priority, fires before all built-in logic.
    // Covers both block-tier (full-width) and inline-tier (flows with text) plugins.
    if (pluginRegistry != null && pluginRegistry.hasPlugin(node.tagName)) {
      final plugin = pluginRegistry.pluginFor(node.tagName)!;
      const baseStyle = TextStyle(fontSize: 16, color: Color(0xFF1F2937));
      const ctx = HyperPluginBuildContext(baseStyle: baseStyle);
      childWidget = plugin.buildWidget(node, ctx);
      if (childWidget != null) {
        children.add(_HyperChildWidget(
            node: node,
            child: _maybeAnimate(node, childWidget, keyframeRegistry)));
        return; // Plugin owns this node — do not recurse into children.
      }
      // Plugin returned null → fall through to built-in rendering.
    }

    // Is it a flex container?
    if (node.style.display == DisplayType.flex) {
      childWidget = widgetBuilder?.call(node);
      childWidget ??= _buildFlexContainerWidget(node, widgetBuilder,
          selectable: selectable,
          onLinkTap: onLinkTap,
          imageLoader: imageLoader,
          rtl: rtl);
      if (childWidget != null) {
        children.add(_HyperChildWidget(
            node: node,
            child: _maybeAnimate(node, childWidget, keyframeRegistry)));
      }
      // Don't recurse into flex children - they're handled by flex container
      return;
    }
    // Is it a grid container?
    if (node.style.display == DisplayType.grid) {
      childWidget = widgetBuilder?.call(node);
      childWidget ??= _buildGridContainerWidget(node, widgetBuilder,
          selectable: selectable,
          onLinkTap: onLinkTap,
          imageLoader: imageLoader,
          rtl: rtl);
      if (childWidget != null) {
        children.add(_HyperChildWidget(
            node: node,
            child: _maybeAnimate(node, childWidget, keyframeRegistry)));
      }
      // Don't recurse into grid children - they're handled by grid container
      return;
    }
    // Is it a float?
    else if (node.style.float != HyperFloat.none) {
      childWidget = widgetBuilder?.call(node);
      // Fall back to default atomic widget for any unhandled atomic node
      if (childWidget == null && node is AtomicNode) {
        childWidget = _buildDefaultAtomicWidget(node, imageLoader: imageLoader);
      } else {
        childWidget ??= HyperRenderWidget(
          document: DocumentNode(children: node.children),
          selectable: selectable,
          onLinkTap: onLinkTap,
          // Propagate builder options:
          widgetBuilder: widgetBuilder,
          imageLoader: imageLoader,
          config: HyperRenderConfig(
            codeHighlighter: codeHighlighter,
            keyframeRegistry: keyframeRegistry,
          ),
          pluginRegistry: pluginRegistry,
        );
      }

      if (childWidget != null) {
        children.add(_HyperFloatChildWidget(
          node: node,
          floatDirection: node.style.float,
          child: _maybeAnimate(node, childWidget, keyframeRegistry),
        ));
      }
      return;
    }
    // Is it an error boundary?
    else if (node.type == NodeType.errorBoundary) {
      childWidget = widgetBuilder?.call(node);
      childWidget ??= ErrorBoundaryWidget(errorNode: node as ErrorBoundaryNode);
      // Error boundaries are never animated.
      children.add(_HyperChildWidget(node: node, child: childWidget));
      return;
    }
    // Is it a <details> element?
    else if (node.tagName?.toLowerCase() == 'details') {
      childWidget = widgetBuilder?.call(node);
      childWidget ??= HyperDetailsWidget(
        detailsNode: node,
        widgetBuilder: widgetBuilder,
        imageLoader: imageLoader,
      );
      children.add(_HyperChildWidget(
          node: node,
          child: _maybeAnimate(node, childWidget, keyframeRegistry)));
      return; // children handled internally by HyperDetailsWidget
    }
    // Is it a code block (<pre> with optional <code> child)?
    else if (_isCodeBlock(node)) {
      childWidget = widgetBuilder?.call(node);
      childWidget ??= _buildCodeBlockWidget(node, codeHighlighter);
      if (childWidget != null) {
        children.add(_HyperChildWidget(
            node: node,
            child: _maybeAnimate(node, childWidget, keyframeRegistry)));
      }
    }
    // Is it a non-floating atomic element or table?
    else if (node.type == NodeType.atomic) {
      final atomicNode = node as AtomicNode;
      childWidget = widgetBuilder?.call(atomicNode);
      childWidget ??=
          _buildDefaultAtomicWidget(atomicNode, imageLoader: imageLoader);
      if (childWidget != null) {
        children.add(_HyperChildWidget(
            node: node,
            child: _maybeAnimate(node, childWidget, keyframeRegistry)));
      }
    } else if (node.type == NodeType.table) {
      final tableNode = node as TableNode;
      childWidget = widgetBuilder?.call(tableNode);
      childWidget ??= _buildDefaultTableWidget(tableNode,
          selectable: selectable,
          onLinkTap: onLinkTap,
          widgetBuilder: widgetBuilder,
          imageLoader: imageLoader);
      if (childWidget != null) {
        children.add(_HyperChildWidget(
            node: node,
            child: _maybeAnimate(node, childWidget, keyframeRegistry)));
      }
    }

    // Recurse into children, but ONLY if the current node isn't a child-widget itself
    // (because its children are not part of the main render tree)
    if (childWidget == null) {
      for (final child in node.children) {
        _collectAtomicChildren(child, children, widgetBuilder,
            selectable: selectable,
            onLinkTap: onLinkTap,
            imageLoader: imageLoader,
            codeHighlighter: codeHighlighter,
            keyframeRegistry: keyframeRegistry,
            pluginRegistry: pluginRegistry,
            rtl: rtl);
      }
    }
  }

  /// Wraps [child] with [HyperAnimatedWidget] when [node] carries a CSS
  /// `animation-name` property and the keyframes are known, and/or with
  /// [HyperTransitionWidget] when [node] carries a CSS `transition`
  /// property. Returns [child] unchanged if neither applies.
  static Widget _maybeAnimate(
    UDTNode node,
    Widget child,
    Map<String, HyperKeyframes> keyframeRegistry,
  ) {
    Widget result = child;

    if (node.style.transition?.isDefined == true) {
      result = HyperTransitionWidget(style: node.style, child: result);
    }

    if (resolveHyperKeyframes(node.style.animationName, keyframeRegistry) ==
        null) {
      return result;
    }

    return HyperAnimatedWidget.fromStyle(
      style: node.style,
      keyframesLookup: keyframeRegistry.isNotEmpty ? keyframeRegistry : null,
      child: result,
    );
  }

  /// Check if node is a code block (<pre> element)
  static bool _isCodeBlock(UDTNode node) {
    final tagName = node.tagName?.toLowerCase();
    return tagName == 'pre' && node.type == NodeType.block;
  }

  /// Build CodeBlockWidget for <pre> elements with syntax highlighting
  static Widget? _buildCodeBlockWidget(
      UDTNode node, CodeHighlighter? highlighter) {
    // Extract code content and language
    String codeContent = '';
    String? language;

    // Check if pre has a <code> child
    for (final child in node.children) {
      if (child.tagName?.toLowerCase() == 'code') {
        // Get language from class attribute
        final classAttr = child.attributes['class'];
        language = detectLanguageFromClass(classAttr);

        // Extract text content from code element
        codeContent = _extractTextContent(child);
        break;
      }
    }

    // If no <code> child, extract text directly from <pre>
    if (codeContent.isEmpty) {
      codeContent = _extractTextContent(node);
      // Try to get language from pre's class
      final classAttr = node.attributes['class'];
      language ??= detectLanguageFromClass(classAttr);
    }

    if (codeContent.isEmpty) return null;

    return CodeBlockWidget(
      code: codeContent,
      language: language,
      theme: CodeTheme.vs2015,
      showCopyButton: true,
      showLineNumbers: false,
      highlighter: highlighter,
    );
  }

  /// Extract text content from a node tree
  static String _extractTextContent(UDTNode node) {
    final buffer = StringBuffer();
    _collectText(node, buffer);
    return buffer.toString();
  }

  static void _collectText(UDTNode node, StringBuffer buffer) {
    if (node is TextNode) {
      buffer.write(node.text);
    } else {
      for (final child in node.children) {
        _collectText(child, buffer);
      }
    }
  }

  /// Build GridContainerWidget for display:grid elements
  static Widget? _buildGridContainerWidget(
    UDTNode node,
    HyperWidgetBuilder? widgetBuilder, {
    bool selectable = false,
    void Function(String)? onLinkTap,
    HyperImageLoader? imageLoader,
    bool rtl = false,
  }) {
    final items = <GridItem>[];
    for (final child in node.children) {
      final childWidget = _buildFlexChild(child, widgetBuilder,
          onLinkTap: onLinkTap, imageLoader: imageLoader, rtl: rtl);
      if (childWidget != null) {
        items.add(GridItem(
          child: childWidget,
          span: gridItemSpan(child),
        ));
      }
    }
    if (items.isEmpty) return null;
    return GridContainerWidget(
        node: node, items: items, selectable: selectable);
  }

  static Widget? _buildDefaultAtomicWidget(AtomicNode node,
      {HyperImageLoader? imageLoader}) {
    // SVG inline rendering
    if (node.tagName == 'svg') {
      final svgData = node.svgData;
      final width = node.intrinsicWidth ?? node.style.width ?? 200;
      final height = node.intrinsicHeight ?? node.style.height ?? 200;
      if (svgData != null && svgData.isNotEmpty) {
        return SizedBox(
          width: width,
          height: height,
          child: CustomPaint(
            painter: _SvgPlaceholderPainter(svgData),
            size: Size(width, height),
          ),
        );
      }
      // SVG from src (e.g. <img src="*.svg">)
      final src = node.src;
      if (src != null && src.isNotEmpty) {
        return SizedBox(
          width: width,
          height: height,
          child: Image.network(
            src,
            width: width,
            height: height,
            errorBuilder: (_, __, ___) => SizedBox(
              width: width,
              height: height,
              child: const Icon(Icons.image_not_supported),
            ),
          ),
        );
      }
      return null;
    }

    if (node.tagName == 'img') {
      final src = node.src;
      if (src == null || src.isEmpty) return null;

      // Float images are painted on canvas by RenderHyperBox._paintFloatImages.
      // Creating a HyperImage widget here would cause a duplicate HTTP load
      // (Image.network + _loadImage via LazyImageQueue) and sizing conflicts.
      if (node.style.float != HyperFloat.none) return null;

      // Use intrinsic dimensions if available, otherwise fallback to CSS style dimensions
      final width = node.intrinsicWidth ?? node.style.width;
      final height = node.intrinsicHeight ?? node.style.height;

      // Use HyperImage with context menu for copy/save/share
      final image = HyperImage(
        src: src,
        width: width,
        height: height,
        borderRadius: 8.0,
        enableContextMenu: true,
        imageLoader: imageLoader,
      );
      if (node.style.widthPercent == null &&
          node.style.maxWidthPercent == null) {
        return image;
      }
      return _CompressibleWidth(child: image);
    }

    if (node.tagName == 'video' || node.tagName == 'audio') {
      return DefaultMediaWidget(mediaInfo: MediaInfo.fromNode(node));
    }

    if (node.tagName == 'formula') {
      final formula = node.attributes['formula'] ?? node.src ?? '';
      if (formula.isEmpty) return null;
      return FormulaWidget(formula: formula);
    }

    return null;
  }

  static Widget? _buildDefaultTableWidget(TableNode node,
      {bool selectable = true,
      void Function(String)? onLinkTap,
      HyperWidgetBuilder? widgetBuilder,
      HyperImageLoader? imageLoader}) {
    // Use horizontalScroll by default — it works correctly inside IntrinsicHeight
    // rows (LayoutBuilder blocks intrinsic dimension queries, so autoScale/fitWidth
    // can only be used for top-level tables that are never measured intrinsically).
    // fitWidth is still used for tables explicitly marked with a percentage width.
    TableStrategy strategy = TableStrategy.horizontalScroll;

    // Check if table has width: 100% in inline style or width attribute
    final styleAttr = node.attributes['style'];
    final widthAttr = node.attributes['width'];

    final hasPercentWidth =
        (styleAttr?.contains('width') == true && styleAttr!.contains('%')) ||
            (widthAttr?.contains('%') ?? false);

    if (hasPercentWidth) {
      // Use fitWidth for percentage widths (wraps to device width)
      strategy = TableStrategy.fitWidth;
    }

    return SmartTableWrapper(
      tableNode: node,
      strategy: strategy,
      // minScaleFactor is deprecated and ignored — it was passed at its own
      // default value, so dropping it changes nothing.
      selectable: selectable,
      onLinkTap: onLinkTap,
      // Supply a cell builder so that cells containing block-level content
      // (nested tables, paragraphs, images, …) are rendered via
      // HyperRenderWidget instead of being silently dropped.
      // selectable:false prevents a nested SelectionArea inside the outer one.
      cellContentBuilder: (cellNode) => HyperRenderWidget(
        document: DocumentNode(children: cellNode.children),
        selectable: false,
        onLinkTap: onLinkTap,
        widgetBuilder: widgetBuilder,
        imageLoader: imageLoader,
      ),
    );
  }

  /// Build FlexContainer widget for display:flex elements
  static Widget? _buildFlexContainerWidget(
    UDTNode node,
    HyperWidgetBuilder? widgetBuilder, {
    bool selectable = false,
    void Function(String)? onLinkTap,
    HyperImageLoader? imageLoader,
    bool rtl = false,
  }) {
    // Recursively build children of flex container
    final flexChildren = <Widget>[];
    for (final child in node.children) {
      final childWidget = _buildFlexChild(child, widgetBuilder,
          onLinkTap: onLinkTap, imageLoader: imageLoader, rtl: rtl);
      if (childWidget != null) {
        // Always carry the item's ComputedStyle: the wrapping-flex renderer
        // needs `min-width`/`max-width`/`width` even on items that declare no
        // `flex-*` at all. For the nowrap Row/Column path this is behaviour-
        // preserving — FlexItemWidget with no flex properties builds exactly
        // the `Flexible(fit: loose)` (or bare child, in a Column) that the
        // untagged branch used to build.
        flexChildren.add(FlexItemWidget(
          style: child.style,
          child: childWidget,
        ));
      }
    }

    return FlexContainerWidget(
      node: node,
      selectable: selectable,
      children: flexChildren,
    );
  }

  /// Leading/trailing CSS whitespace (U+00A0 deliberately excluded).
  static final RegExp _cssEdgeWhitespace =
      RegExp(r'^[ \t\n\r\f]+|[ \t\n\r\f]+$');

  /// Build a single flex child
  static TextAlign _toTextAlign(HyperTextAlign align) {
    switch (align) {
      case HyperTextAlign.center:
        return TextAlign.center;
      case HyperTextAlign.right:
        return TextAlign.right;
      case HyperTextAlign.justify:
        return TextAlign.justify;
      case HyperTextAlign.left:
        return TextAlign.left;
    }
  }

  static CrossAxisAlignment _toColumnCrossAxis(HyperTextAlign align) {
    switch (align) {
      case HyperTextAlign.center:
        return CrossAxisAlignment.center;
      case HyperTextAlign.right:
        return CrossAxisAlignment.end;
      default:
        return CrossAxisAlignment.start;
    }
  }

  /// Builds a flex or grid child, moved by its `position: relative` offset.
  /// `Transform` shifts paint and hit-testing without affecting layout.
  static Widget? _buildFlexChild(
    UDTNode node,
    HyperWidgetBuilder? widgetBuilder, {
    void Function(String)? onLinkTap,
    HyperImageLoader? imageLoader,
    bool rtl = false,
  }) {
    final child = _buildFlexChildContent(node, widgetBuilder,
        onLinkTap: onLinkTap, imageLoader: imageLoader, rtl: rtl);
    final shift = node.style.relativeOffset(rtl: rtl);
    if (child == null || shift == Offset.zero) return child;
    return Transform.translate(offset: shift, child: child);
  }

  static Widget? _buildFlexChildContent(
    UDTNode node,
    HyperWidgetBuilder? widgetBuilder, {
    void Function(String)? onLinkTap,
    HyperImageLoader? imageLoader,
    bool rtl = false,
  }) {
    // If it's text content, convert to Text widget
    if (node.type == NodeType.text) {
      final textNode = node as TextNode;
      // CSS Text Level 3 excludes U+00A0 from the whitespace that collapses,
      // but Dart's String.trim() (and `\s`) follow Unicode and strip it — so
      // `.trim().isEmpty` silently deletes an `&nbsp;`-only flex item.
      if (isCssWhitespaceOnly(textNode.text)) return null;
      // Trim only CSS whitespace, so a leading/trailing `&nbsp;` survives.
      final text = textNode.text.replaceAll(_cssEdgeWhitespace, '');

      return Text(
        text,
        textAlign: _toTextAlign(node.style.textAlign),
        style: node.style.toTextStyle(),
      );
    }

    // An inline item is a paragraph of its own.
    if (node.type == NodeType.inline) {
      return _buildInlineRun(
          [node], node.style.textAlign, onLinkTap, widgetBuilder, imageLoader);
    }

    // If it's a nested flex container, recursively build it
    if (node.type == NodeType.block && node.style.display == DisplayType.flex) {
      return _buildFlexContainerWidget(node, widgetBuilder,
          onLinkTap: onLinkTap, imageLoader: imageLoader, rtl: rtl);
    }

    // If it's a block, create a container
    if (node.type == NodeType.block) {
      final blockChildren = <Widget>[];
      // Consecutive text, inline and <br> children form one paragraph, so
      // the text flows and wraps as in the main document.
      final run = <UDTNode>[];
      void flushRun() {
        if (run.isEmpty) return;
        final paragraph = _buildInlineRun(List.of(run), node.style.textAlign,
            onLinkTap, widgetBuilder, imageLoader);
        if (paragraph != null) blockChildren.add(paragraph);
        run.clear();
      }

      for (final child in node.children) {
        if (child.type == NodeType.text ||
            child.type == NodeType.inline ||
            child.type == NodeType.lineBreak) {
          run.add(child);
          continue;
        }
        flushRun();
        final childWidget = _buildFlexChild(child, widgetBuilder,
            onLinkTap: onLinkTap, imageLoader: imageLoader, rtl: rtl);
        if (childWidget != null) {
          blockChildren.add(childWidget);
        }
      }
      flushRun();

      if (blockChildren.isEmpty) return null;

      // Only apply solid border via BoxDecoration — dashed/dotted/double
      // require custom painting and are not drawn on this widget path.
      final hasSolidBorder = node.style.borderWidth != EdgeInsets.zero &&
          node.style.borderStyle == HyperBorderStyle.solid;
      final container = Container(
        margin: node.style.margin,
        padding: node.style.padding,
        width: node.style.width,
        height: node.style.height,
        decoration: BoxDecoration(
          // Use gradient over flat color when available.
          gradient: node.style.backgroundGradient,
          color: node.style.backgroundGradient == null
              ? node.style.backgroundColor
              : null,
          border: hasSolidBorder ? cssBorderFromStyle(node.style) : null,
          borderRadius: node.style.borderRadius,
          boxShadow: node.style.boxShadow,
        ),
        child: blockChildren.length == 1
            ? blockChildren.first
            : Column(
                crossAxisAlignment: _toColumnCrossAxis(node.style.textAlign),
                mainAxisSize: MainAxisSize.min,
                children: blockChildren,
              ),
      );
      if (!_isHeading(node)) return container;
      return Semantics(container: true, header: true, child: container);
    }

    // If it's atomic (img, video), use existing logic
    if (node.type == NodeType.atomic) {
      return _compressible(widgetBuilder?.call(node)) ??
          _buildAnnouncedAtomicWidget(node as AtomicNode,
              imageLoader: imageLoader);
    }

    return null;
  }

  /// Wraps a `widgetBuilder` widget placed inside a flex or grid item so that
  /// min-content measurement stops at it: it may use [LayoutBuilder], which
  /// throws on intrinsic queries.
  static Widget? _compressible(Widget? built) =>
      built == null ? null : _CompressibleWidth(child: built);

  /// The default widget for an atomic node inside a flex or grid item, with
  /// the semantics the document label no longer provides for it: an `<img>`
  /// announces its alt text, and `alt=""` marks it decorative.
  static Widget? _buildAnnouncedAtomicWidget(AtomicNode node,
      {HyperImageLoader? imageLoader}) {
    final widget = _buildDefaultAtomicWidget(node, imageLoader: imageLoader);
    if (widget == null || node.tagName != 'img') return widget;
    final alt = node.alt;
    if (alt == null) return widget;
    if (alt.isEmpty) return ExcludeSemantics(child: widget);
    return Semantics(image: true, label: alt, child: widget);
  }

  /// Builds [nodes] as one paragraph, or returns `null` when they hold
  /// nothing but CSS whitespace.
  static Widget? _buildInlineRun(
    List<UDTNode> nodes,
    HyperTextAlign align,
    void Function(String)? onLinkTap,
    HyperWidgetBuilder? widgetBuilder,
    HyperImageLoader? imageLoader,
  ) {
    if (nodes.every((node) =>
        isCssWhitespaceOnly(node.textContent) && !_containsAtomic(node))) {
      return null;
    }
    return _InlineRunText(
      nodes: nodes,
      textAlign: _toTextAlign(align),
      onLinkTap: onLinkTap,
      widgetBuilder: widgetBuilder,
      imageLoader: imageLoader,
    );
  }

  /// Whether [node] is, or holds, a replaced element such as `<img>`, which
  /// has no text but still makes the run worth rendering.
  static bool _containsAtomic(UDTNode node) =>
      node.type == NodeType.atomic || node.children.any(_containsAtomic);

  static bool _isHeading(UDTNode node) {
    final tag = node.tagName;
    if (tag == null || tag.length != 2 || tag[0] != 'h') return false;
    final level = int.tryParse(tag[1]);
    return level != null && level >= 1 && level <= 6;
  }

  @override
  RenderHyperBox createRenderObject(BuildContext context) {
    final box = RenderHyperBox(
      document: document,
      baseStyle: baseStyle,
      onLinkTap: onLinkTap,
      imageLoader: imageLoader,
      selectable: selectable,
      textDirection: textDirection,
      selectionColor: selectionColor,
      onSelectionChanged: onSelectionChanged,
      config: config,
      // null override → honour the device text-scaling setting (WCAG 1.4.4).
      // Reading it here registers a MediaQuery dependency, so updateRenderObject
      // re-fires with the new scaler when the user changes the OS text size.
      textScaler: textScaler ?? MediaQuery.textScalerOf(context),
    )
      ..debugShowBounds = debugShowBounds
      ..enableComplexFilters = enableComplexFilters
      ..suppressFirstBlockMarginTop = suppressFirstBlockMarginTop
      ..onAnchorLayout = onAnchorLayout
      ..initialFloats = initialFloats
      ..onFloatCarryover = onFloatCarryover
      ..blockPluginTags = pluginRegistry?.blockPluginTags ?? const {}
      ..inlinePluginTags = pluginRegistry?.inlinePluginTags ?? const {};
    onRenderBoxReady?.call(box);
    return box;
  }

  @override
  void updateRenderObject(BuildContext context, RenderHyperBox renderObject) {
    if (renderObject.document != document) {
      renderObject.document = document;
    }
    if (renderObject.baseStyle != baseStyle) {
      renderObject.baseStyle = baseStyle;
    }
    if (renderObject.onLinkTap != onLinkTap) {
      renderObject.onLinkTap = onLinkTap;
    }
    if (renderObject.imageLoader != imageLoader) {
      renderObject.imageLoader = imageLoader;
    }
    if (renderObject.selectable != selectable) {
      renderObject.selectable = selectable;
    }
    if (renderObject.textDirection != textDirection) {
      renderObject.textDirection = textDirection;
    }
    if (renderObject.selectionColor != selectionColor) {
      renderObject.selectionColor = selectionColor;
    }
    if (renderObject.onSelectionChanged != onSelectionChanged) {
      renderObject.onSelectionChanged = onSelectionChanged;
    }
    if (renderObject.debugShowBounds != debugShowBounds) {
      renderObject.debugShowBounds = debugShowBounds;
      renderObject.markNeedsPaint();
    }
    if (renderObject.enableComplexFilters != enableComplexFilters) {
      renderObject.enableComplexFilters = enableComplexFilters;
      renderObject.markNeedsPaint();
    }
    if (renderObject.suppressFirstBlockMarginTop !=
        suppressFirstBlockMarginTop) {
      renderObject.suppressFirstBlockMarginTop = suppressFirstBlockMarginTop;
      renderObject.markNeedsLayout();
    }
    renderObject.onAnchorLayout = onAnchorLayout;
    if (renderObject.config != config) {
      renderObject.config = config;
    }
    // Re-read the scaler (this call re-registers the MediaQuery dependency).
    // The setter no-ops on an unchanged value and _invalidateLayout()s on a
    // change, so this correctly relayouts when the OS text size changes.
    renderObject.textScaler = textScaler ?? MediaQuery.textScalerOf(context);
    renderObject.initialFloats = initialFloats;
    renderObject.onFloatCarryover = onFloatCarryover;

    // Plugin registry — update tag sets when the registry changes.
    final newBlockTags = pluginRegistry?.blockPluginTags ?? const <String>{};
    final newInlineTags = pluginRegistry?.inlinePluginTags ?? const <String>{};
    if (!_setEquals(renderObject.blockPluginTags, newBlockTags)) {
      renderObject.blockPluginTags = newBlockTags;
    }
    if (!_setEquals(renderObject.inlinePluginTags, newInlineTags)) {
      renderObject.inlinePluginTags = newInlineTags;
    }

    // Re-register the box with the parent on every update so the registry
    // tracks the current (possibly recycled) RenderObject for this index.
    onRenderBoxReady?.call(renderObject);
  }
}

bool _setEquals<T>(Set<T> a, Set<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  return a.containsAll(b);
}

/// Internal widget to wrap atomic children
///
/// Uses a [ValueKey] based on [UDTNode.id] to ensure Flutter correctly matches
/// widgets to their corresponding elements during rebuilds. This prevents
/// mismatching issues when the widget tree and fragment list update asynchronously.
class _HyperChildWidget extends ParentDataWidget<HyperBoxParentData> {
  final UDTNode node;

  _HyperChildWidget({
    required this.node,
    required super.child,
  }) : super(key: ValueKey('hyper_child_${node.id}'));

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData as HyperBoxParentData;
    parentData.sourceNode = node;
    parentData.isFloat = false;
  }

  @override
  Type get debugTypicalAncestorWidgetClass => HyperRenderWidget;
}

/// Internal widget to wrap float children
///
/// Uses a [ValueKey] based on [UDTNode.id] to ensure Flutter correctly matches
/// float widgets to their corresponding elements during rebuilds.
class _HyperFloatChildWidget extends ParentDataWidget<HyperBoxParentData> {
  final UDTNode node;
  final HyperFloat floatDirection;

  _HyperFloatChildWidget({
    required this.node,
    required this.floatDirection,
    required super.child,
  }) : super(key: ValueKey('hyper_float_${node.id}'));

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData as HyperBoxParentData;
    parentData.sourceNode = node;
    parentData.isFloat = true;
    parentData.floatDirection = floatDirection;
  }

  @override
  Type get debugTypicalAncestorWidgetClass => HyperRenderWidget;
}

/// Text, inline and `<br>` nodes of a flex or grid item laid out as one
/// paragraph. Each `<a href>` gets a [TapGestureRecognizer] that calls
/// [onLinkTap], which also exposes it to screen readers as a link. A replaced
/// element such as `<img>` inside an inline element becomes a [WidgetSpan];
/// inside an `<a href>` it is tappable and announced as a link too.
class _InlineRunText extends StatefulWidget {
  const _InlineRunText({
    required this.nodes,
    required this.textAlign,
    this.onLinkTap,
    this.widgetBuilder,
    this.imageLoader,
  });

  final List<UDTNode> nodes;
  final TextAlign textAlign;
  final void Function(String)? onLinkTap;
  final HyperWidgetBuilder? widgetBuilder;
  final HyperImageLoader? imageLoader;

  @override
  State<_InlineRunText> createState() => _InlineRunTextState();
}

class _InlineRunTextState extends State<_InlineRunText> {
  final _recognizers = <TapGestureRecognizer>[];
  late List<InlineSpan> _spans;

  @override
  void initState() {
    super.initState();
    _spans = _buildSpans();
  }

  @override
  void didUpdateWidget(_InlineRunText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.nodes, widget.nodes) ||
        oldWidget.onLinkTap != widget.onLinkTap ||
        oldWidget.widgetBuilder != widget.widgetBuilder ||
        oldWidget.imageLoader != widget.imageLoader) {
      _disposeRecognizers();
      _spans = _buildSpans();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  /// Text of the last span, or `null` when it is not text (a placeholder).
  static String? _lastText(List<InlineSpan> spans) {
    final last = spans.isEmpty ? null : spans.last;
    return last is TextSpan ? last.text : null;
  }

  List<InlineSpan> _buildSpans() {
    final spans = <InlineSpan>[];
    for (final node in widget.nodes) {
      _addSpans(node, null, null, spans);
    }
    final lastSpan = spans.isEmpty ? null : spans.last;
    if (lastSpan is TextSpan && (lastSpan.text?.endsWith(' ') ?? false)) {
      spans.removeLast();
      final text = lastSpan.text!.trimRight();
      if (text.isNotEmpty) {
        spans.add(TextSpan(
            text: text,
            style: lastSpan.style,
            recognizer: lastSpan.recognizer));
      }
    }
    return spans;
  }

  void _addSpans(
    UDTNode node,
    TapGestureRecognizer? recognizer,
    String? href,
    List<InlineSpan> spans,
  ) {
    switch (node.type) {
      case NodeType.text:
        var text = (node as TextNode).text;
        final preserve = node.style.whiteSpace?.startsWith('pre') ?? false;
        if (!preserve) {
          // Collapse whitespace across node boundaries as CSS does.
          text = text.replaceAll(cssWhitespaceRun, ' ');
          final previous = _lastText(spans);
          final lineStart = spans.isEmpty ||
              (previous != null &&
                  (previous.endsWith(' ') || previous.endsWith('\n')));
          if (lineStart && text.startsWith(' ')) text = text.substring(1);
        }
        if (text.isEmpty) return;
        spans.add(TextSpan(
          text: text,
          style: node.style.toTextStyle(),
          recognizer: recognizer,
        ));
      case NodeType.lineBreak:
        spans.add(const TextSpan(text: '\n'));
      case NodeType.inline:
        final nodeHref = node.tagName == 'a' ? node.attributes['href'] : null;
        final onLinkTap = widget.onLinkTap;
        if (nodeHref != null && onLinkTap != null) {
          recognizer = TapGestureRecognizer()
            ..onTap = () => onLinkTap(nodeHref);
          _recognizers.add(recognizer);
          href = nodeHref;
        }
        for (final child in node.children) {
          _addSpans(child, recognizer, href, spans);
        }
      case NodeType.atomic:
        var child =
            HyperRenderWidget._compressible(widget.widgetBuilder?.call(node)) ??
                HyperRenderWidget._buildAnnouncedAtomicWidget(
                    node as AtomicNode,
                    imageLoader: widget.imageLoader);
        if (child == null) return;
        final onLinkTap = widget.onLinkTap;
        if (href != null && onLinkTap != null) {
          // A WidgetSpan can't carry a recognizer, so make the widget itself
          // tappable and announce it as a link.
          child = Semantics(
            link: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onLinkTap(href!),
              child: child,
            ),
          );
        }
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: child,
        ));
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: _spans),
      textAlign: widget.textAlign,
    );
  }
}

/// HyperImage - Image widget with context menu for copy/save/share
///
/// Features:
/// - Long-press to show context menu
/// - Copy image URL to clipboard (default)
/// - Full image copy/save/share with custom [ImageClipboardHandler]
/// - Loading and error states
///
/// ## Basic Usage
/// ```dart
/// HyperImage(src: 'https://example.com/image.jpg')
/// ```
///
/// ## With Full Clipboard Support
/// ```dart
/// HyperImage(
///   src: 'https://example.com/image.jpg',
///   clipboardHandler: SuperClipboardHandler(), // from hyper_render_clipboard
/// )
/// ```
class HyperImage extends StatelessWidget {
  /// Image source URL
  final String src;

  /// Image width
  final double? width;

  /// Image height
  final double? height;

  /// Border radius
  final double borderRadius;

  /// Handler for clipboard operations (copy, save, share)
  /// If not provided, uses [DefaultImageClipboardHandler] which only copies URLs.
  final ImageClipboardHandler? clipboardHandler;

  /// Callback for custom image actions (legacy, prefer clipboardHandler)
  /// If not provided, uses clipboardHandler behavior
  final ImageActionCallback? onImageAction;

  /// Whether to show context menu on long press
  final bool enableContextMenu;

  /// Loads the image through this loader instead of [Image.network], so an
  /// app can serve every image from its own cache. `null` keeps the default.
  final HyperImageLoader? imageLoader;

  const HyperImage({
    super.key,
    required this.src,
    this.width,
    this.height,
    this.borderRadius = 8.0,
    this.clipboardHandler,
    this.onImageAction,
    this.enableContextMenu = true,
    this.imageLoader,
  });

  @override
  Widget build(BuildContext context) {
    final loader = imageLoader;
    final imageWidget = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: loader != null
          ? _LoaderImage(
              src: src,
              width: width,
              height: height,
              loader: loader,
            )
          : Image.network(
              src,
              width: width,
              height: height,
              // cover crops to fill exact bounds; contain scales to fit without crop.
              // When only one dimension (or neither) is specified, contain avoids
              // unexpected cropping inside flex / intrinsic-size contexts.
              fit: (width != null && height != null)
                  ? BoxFit.cover
                  : BoxFit.contain,
              cacheWidth: width != null ? (width! * 2).toInt() : null,
              cacheHeight: height != null ? (height! * 2).toInt() : null,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  width: width ?? 100,
                  height: height ?? 100,
                  color: const Color(0xFFF5F5F5),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                );
              },
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                // When frame == null the image is still downloading; loadingBuilder
                // already provides the placeholder, so return child unchanged to
                // avoid hiding it behind opacity:0.  Once the first frame arrives,
                // animate in from transparent to fully opaque.
                if (wasSynchronouslyLoaded || frame == null) return child;
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  builder: (_, value, child) =>
                      Opacity(opacity: value, child: child),
                  child: child,
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: width ?? 100,
                  height: height ?? 100,
                  color: const Color(0xFFE0E0E0),
                  child: const Center(
                    child: Icon(Icons.broken_image,
                        size: 32, color: Color(0xFF9E9E9E)),
                  ),
                );
              },
            ),
    );

    if (!enableContextMenu) {
      return imageWidget;
    }

    return GestureDetector(
      onLongPressStart: (details) =>
          _showContextMenu(context, details.globalPosition),
      onSecondaryTapDown: (details) =>
          _showContextMenu(context, details.globalPosition),
      child: imageWidget,
    );
  }

  void _showContextMenu(BuildContext context, Offset position) {
    final handler = clipboardHandler ?? const DefaultImageClipboardHandler();
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    // Build menu items based on handler capabilities
    final menuItems = <PopupMenuEntry<ImageAction>>[
      const PopupMenuItem(
        value: ImageAction.copyUrl,
        child: Row(
          children: [
            Icon(Icons.link, size: 20),
            SizedBox(width: 12),
            Text('Copy URL'),
          ],
        ),
      ),
    ];

    // Add "Copy Image" if supported
    if (handler.isImageCopySupported) {
      menuItems.add(const PopupMenuItem(
        value: ImageAction.copyImage,
        child: Row(
          children: [
            Icon(Icons.copy, size: 20),
            SizedBox(width: 12),
            Text('Copy Image'),
          ],
        ),
      ));
    }

    // Add "Save Image" if supported
    if (handler.isSaveSupported) {
      menuItems.add(const PopupMenuItem(
        value: ImageAction.saveImage,
        child: Row(
          children: [
            Icon(Icons.download, size: 20),
            SizedBox(width: 12),
            Text('Save Image'),
          ],
        ),
      ));
    }

    // Add "Share" if supported
    if (handler.isShareSupported) {
      menuItems.add(const PopupMenuItem(
        value: ImageAction.shareImage,
        child: Row(
          children: [
            Icon(Icons.share, size: 20),
            SizedBox(width: 12),
            Text('Share'),
          ],
        ),
      ));
    }

    showMenu<ImageAction>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: menuItems,
    ).then((action) async {
      if (action == null) return;
      if (!context.mounted) return;

      // Try custom callback first (legacy support)
      if (onImageAction != null) {
        final handled = await onImageAction!(action, src, context);
        if (handled) return;
        if (!context.mounted) return;
      }

      // Use handler for actions
      bool success = false;
      String message = '';

      switch (action) {
        case ImageAction.copyUrl:
          await Clipboard.setData(ClipboardData(text: src));
          success = true;
          message = 'Image URL copied to clipboard';
          break;

        case ImageAction.copyImage:
          success = await handler.copyImageFromUrl(src);
          message =
              success ? 'Image copied to clipboard' : 'Failed to copy image';
          break;

        case ImageAction.saveImage:
          final path = await handler.saveImageFromUrl(src);
          success = path != null;
          message = success ? 'Image saved' : 'Failed to save image';
          break;

        case ImageAction.shareImage:
          success = await handler.shareImageFromUrl(src);
          message = success
              ? ''
              : 'Failed to share image'; // No message on share success
          break;
      }

      // HIGH-01: Use maybeOf — HyperViewer may be embedded without a Scaffold.
      if (context.mounted && message.isNotEmpty) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
            backgroundColor: success ? null : Colors.red,
          ),
        );
      }
    });
  }
}

/// Placeholder painter for inline SVG data.
/// Renders a simple bounding box with SVG icon when flutter_svg is not available.
class _SvgPlaceholderPainter extends CustomPainter {
  final String svgData;
  const _SvgPlaceholderPainter(this.svgData);

  @override
  void paint(Canvas canvas, Size size) {
    // Fill
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFE0E0E0),
    );
    // Border
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
        const Radius.circular(4),
      ),
      Paint()
        ..color = const Color(0xFFBDBDBD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    // Draw diagonal SVG placeholder lines
    final linePaint = Paint()
      ..color = const Color(0xFFBDBDBD)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset.zero,
      Offset(size.width, size.height),
      linePaint,
    );
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(0, size.height),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(_SvgPlaceholderPainter old) => old.svgData != svgData;
}

/// Reports a min-content width of 0 without asking the child. Used for a
/// replaced element with a percentage `width` or `max-width` (CSS Sizing 3
/// §5.2.1) and for `widgetBuilder` widgets, which may not support intrinsics.
class _CompressibleWidth extends SingleChildRenderObjectWidget {
  const _CompressibleWidth({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCompressibleWidth();
}

class _RenderCompressibleWidth extends RenderProxyBox {
  @override
  double computeMinIntrinsicWidth(double height) => 0;

  // A Column measuring its min-content width also asks each child for its
  // height at an unbounded width. That answer doesn't affect the width, so the
  // child isn't asked. Heights at a real width still come from the child.
  @override
  double computeMinIntrinsicHeight(double width) =>
      width.isFinite ? super.computeMinIntrinsicHeight(width) : 0;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      width.isFinite ? super.computeMaxIntrinsicHeight(width) : 0;
}

/// Draws an image fetched by a [HyperImageLoader].
///
/// Loads through [LazyImageQueue], like [RenderHyperBox], so requests for the
/// same URL are shared. Each callback receives its own [ui.Image], which this
/// state disposes.
class _LoaderImage extends StatefulWidget {
  const _LoaderImage({
    required this.src,
    required this.loader,
    this.width,
    this.height,
  });

  final String src;
  final double? width;
  final double? height;
  final HyperImageLoader loader;

  @override
  State<_LoaderImage> createState() => _LoaderImageState();
}

class _LoaderImageState extends State<_LoaderImage> {
  ui.Image? _image;
  bool _failed = false;
  int? _token;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(_LoaderImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.src != widget.src || oldWidget.loader != widget.loader) {
      _release();
      _image = null;
      _failed = false;
      _start();
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  void _release() {
    final token = _token;
    if (token != null) LazyImageQueue.instance.cancel(token);
    _token = null;
    _image?.dispose();
  }

  void _start() {
    // The loader may call back synchronously, before enqueue returns.
    _starting = true;
    _token = LazyImageQueue.instance.enqueue(
      url: widget.src,
      priority: 0,
      loader: widget.loader,
      onLoad: (image) {
        if (!mounted) {
          image.dispose();
          return;
        }
        _image?.dispose();
        _image = image;
        if (!_starting) setState(() {});
      },
      onError: (_) {
        if (!mounted) return;
        _failed = true;
        if (!_starting) setState(() {});
      },
    );
    _starting = false;
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final height = widget.height;
    final image = _image;
    if (image != null) {
      return RawImage(
        image: image,
        width: width,
        height: height,
        fit: (width != null && height != null) ? BoxFit.cover : BoxFit.contain,
      );
    }
    if (_failed) {
      return Container(
        width: width ?? 100,
        height: height ?? 100,
        color: const Color(0xFFE0E0E0),
        child: const Center(
          child: Icon(Icons.broken_image, size: 32, color: Color(0xFF9E9E9E)),
        ),
      );
    }
    return Container(
      width: width ?? 100,
      height: height ?? 100,
      color: const Color(0xFFF5F5F5),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
