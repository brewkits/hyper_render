// `package:flutter/material.dart` is deprecated from Flutter 3.47 (moved to
// `material_ui`), but this package supports Flutter >=3.10 where that package
// does not exist, so the import must stay.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../model/computed_style.dart';

/// Builds a [Border] from [style]'s border widths, mapping zero-width sides
/// to [BorderSide.none].
///
/// A `BorderSide(width: 0, style: BorderStyle.solid)` is a hairline border in
/// Flutter and asserts when combined with a non-zero border radius, so sides
/// the CSS declared as `0px` must be omitted entirely (issue #12).
Border cssBorderFromStyle(ComputedStyle style) {
  final color = style.borderColor ?? Colors.transparent;
  BorderSide side(double width) =>
      width > 0 ? BorderSide(color: color, width: width) : BorderSide.none;
  return Border(
    top: side(style.borderWidth.top),
    right: side(style.borderWidth.right),
    bottom: side(style.borderWidth.bottom),
    left: side(style.borderWidth.left),
  );
}
