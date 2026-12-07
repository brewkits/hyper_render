import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// Display type for CSS display property
enum DisplayType {
  /// Block-level element (div, p, h1-h6)
  block,

  /// Inline element (span, a, strong)
  inline,

  /// Inline-block element
  inlineBlock,

  /// Flex container
  flex,

  /// Grid container
  grid,

  /// Table element
  table,

  /// Table row
  tableRow,

  /// Table cell
  tableCell,

  /// Hidden element
  none,
}

/// Text alignment for CSS text-align property
enum HyperTextAlign {
  left,
  center,
  right,
  justify,
}

/// Vertical alignment for CSS vertical-align property
enum HyperVerticalAlign {
  baseline,
  top,
  middle,
  bottom,
  textTop,
  textBottom,
}

/// Overflow behavior for CSS overflow property
enum HyperOverflow {
  visible,
  hidden,
  scroll,
  auto,
}

/// Float behavior for CSS float property
enum HyperFloat {
  /// No floating (default)
  none,

  /// Float to the left, content flows around on the right
  left,

  /// Float to the right, content flows around on the left
  right,
}

/// Clear behavior for CSS clear property
enum HyperClear {
  /// No clearing (default)
  none,

  /// Clear left floats
  left,

  /// Clear right floats
  right,

  /// Clear both left and right floats
  both,
}

/// Border style for CSS border-style property
enum HyperBorderStyle {
  /// No border
  none,

  /// Solid border (default)
  solid,

  /// Dashed border
  dashed,

  /// Dotted border
  dotted,

  /// Double border
  double,

  /// 3D grooved border
  groove,

  /// 3D ridged border
  ridge,

  /// 3D inset border
  inset,

  /// 3D outset border
  outset,
}

/// CSS `box-sizing`: whether `width` / `min-width` / `max-width` size the
/// content box or also include padding and border.
enum HyperBoxSizing {
  /// `content-box` (default): the width is the content width.
  contentBox,

  /// `border-box`: the width includes horizontal padding and border.
  borderBox,
}

/// Border model for CSS `border-collapse` property.
enum HyperBorderCollapse {
  /// Adjacent cell borders merge into a single line. This is HyperRender's
  /// default (it preserves the historical grid-bar rendering), even though the
  /// CSS initial value is `separate`. `border-spacing` has no effect in this
  /// mode.
  collapse,

  /// Each cell keeps its own border, separated by `border-spacing`.
  separate,
}

/// Text direction for CSS direction property
enum HyperTextDirection {
  /// Left-to-right (default)
  ltr,

  /// Right-to-left (Arabic, Hebrew, etc.)
  rtl,
}

/// CSS timing function for animations and transitions
enum HyperTimingFunction {
  /// Linear timing
  linear,

  /// Ease timing (default)
  ease,

  /// Ease-in timing
  easeIn,

  /// Ease-out timing
  easeOut,

  /// Ease-in-out timing
  easeInOut,

  /// cubic-bezier(x1, y1, x2, y2) — control points carried in
  /// [HyperCubicBezierParams]
  cubicBezier,

  /// steps(n, start|end) — parameters carried in [HyperStepsParams]
  steps,
}

/// Parameters for parameterized CSS timing functions
/// (`cubic-bezier(...)` / `steps(...)`).
///
/// Stored alongside the [HyperTimingFunction] enum value so that adding
/// parameterized functions does not break the existing enum-based API.
sealed class HyperTimingParams {
  const HyperTimingParams();
}

/// Control points for `cubic-bezier(x1, y1, x2, y2)`.
class HyperCubicBezierParams extends HyperTimingParams {
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const HyperCubicBezierParams(this.x1, this.y1, this.x2, this.y2);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HyperCubicBezierParams &&
          x1 == other.x1 &&
          y1 == other.y1 &&
          x2 == other.x2 &&
          y2 == other.y2);

  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);

  @override
  String toString() => 'cubic-bezier($x1, $y1, $x2, $y2)';
}

/// Parameters for `steps(count, start|end)`.
class HyperStepsParams extends HyperTimingParams {
  /// Number of steps (must be > 0).
  final int count;

  /// `true` for `steps(n, start)` / `step-start` — the value jumps at the
  /// beginning of each interval instead of the end.
  final bool jumpStart;

  const HyperStepsParams(this.count, {this.jumpStart = false});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HyperStepsParams &&
          count == other.count &&
          jumpStart == other.jumpStart);

  @override
  int get hashCode => Object.hash(count, jumpStart);

  @override
  String toString() => 'steps($count, ${jumpStart ? 'start' : 'end'})';
}

