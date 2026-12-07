part of 'render_hyper_box.dart';

/// Parent data for children of RenderHyperBox
class HyperBoxParentData extends ContainerBoxParentData<RenderBox> {
  /// The source UDT node this child corresponds to
  UDTNode? sourceNode;

  /// The fragment this child corresponds to (for atomic elements)
  Fragment? fragment;

  /// Whether this child is a float element
  bool isFloat = false;

  /// Float direction (left or right)
  HyperFloat floatDirection = HyperFloat.none;

  /// The computed rect after float layout
  Rect? floatRect;
}

/// Float area that text must flow around
class _FloatArea {
  final Rect rect;
  final HyperFloat direction;
  final String? imageSrc;

  _FloatArea({required this.rect, required this.direction, this.imageSrc});
}

/// Describes a float element whose visual area extends beyond the bottom of a
/// virtualized section boundary.
///
/// Produced by [RenderHyperBox.danglingFloats] after layout and consumed by the
/// next section's [RenderHyperBox] via [RenderHyperBox.initialFloats], so that
/// text in Chunk N+1 correctly indents alongside a float that began in Chunk N.
///
/// ### Why parse-time dimensions are used
/// The carryover is computed from float-fragment dimensions already resolved
/// during the layout of Chunk N — no additional image-load is required.
/// For lazy-loaded images whose dimensions are not yet known, [width] will be
/// zero and the carryover will have no effect on Chunk N+1 (safe default).
class FloatCarryover {
  /// Whether this float is on the left or right edge.
  final HyperFloat direction;

  /// Width of the float element in logical pixels.
  final double width;

  /// The height of the float that overhangs into the next section (logical px).
  ///
  /// This equals `float.rect.bottom − naturalTextHeight` for the originating
  /// chunk, where `naturalTextHeight` is the content height without the float
  /// extension.
  final double overhangHeight;

  /// Vertical pixel offset into the original float image that has already been
  /// painted by the previous section.
  ///
  /// When rendering this carryover in the next section, the painter should
  /// begin drawing from this offset into the source image to avoid repeating
  /// the already-visible top portion. Zero when the float is not image-based
  /// or when the full image should be rendered.
  final double imagePixelOffset;

  /// Source URL of the float image, used by the next section's painter to
  /// render the remaining portion of a carried-over float image.
  final String? imageSrc;

  const FloatCarryover({
    required this.direction,
    required this.width,
    required this.overhangHeight,
    this.imagePixelOffset = 0.0,
    this.imageSrc,
  });

  @override
  String toString() =>
      'FloatCarryover($direction, w=$width, overhang=$overhangHeight, imgOffset=$imagePixelOffset, src=$imageSrc)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FloatCarryover &&
          runtimeType == other.runtimeType &&
          direction == other.direction &&
          width == other.width &&
          overhangHeight == other.overhangHeight &&
          imagePixelOffset == other.imagePixelOffset &&
          imageSrc == other.imageSrc;

  @override
  int get hashCode => Object.hash(
        direction,
        width,
        overhangHeight,
        imagePixelOffset,
        imageSrc,
      );
}

/// Inline decoration info for painting background/border across line breaks
@immutable
class _InlineDecorationStyle {
  final Color? backgroundColor;
  final Gradient? backgroundGradient;
  final Color? borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final ui.ImageFilter? filter;
  final ui.ImageFilter? backdropFilter;