/// CSS animation direction
enum HyperAnimationDirection {
  /// Normal direction
  normal,

  /// Reverse direction
  reverse,

  /// Alternate direction
  alternate,

  /// Alternate reverse direction
  alternateReverse,
}

/// CSS animation fill mode
enum HyperAnimationFillMode {
  /// No fill
  none,

  /// Forwards fill
  forwards,

  /// Backwards fill
  backwards,

  /// Both fill
  both,
}

/// CSS animation play state
enum HyperAnimationPlayState {
  /// Animation is running (default)
  running,

  /// Animation is paused at its current frame
  paused,
}

/// Flex direction for CSS flex-direction property
enum FlexDirection {
  /// Row (left to right) - default
  row,

  /// Row reverse (right to left)
  rowReverse,

  /// Column (top to bottom)
  column,

  /// Column reverse (bottom to top)
  columnReverse,
}

/// Justify content for CSS justify-content property (main axis alignment)
enum JustifyContent {
  /// Items packed at start (default)
  flexStart,

  /// Items packed at end
  flexEnd,

  /// Items centered
  center,

  /// Items evenly distributed, first at start, last at end
  spaceBetween,

  /// Items evenly distributed with equal space around them
  spaceAround,

  /// Items evenly distributed with equal space between them
  spaceEvenly,
}

/// Align items for CSS align-items property (cross axis alignment)
enum AlignItems {
  /// Items aligned at start
  flexStart,

  /// Items aligned at end
  flexEnd,

  /// Items centered
  center,

  /// Items aligned along baseline
  baseline,

  /// Items stretched to fill container (default)
  stretch,
}

/// Flex wrap for CSS flex-wrap property
enum FlexWrap {
  /// No wrapping (default)
  nowrap,

  /// Wrap onto multiple lines
  wrap,

  /// Wrap onto multiple lines in reverse
  wrapReverse,
}

/// CSS transition definition
class HyperTransition {
  /// Property to transition (null means 'all')
  final String? property;

  /// Duration in milliseconds
  final int duration;

  /// Timing function
  final HyperTimingFunction timingFunction;

  /// Parameters for parameterized timing functions
  /// (`cubic-bezier(...)` / `steps(...)`), null for keyword functions.
  final HyperTimingParams? timingParams;

  /// Delay in milliseconds
  final int delay;

  const HyperTransition({
    this.property,
    this.duration = 0,
    this.timingFunction = HyperTimingFunction.ease,
    this.timingParams,
    this.delay = 0,
  });

  /// Check if transition is defined
  bool get isDefined => duration > 0;

  @override
  String toString() =>
      'HyperTransition($property, ${duration}ms, $timingFunction, ${delay}ms)';
}

/// Computed style for a UDT node
/// All CSS properties are resolved to final values here
///
/// Each Node in UDT will have a ComputedStyle object
class ComputedStyle {
  /// Track which properties have been explicitly set (not inherited)
  /// This is crucial for proper CSS inheritance
  final Set<String> _explicitlySet = {};

  /// Check if a property was explicitly set
  bool isExplicitlySet(String property) => _explicitlySet.contains(property);

  /// Mark a property as explicitly set
  void markExplicitlySet(String property) => _explicitlySet.add(property);

  /// Mark multiple properties as explicitly set
  void markAllExplicitlySet(Iterable<String> properties) =>
      _explicitlySet.addAll(properties);
  // ============================================
  // Box Model Properties
  // ============================================

  /// CSS width (null means auto)
  double? width;

  /// CSS height (null means auto)
  double? height;

  /// CSS min-width
  double? minWidth;

  /// CSS max-width
  double? maxWidth;

  /// CSS `margin-left: auto`. Takes free space on an in-flow block with a width.
  bool marginLeftAuto;

  /// CSS `margin-right: auto`. Takes free space on an in-flow block with a width.
  bool marginRightAuto;

  /// CSS box-sizing. Not inherited.
  HyperBoxSizing boxSizing;

  /// CSS min-height
  double? minHeight;

  /// CSS max-height
  double? maxHeight;

  /// CSS `width`/`max-width`/`text-indent` expressed as a **fraction** of the
  /// containing block's content width — `50%` is stored as `0.5`, NOT `50`.
  /// (The parser divides by 100; layout multiplies the container width by this
  /// value directly, so never scale it again.) Held separately from the
  /// absolute [width]/[maxWidth]/[textIndent] because a percentage cannot be
  /// resolved to pixels until layout knows the container width. Resolved in
  /// `_performLineLayout` at block start. `%` height is intentionally NOT
  /// supported (needs a deferred-height model — see LIMITATIONS.md).
  double? widthPercent;
  double? maxWidthPercent;