  const _InlineDecorationStyle({
    this.backgroundColor,
    this.backgroundGradient,
    this.borderColor,
    this.borderWidth = 0,
    this.borderRadius,
    this.boxShadow,
    this.filter,
    this.backdropFilter,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _InlineDecorationStyle &&
          runtimeType == other.runtimeType &&
          backgroundColor == other.backgroundColor &&
          backgroundGradient == other.backgroundGradient &&
          borderColor == other.borderColor &&
          borderWidth == other.borderWidth &&
          borderRadius == other.borderRadius &&
          listEquals(boxShadow, other.boxShadow) &&
          filter == other.filter &&
          backdropFilter == other.backdropFilter;

  @override
  int get hashCode => Object.hash(
        backgroundColor,
        backgroundGradient,
        borderColor,
        borderWidth,
        borderRadius,
        Object.hashAll(boxShadow ?? []),
        filter,
        backdropFilter,
      );
}

/// Inline decoration info for painting background/border across line breaks
class _InlineDecoration {
  final UDTNode node;
  final List<Rect> rects;
  final _InlineDecorationStyle style;

  /// Whether `position: relative` moved this decoration.
  final bool moved;

  _InlineDecoration({
    required this.node,
    required this.rects,
    required this.style,
    this.moved = false,
  });
}

/// Block decoration info for painting border-left, background on block elements
class _BlockDecoration {
  final UDTNode node;

  /// Mutable only so `position: relative` can shift it after line layout.
  Rect rect;

  /// Whether `position: relative` moved this decoration.
  bool moved = false;
  final Color? backgroundColor;
  final Gradient? backgroundGradient;
  final Color? borderLeftColor;
  final double borderLeftWidth;

  /// Widths of all four sides, for a border without a left side.
  final EdgeInsets borderWidth;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final ui.ImageFilter? filter;
  final ui.ImageFilter? backdropFilter;

  /// Whether to draw all 4 sides (true) or only the left side (false, blockquote-style)
  final bool fullBorder;

  /// The border style for the full-box border (solid, dashed, dotted, double, etc.)
  final HyperBorderStyle borderStyle;

  _BlockDecoration({
    required this.node,
    required this.rect,
    this.backgroundColor,
    this.backgroundGradient,
    this.borderLeftColor,
    this.borderLeftWidth = 0,
    this.borderWidth = EdgeInsets.zero,
    this.borderRadius,
    this.boxShadow,
    this.filter,
    this.backdropFilter,
    this.fullBorder = false,
    this.borderStyle = HyperBorderStyle.solid,
  });
}

/// Cache key for [TextPainter] instances stored in [RenderHyperBox._textPainters].
///
/// Uses full value-equality across all style properties so that two fragments
/// with different visual styles never collide to the same cache slot.
/// Previously the cache used [Object.hash] → `int`, which has birthday-paradox
/// collision risk on documents with many distinct text styles (probability
/// reaches ~1% around √(2^32) ≈ 65K entries).  A struct key eliminates the
/// risk entirely at negligible memory cost (one object per distinct style).
@immutable
class _TextPainterKey {
  final String text;
  final double fontSize;
  final FontWeight? fontWeight;
  final FontStyle? fontStyle;
  final Color? color;
  final TextDecoration? decoration;
  final Color? decorationColor;
  final TextDecorationStyle? decorationStyle;
  final String? fontFamily;
  final double? lineHeight;
  final double? letterSpacing;
  final double? wordSpacing;
  final ui.TextDirection textDirection;

  /// System/host accessibility text scaling. Part of the key because
  /// [RenderHyperBox] shares one global TextPainter cache across every box —
  /// two viewers at different scales must not collide to the same painter,
  /// and a scale change must miss the cache so text is re-measured.
  /// [TextScaler.linear] and the platform scaler compare by value, so this
  /// participates in `==` correctly.
  final TextScaler textScaler;

  const _TextPainterKey({
    required this.text,
    required this.fontSize,
    required this.fontWeight,
    required this.fontStyle,
    required this.color,
    required this.decoration,
    required this.decorationColor,
    required this.decorationStyle,
    required this.fontFamily,
    required this.lineHeight,
    required this.letterSpacing,
    required this.wordSpacing,
    required this.textDirection,
    required this.textScaler,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _TextPainterKey &&
        other.text == text &&
        other.fontSize == fontSize &&
        other.fontWeight == fontWeight &&
        other.fontStyle == fontStyle &&
        other.color == color &&
        other.decoration == decoration &&
        other.decorationColor == decorationColor &&
        other.decorationStyle == decorationStyle &&
        other.fontFamily == fontFamily &&
        other.lineHeight == lineHeight &&
        other.letterSpacing == letterSpacing &&
        other.wordSpacing == wordSpacing &&
        other.textDirection == textDirection &&
        other.textScaler == textScaler;
  }

  @override
  int get hashCode => Object.hash(
        text,
        fontSize,
        fontWeight,
        fontStyle,
        color,
        decoration,
        decorationColor,
        decorationStyle,
        fontFamily,
        lineHeight,
        letterSpacing,
        wordSpacing,
        textDirection,
        textScaler,
      );
}

/// LRU Cache for TextPainter to prevent memory leak
///
/// Uses LinkedHashMap with access-order to automatically track LRU entries.
/// When capacity is exceeded, the least recently used entry is evicted.
class _LruCache<K, V> {
  final int _maxSize;
  final LinkedHashMap<K, V> _cache = LinkedHashMap<K, V>();
  final void Function(V)? _onEvict;

  _LruCache({required int maxSize, void Function(V)? onEvict})
      : _maxSize = maxSize,
        _onEvict = onEvict;

  V? get(K key) {
    final value = _cache.remove(key);
    if (value != null) {
      // Re-insert to move to end (most recently used)
      _cache[key] = value;
    }
    return value;
  }

  void put(K key, V value) {
    // Remove existing to update access order
    final existing = _cache.remove(key);
    if (existing != null) {
      _onEvict?.call(existing);
    }

    // Evict if at capacity
    while (_cache.length >= _maxSize) {
      final eldest = _cache.keys.first;
      final evicted = _cache.remove(eldest);
      if (evicted != null) {
        _onEvict?.call(evicted);
      }
    }

    _cache[key] = value;
  }

  bool containsKey(K key) => _cache.containsKey(key);

  void clear() {
    final onEvict = _onEvict;
    if (onEvict != null) {
      for (final value in _cache.values) {
        onEvict(value);
      }
    }
    _cache.clear();
  }

  int get length => _cache.length;
  int get maxSize => _maxSize;

  Iterable<V> get values => _cache.values;
}

/// Selection range for text
class HyperTextSelection {
  final int start;
  final int end;

  const HyperTextSelection({required this.start, required this.end});

  bool get isCollapsed => start == end;
  bool get isValid => start >= 0 && end >= start;

  HyperTextSelection copyWith({int? start, int? end}) {
    return HyperTextSelection(
      start: start ?? this.start,
      end: end ?? this.end,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HyperTextSelection &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end;

  @override
  int get hashCode => Object.hash(start, end);
}