  /// CSS `min-width` expressed as a percentage of the containing block's
  /// content width — `50%` is stored as `0.5`. Resolved at layout, like
  /// [widthPercent].
  double? minWidthPercent;

  /// CSS `flex-basis` expressed as a percentage of the flex container's
  /// content width — `50%` is stored as `0.5`, and the `flex: 1` shorthand's
  /// implied `0%` as `0`. Resolved at layout by `RenderFlexWrap`.
  double? flexBasisPercent;

  /// CSS margin (collapsed margins handled in layout)
  EdgeInsets margin;

  /// CSS padding
  EdgeInsets padding;

  /// CSS border-width (simplified - same for all sides)
  EdgeInsets borderWidth;

  /// CSS border-color
  Color? borderColor;

  /// CSS border-radius
  BorderRadius? borderRadius;

  /// CSS border-style
  HyperBorderStyle borderStyle;

  /// Individual border styles (if different from borderStyle)
  HyperBorderStyle? borderTopStyle;
  HyperBorderStyle? borderRightStyle;
  HyperBorderStyle? borderBottomStyle;
  HyperBorderStyle? borderLeftStyle;

  /// CSS `border-collapse` on a `<table>`. Defaults to
  /// [HyperBorderCollapse.collapse] (see enum doc — this deviates from the CSS
  /// initial value of `separate` to preserve HyperRender's grid rendering).
  HyperBorderCollapse borderCollapse;

  /// CSS `border-spacing` on a `<table>` (single value, px). Only applied when
  /// [borderCollapse] is [HyperBorderCollapse.separate]. Null means the UA
  /// default (2px) is used in separate mode. Per-axis spacing (two values) is
  /// not supported.
  double? borderSpacing;

  // ============================================
  // Text Properties
  // ============================================

  /// CSS color - INHERITABLE
  Color color;

  /// CSS font-size - INHERITABLE
  double fontSize;

  /// CSS font-weight - INHERITABLE
  FontWeight fontWeight;

  /// CSS font-style - INHERITABLE
  FontStyle fontStyle;

  /// CSS font-family - INHERITABLE
  String? fontFamily;

  /// CSS text-decoration
  TextDecoration? textDecoration;

  /// CSS text-decoration-color
  Color? textDecorationColor;

  /// CSS text-decoration-style
  TextDecorationStyle? textDecorationStyle;

  /// CSS line-height (as multiplier) - INHERITABLE
  double? lineHeight;

  /// CSS letter-spacing
  double? letterSpacing;

  /// CSS word-spacing
  double? wordSpacing;

  /// CSS text-align - INHERITABLE for block
  HyperTextAlign textAlign;

  /// CSS text-indent — horizontal indent (logical px) of the first line of a
  /// block. INHERITABLE per CSS. Null/0 means no indent.
  double? textIndent;

  /// CSS text-indent expressed as a **fraction** of the containing block's
  /// content width — `10%` is stored as `0.1`, NOT `10`. Like [widthPercent],
  /// resolved at layout time. INHERITABLE (same as [textIndent]).
  double? textIndentPercent;

  /// CSS vertical-align (for inline elements)
  HyperVerticalAlign verticalAlign;

  /// CSS text-transform
  String? textTransform;

  /// CSS white-space
  String? whiteSpace;

  /// CSS text-overflow
  TextOverflow? textOverflow;

  /// CSS word-break
  String? wordBreak;

  /// CSS overflow-wrap
  String? overflowWrap;

  /// CSS list-style-type: disc | circle | square | decimal | lower-alpha |
  /// upper-alpha | lower-roman | upper-roman | none
  String? listStyleType;

  /// CSS list-style-position: outside (default) | inside
  String? listStylePosition;

  /// CSS text-shadow
  List<Shadow>? textShadow;

  /// CSS box-shadow
  List<BoxShadow>? boxShadow;

  /// CSS filter (blur, brightness, etc.)
  ui.ImageFilter? filter;

  /// CSS backdrop-filter
  ui.ImageFilter? backdropFilter;

  // ============================================
  // Background Properties
  // ============================================

  /// CSS background-color
  Color? backgroundColor;

  /// CSS background-gradient
  Gradient? backgroundGradient;

  /// CSS background-image URL (simplified)
  String? backgroundImage;

  /// CSS background-size
  String? backgroundSize;

  /// CSS background-repeat: repeat | repeat-x | repeat-y | no-repeat | space | round
  String? backgroundRepeat;

  /// CSS background-position: top | center | bottom | left | right | "x y"
  String? backgroundPosition;

  /// CSS object-fit: cover | contain | fill | none | scale-down
  ///
  /// Applies to replaced elements (`<img>`, `<video>`). Controls how the
  /// content is resized to fit its container. Not CSS-inheritable.
  String? objectFit;

  /// CSS aspect-ratio (e.g. 16/9 → 1.778, auto → null)
  double? aspectRatio;

  // ============================================
  // Layout Properties
  // ============================================

  /// CSS display
  DisplayType display;

  /// CSS overflow-x
  HyperOverflow overflowX;

  /// CSS overflow-y
  HyperOverflow overflowY;

  /// CSS position (simplified). Only `relative` changes rendering; every other
  /// value lays out as `static`. Not inherited.
  String position;

  /// CSS `top`. Null means `auto`. Lengths only; not inherited.
  double? insetTop;

  /// CSS `right`. Null means `auto`. Lengths only; not inherited.
  double? insetRight;

  /// CSS `bottom`. Null means `auto`. Lengths only; not inherited.
  double? insetBottom;

  /// CSS `left`. Null means `auto`. Lengths only; not inherited.
  double? insetLeft;

  /// How far `position: relative` moves this element from its in-flow place.
  ///
  /// [Offset.zero] unless the element is `relative`. `top` wins over `bottom`.
  /// `left` wins over `right`, except that in a right-to-left context ([rtl])
  /// `right` wins, per CSS 2.1 §9.4.3.
  Offset relativeOffset({bool rtl = false}) {
    if (position != 'relative') return Offset.zero;
    final dy = insetTop ?? (insetBottom == null ? 0.0 : -insetBottom!);
    final fromLeft = insetLeft;
    final fromRight = insetRight == null ? null : -insetRight!;
    final dx = (rtl ? (fromRight ?? fromLeft) : (fromLeft ?? fromRight)) ?? 0.0;
    return Offset(dx, dy);
  }

  /// CSS float (left, right, none)
  HyperFloat float;

  /// CSS clear (left, right, both, none)
  HyperClear clear;

  /// CSS z-index
  int? zIndex;

  /// CSS direction (text direction)
  HyperTextDirection? hyperDirection;

  /// Whether the text direction is right-to-left
  bool get isRtl => hyperDirection == HyperTextDirection.rtl;

  // ============================================
  // Transform Properties
  // ============================================

  /// CSS transform matrix (computed from transform property)
  Matrix4? transform;

  /// CSS opacity
  double opacity;

  // ============================================
  // Animation Properties
  // ============================================

  /// CSS transition property
  HyperTransition? transition;

  /// CSS animation name
  String? animationName;

  /// CSS animation duration (in milliseconds)
  int? animationDuration;

  /// CSS animation timing function
  HyperTimingFunction animationTimingFunction;

  /// Parameters for parameterized animation timing functions
  /// (`cubic-bezier(...)` / `steps(...)`), null for keyword functions
  HyperTimingParams? animationTimingParams;

  /// CSS animation delay (in milliseconds)
  int? animationDelay;

  /// CSS animation iteration count (null means infinite)
  int? animationIterationCount;

  /// CSS animation direction
  HyperAnimationDirection animationDirection;

  /// CSS animation fill mode
  HyperAnimationFillMode animationFillMode;

  /// CSS animation play state
  HyperAnimationPlayState animationPlayState;

  // ============================================
  // Table-specific Properties
  // ============================================

  /// colspan attribute
  int colspan;

  /// rowspan attribute
  int rowspan;

  // ============================================
  // CSS Custom Properties (variables)
  // ============================================

  /// CSS custom properties defined on this element (--name: value)
  /// Also contains inherited custom properties from parent elements.
  Map<String, String> customProperties = {};

  // ============================================
  // Grid Layout Properties
  // ============================================

  /// CSS grid-template-columns (e.g. "1fr 2fr auto")
  String? gridTemplateColumns;

  /// CSS grid-template-rows
  String? gridTemplateRows;

  /// CSS grid-auto-flow ("row" | "column" | "dense")
  String? gridAutoFlow;

  /// CSS grid-column-start for grid items
  int gridColumnStart = 0;

  /// CSS grid-column-end for grid items
  int gridColumnEnd = 0;

  /// CSS grid-row-start for grid items
  int gridRowStart = 0;

  /// CSS grid-row-end for grid items
  int gridRowEnd = 0;

  /// CSS grid-column span shorthand
  int gridColumnSpan = 1;

  /// CSS grid-row span shorthand
  int gridRowSpan = 1;

  /// CSS justify-items (for grid containers)
  JustifyContent justifyItems = JustifyContent.flexStart;

  /// CSS align-content (for grid/flex containers)
  JustifyContent alignContent = JustifyContent.flexStart;

  // ============================================
  // Flexbox Properties
  // ============================================

  /// CSS flex-direction - defines main axis direction
  FlexDirection flexDirection;

  /// CSS justify-content - alignment along main axis
  JustifyContent justifyContent;

  /// CSS align-items - alignment along cross axis
  AlignItems alignItems;

  /// CSS flex-wrap - whether flex items wrap
  FlexWrap flexWrap;

  /// CSS gap - shorthand for row-gap and column-gap
  double? gap;

  /// CSS row-gap - gap between rows in flex/grid
  double? rowGap;

  /// CSS column-gap - gap between columns in flex/grid
  double? columnGap;

  /// CSS flex-grow - how much a flex item should grow
  double? flexGrow;

  /// CSS flex-shrink - how much a flex item should shrink
  double? flexShrink;

  /// CSS flex-basis - initial size of flex item
  double? flexBasis;

  /// CSS align-self - override align-items for specific item
  AlignItems? alignSelf;

  // ============================================
  // Constructor
  // ============================================

  ComputedStyle({
    this.width,
    this.height,
    this.minWidth,
    this.maxWidth,
    this.minHeight,
    this.maxHeight,
    this.widthPercent,
    this.maxWidthPercent,
    this.minWidthPercent,
    this.flexBasisPercent,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.borderWidth = EdgeInsets.zero,
    this.borderColor,
    this.borderRadius,
    this.borderStyle = HyperBorderStyle.solid,
    this.borderTopStyle,
    this.borderRightStyle,
    this.borderBottomStyle,
    this.borderLeftStyle,
    this.borderCollapse = HyperBorderCollapse.collapse,
    this.borderSpacing,
    this.color = const Color(0xFF1F2937),
    this.fontSize = 16.0,
    this.fontWeight = FontWeight.normal,
    this.fontStyle = FontStyle.normal,
    this.fontFamily,
    this.textDecoration,
    this.textDecorationColor,
    this.textDecorationStyle,
    this.lineHeight,
    this.letterSpacing,
    this.wordSpacing,
    this.textAlign = HyperTextAlign.left,
    this.textIndent,
    this.textIndentPercent,
    this.verticalAlign = HyperVerticalAlign.baseline,
    this.textTransform,
    this.whiteSpace,
    this.textOverflow,
    this.wordBreak,
    this.overflowWrap,
    this.listStyleType,
    this.listStylePosition,
    this.textShadow,
    this.boxShadow,
    this.filter,
    this.backdropFilter,
    this.backgroundColor,
    this.backgroundGradient,
    this.backgroundImage,
    this.backgroundSize,
    this.backgroundRepeat,
    this.backgroundPosition,
    this.objectFit,
    this.aspectRatio,
    this.display = DisplayType.inline,
    this.overflowX = HyperOverflow.visible,
    this.overflowY = HyperOverflow.visible,
    this.position = 'static',
    this.insetTop,
    this.insetRight,
    this.insetBottom,
    this.insetLeft,
    this.boxSizing = HyperBoxSizing.contentBox,
    this.marginLeftAuto = false,
    this.marginRightAuto = false,
    this.float = HyperFloat.none,
    this.clear = HyperClear.none,
    this.zIndex,
    this.hyperDirection,
    this.transform,
    this.opacity = 1.0,
    this.transition,
    this.animationName,
    this.animationDuration,
    this.animationTimingFunction = HyperTimingFunction.ease,
    this.animationTimingParams,
    this.animationDelay,
    this.animationIterationCount,
    this.animationDirection = HyperAnimationDirection.normal,
    this.animationFillMode = HyperAnimationFillMode.none,
    this.animationPlayState = HyperAnimationPlayState.running,
    this.colspan = 1,
    this.rowspan = 1,
    this.flexDirection = FlexDirection.row,
    this.justifyContent = JustifyContent.flexStart,
    this.alignItems = AlignItems.stretch,
    this.flexWrap = FlexWrap.nowrap,
    this.gap,
    this.rowGap,
    this.columnGap,
    this.flexGrow,
    this.flexShrink,
    this.flexBasis,
    this.alignSelf,
  }) {
    // Validate non-negative dimensions
    if (fontSize < 0) {
      throw ArgumentError.value(fontSize, 'fontSize', 'must be non-negative');
    }
    if (width != null && width! < 0) {
      throw ArgumentError.value(width, 'width', 'must be non-negative');
    }
    if (height != null && height! < 0) {
      throw ArgumentError.value(height, 'height', 'must be non-negative');
    }
    if (minWidth != null && minWidth! < 0) {
      throw ArgumentError.value(minWidth, 'minWidth', 'must be non-negative');
    }
    if (maxWidth != null && maxWidth! < 0) {
      throw ArgumentError.value(maxWidth, 'maxWidth', 'must be non-negative');
    }
    if (minHeight != null && minHeight! < 0) {
      throw ArgumentError.value(minHeight, 'minHeight', 'must be non-negative');
    }
    if (maxHeight != null && maxHeight! < 0) {
      throw ArgumentError.value(maxHeight, 'maxHeight', 'must be non-negative');
    }
    if (opacity < 0 || opacity > 1) {
      throw ArgumentError.value(opacity, 'opacity', 'must be between 0 and 1');
    }
  }

  /// Inherit inheritable properties from parent
  ///
  /// Properties like color, font-family are inherited from parent Node
  /// margin, padding are NOT inherited
  ///
  /// Properties that were explicitly set on this element (via [markExplicitlySet])
  /// are NOT overwritten — matching CSS cascade behaviour.
  void inheritFrom(ComputedStyle parent) {
    // Text properties that inherit — only if not explicitly set on this element
    if (!isExplicitlySet('color')) color = parent.color;
    if (!isExplicitlySet('font-size')) fontSize = parent.fontSize;
    if (!isExplicitlySet('font-weight')) fontWeight = parent.fontWeight;
    if (!isExplicitlySet('font-style')) fontStyle = parent.fontStyle;
    if (!isExplicitlySet('font-family')) fontFamily = parent.fontFamily;
    if (!isExplicitlySet('line-height')) lineHeight = parent.lineHeight;
    if (!isExplicitlySet('letter-spacing')) {
      letterSpacing = parent.letterSpacing;
    }
    if (!isExplicitlySet('word-spacing')) wordSpacing = parent.wordSpacing;
    if (!isExplicitlySet('text-align')) textAlign = parent.textAlign;
    if (!isExplicitlySet('text-indent')) {
      textIndent = parent.textIndent;
      textIndentPercent = parent.textIndentPercent;
    }
    if (!isExplicitlySet('white-space')) whiteSpace = parent.whiteSpace;
    if (!isExplicitlySet('text-transform')) {
      textTransform = parent.textTransform;
    }

    // CSS direction is inheritable
    hyperDirection ??= parent.hyperDirection;

    // CSS custom properties are inherited — merge parent's into this element's map
    // (child-defined properties take priority over parent's)
    final merged = Map<String, String>.from(parent.customProperties);
    merged.addAll(customProperties);
    customProperties = merged;

    // Note: margin, padding, border DO NOT inherit
  }

  /// Convert to Flutter TextStyle
  TextStyle toTextStyle() {
    return TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      fontFamily: fontFamily,
      decoration: textDecoration,
      decorationColor: textDecorationColor,
      decorationStyle: textDecorationStyle,
      // Use the author-specified line-height; null → font's natural metrics,
      // which matches how flutter_html / RichText behaves.
      height: lineHeight,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      shadows: textShadow,
      overflow: textOverflow,
    );
  }

  /// Create a copy with modifications
  ComputedStyle copyWith({
    // Box model
    double? width,
    double? height,
    double? minWidth,
    double? maxWidth,
    double? minHeight,
    double? maxHeight,
    double? widthPercent,
    double? maxWidthPercent,
    double? minWidthPercent,
    double? flexBasisPercent,
    EdgeInsets? margin,
    EdgeInsets? padding,
    EdgeInsets? borderWidth,
    Color? borderColor,
    BorderRadius? borderRadius,
    HyperBorderStyle? borderStyle,
    HyperBorderStyle? borderTopStyle,
    HyperBorderStyle? borderRightStyle,
    HyperBorderStyle? borderBottomStyle,
    HyperBorderStyle? borderLeftStyle,
    HyperBorderCollapse? borderCollapse,
    double? borderSpacing,
    // Text
    Color? color,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    String? fontFamily,
    TextDecoration? textDecoration,
    Color? textDecorationColor,
    TextDecorationStyle? textDecorationStyle,
    double? lineHeight,
    double? letterSpacing,
    double? wordSpacing,
    HyperTextAlign? textAlign,
    double? textIndent,
    double? textIndentPercent,
    HyperVerticalAlign? verticalAlign,
    String? textTransform,
    String? whiteSpace,
    TextOverflow? textOverflow,
    String? wordBreak,
    String? overflowWrap,
    String? listStyleType,
    String? listStylePosition,
    List<Shadow>? textShadow,
    List<BoxShadow>? boxShadow,
    ui.ImageFilter? filter,
    ui.ImageFilter? backdropFilter,
    // Background
    Color? backgroundColor,
    Gradient? backgroundGradient,
    String? backgroundImage,
    String? backgroundSize,
    String? backgroundRepeat,
    String? backgroundPosition,
    String? objectFit,
    double? aspectRatio,
    // Layout
    DisplayType? display,
    HyperOverflow? overflowX,
    HyperOverflow? overflowY,
    String? position,
    double? insetTop,
    double? insetRight,
    double? insetBottom,
    double? insetLeft,
    HyperBoxSizing? boxSizing,
    bool? marginLeftAuto,
    bool? marginRightAuto,
    HyperFloat? float,
    HyperClear? clear,
    int? zIndex,
    HyperTextDirection? hyperDirection,
    // Transform / visual
    Matrix4? transform,
    double? opacity,
    // Animation
    HyperTransition? transition,
    String? animationName,
    int? animationDuration,
    HyperTimingFunction? animationTimingFunction,
    HyperTimingParams? animationTimingParams,
    int? animationDelay,
    int? animationIterationCount,
    HyperAnimationDirection? animationDirection,
    HyperAnimationFillMode? animationFillMode,
    HyperAnimationPlayState? animationPlayState,
    // Table
    int? colspan,
    int? rowspan,
    // Flexbox
    FlexDirection? flexDirection,
    JustifyContent? justifyContent,
    AlignItems? alignItems,
    FlexWrap? flexWrap,
    double? gap,
    double? rowGap,
    double? columnGap,
    double? flexGrow,
    double? flexShrink,
    double? flexBasis,
    AlignItems? alignSelf,
    // Grid
    String? gridTemplateColumns,
    String? gridTemplateRows,
    String? gridAutoFlow,
    int? gridColumnStart,
    int? gridColumnEnd,
    int? gridRowStart,
    int? gridRowEnd,
    int? gridColumnSpan,
    int? gridRowSpan,
    JustifyContent? justifyItems,
    JustifyContent? alignContent,
    // Custom properties
    Map<String, String>? customProperties,
  }) {
    final result = ComputedStyle(
      width: width ?? this.width,
      height: height ?? this.height,
      minWidth: minWidth ?? this.minWidth,
      maxWidth: maxWidth ?? this.maxWidth,
      minHeight: minHeight ?? this.minHeight,
      maxHeight: maxHeight ?? this.maxHeight,
      widthPercent: widthPercent ?? this.widthPercent,
      maxWidthPercent: maxWidthPercent ?? this.maxWidthPercent,
      minWidthPercent: minWidthPercent ?? this.minWidthPercent,
      flexBasisPercent: flexBasisPercent ?? this.flexBasisPercent,
      margin: margin ?? this.margin,
      padding: padding ?? this.padding,
      borderWidth: borderWidth ?? this.borderWidth,
      borderColor: borderColor ?? this.borderColor,
      borderRadius: borderRadius ?? this.borderRadius,
      borderStyle: borderStyle ?? this.borderStyle,
      borderTopStyle: borderTopStyle ?? this.borderTopStyle,
      borderRightStyle: borderRightStyle ?? this.borderRightStyle,
      borderBottomStyle: borderBottomStyle ?? this.borderBottomStyle,
      borderLeftStyle: borderLeftStyle ?? this.borderLeftStyle,
      borderCollapse: borderCollapse ?? this.borderCollapse,
      borderSpacing: borderSpacing ?? this.borderSpacing,
      color: color ?? this.color,
      fontSize: fontSize ?? this.fontSize,
      fontWeight: fontWeight ?? this.fontWeight,
      fontStyle: fontStyle ?? this.fontStyle,
      fontFamily: fontFamily ?? this.fontFamily,
      textDecoration: textDecoration ?? this.textDecoration,
      textDecorationColor: textDecorationColor ?? this.textDecorationColor,
      textDecorationStyle: textDecorationStyle ?? this.textDecorationStyle,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      wordSpacing: wordSpacing ?? this.wordSpacing,
      textAlign: textAlign ?? this.textAlign,
      textIndent: textIndent ?? this.textIndent,
      textIndentPercent: textIndentPercent ?? this.textIndentPercent,
      verticalAlign: verticalAlign ?? this.verticalAlign,
      textTransform: textTransform ?? this.textTransform,
      whiteSpace: whiteSpace ?? this.whiteSpace,
      textOverflow: textOverflow ?? this.textOverflow,
      wordBreak: wordBreak ?? this.wordBreak,
      overflowWrap: overflowWrap ?? this.overflowWrap,
      listStyleType: listStyleType ?? this.listStyleType,
      listStylePosition: listStylePosition ?? this.listStylePosition,
      textShadow: textShadow ?? this.textShadow,
      boxShadow: boxShadow ?? this.boxShadow,
      filter: filter ?? this.filter,
      backdropFilter: backdropFilter ?? this.backdropFilter,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      backgroundImage: backgroundImage ?? this.backgroundImage,
      backgroundSize: backgroundSize ?? this.backgroundSize,
      backgroundRepeat: backgroundRepeat ?? this.backgroundRepeat,
      backgroundPosition: backgroundPosition ?? this.backgroundPosition,
      objectFit: objectFit ?? this.objectFit,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      display: display ?? this.display,
      overflowX: overflowX ?? this.overflowX,
      overflowY: overflowY ?? this.overflowY,
      position: position ?? this.position,
      insetTop: insetTop ?? this.insetTop,
      insetRight: insetRight ?? this.insetRight,
      insetBottom: insetBottom ?? this.insetBottom,
      insetLeft: insetLeft ?? this.insetLeft,
      boxSizing: boxSizing ?? this.boxSizing,
      marginLeftAuto: marginLeftAuto ?? this.marginLeftAuto,
      marginRightAuto: marginRightAuto ?? this.marginRightAuto,
      float: float ?? this.float,
      clear: clear ?? this.clear,
      zIndex: zIndex ?? this.zIndex,
      hyperDirection: hyperDirection ?? this.hyperDirection,
      transform: transform ?? this.transform,
      opacity: opacity ?? this.opacity,
      transition: transition ?? this.transition,
      animationName: animationName ?? this.animationName,
      animationDuration: animationDuration ?? this.animationDuration,
      animationTimingFunction:
          animationTimingFunction ?? this.animationTimingFunction,
      animationTimingParams:
          animationTimingParams ?? this.animationTimingParams,
      animationDelay: animationDelay ?? this.animationDelay,
      animationIterationCount:
          animationIterationCount ?? this.animationIterationCount,
      animationDirection: animationDirection ?? this.animationDirection,
      animationFillMode: animationFillMode ?? this.animationFillMode,
      animationPlayState: animationPlayState ?? this.animationPlayState,
      colspan: colspan ?? this.colspan,
      rowspan: rowspan ?? this.rowspan,
      flexDirection: flexDirection ?? this.flexDirection,
      justifyContent: justifyContent ?? this.justifyContent,
      alignItems: alignItems ?? this.alignItems,
      flexWrap: flexWrap ?? this.flexWrap,
      gap: gap ?? this.gap,
      rowGap: rowGap ?? this.rowGap,
      columnGap: columnGap ?? this.columnGap,
      flexGrow: flexGrow ?? this.flexGrow,
      flexShrink: flexShrink ?? this.flexShrink,
      flexBasis: flexBasis ?? this.flexBasis,
      alignSelf: alignSelf ?? this.alignSelf,
    );
    // Preserve CSS cascade tracking: properties explicitly set on this element
    // must not be overwritten by inheritFrom() on the result. Without this,
    // every property copied via copyWith() appears "not explicitly set" and gets
    // overridden by parent styles — breaking the CSS specificity cascade.
    result._explicitlySet.addAll(_explicitlySet);

    // Copy non-constructor grid fields and custom properties
    result.gridTemplateColumns =
        gridTemplateColumns ?? this.gridTemplateColumns;
    result.gridTemplateRows = gridTemplateRows ?? this.gridTemplateRows;
    result.gridAutoFlow = gridAutoFlow ?? this.gridAutoFlow;
    result.gridColumnStart = gridColumnStart ?? this.gridColumnStart;
    result.gridColumnEnd = gridColumnEnd ?? this.gridColumnEnd;
    result.gridRowStart = gridRowStart ?? this.gridRowStart;
    result.gridRowEnd = gridRowEnd ?? this.gridRowEnd;
    result.gridColumnSpan = gridColumnSpan ?? this.gridColumnSpan;
    result.gridRowSpan = gridRowSpan ?? this.gridRowSpan;
    result.justifyItems = justifyItems ?? this.justifyItems;
    result.alignContent = alignContent ?? this.alignContent;
    result.customProperties =
        customProperties ?? Map<String, String>.from(this.customProperties);
    return result;
  }

  /// Default style matching browser defaults with improved readability.
  ///
  /// Declared as `static final` (not a getter) so it is constructed exactly
  /// once. The resolver compares against this instance 5 times per element;
  /// a getter would silently allocate a fresh object on every comparison,
  /// creating thousands of short-lived ComputedStyle instances for large docs.
  static final ComputedStyle defaultStyle = ComputedStyle(
    lineHeight: 1.5, // Better readability than browser default 1.0
  );
}
