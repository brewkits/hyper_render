# Changelog — hyper_render_html

## 1.7.2

- Silence the `package:flutter/material.dart` deprecation reported by Flutter 3.50 analysis, as the root package did in 1.14.3. No behaviour change.

## 1.7.1

- Requires `hyper_render_core: ^1.14.1`.
- Split large styled and single-child wrappers into virtualized sections while retaining ancestor attributes and parent links for CSS resolution. Semantic article containers use block defaults. Decorations and vertical spacing repeat at section boundaries.

## [1.7.0] - 2026-08-22

### 🚀 Update
- Bump `hyper_render_core` dependency to `^1.7.0`.
- Synchronized release with HyperRender 1.7.0 core engine.

## [1.6.0] - 2026-07-26

### 🚀 Update
- Bump `hyper_render_core` dependency to `^1.6.0` to support multi-platform constraints.

### 🐛 Bug Fixes
- **`<p>&nbsp;</p>`-style text nodes could be silently replaced with a plain space**: the whitespace-only text-node check used `text.trim().isEmpty`, which also matches U+00A0 (`&nbsp;`). Now uses `hyper_render_core`'s `isCssWhitespaceOnly`, matching CSS's actual whitespace definition (space/tab/LF/CR/FF only).
- **Flutter Web crash parsing `@keyframes` `transform`**: `css_parser.dart` used a negative-lookbehind regex (`(?<![XY])translate\(…`) for `translate()`/`scale()` that throws `Invalid regular expression` on Flutter Web / older Safari. Removed (it was redundant — `translate\(` already excludes `translateX(`/`translateY(`). Matches the same fix in the root package's `default_css_parser.dart`.

## [1.5.1] - 2026-07-05

### 🐛 Packaging Fix
- Republished without the dev-only `dependency_overrides` block that slipped into the 1.5.0 archive and broke pub.dev dependency resolution (`pub get` could not find the local `../hyper_render_core` path). **No code changes** from 1.5.0.

## [1.5.0] - 2026-07-05

### ✨ New CSS Features
- `@keyframes` parsing now extracts `color` and `background-color` declarations into `HyperKeyframe.color`/`backgroundColor` (via `StyleResolver.parseCssColor`), enabling animatable colors.

### 🏗️ Maintenance
- Updated `hyper_render_core` dependency to `^1.5.0`

## [1.4.0] - 2026-06-24

### 🐛 Bug Fixes
- `html_adapter.dart` no longer shares a mutable default `ComputedStyle` instance across unrelated nodes — each tag now gets its own `.copyWith()`.

### 🏗️ Maintenance
- Updated `hyper_render_core` dependency to `^1.4.0`

## [1.3.4] - 2026-06-04

### 🏗️ Maintenance
- Updated `hyper_render_core` dependency to `^1.3.4`

## [1.3.3] - 2026-06-04

### ✨ New CSS Features
- **CSS Attribute Selectors**: Added full support for attribute selectors in CSS parsing and matching rules:
  - Presence: `[attr]`
  - Exact match: `[attr="value"]`
  - Starts with prefix: `[attr^="value"]`
  - Ends with suffix: `[attr$="value"]`
  - Substring match: `[attr*="value"]`
  - Whitespace-separated word: `[attr~="value"]`
  - Hyphen-separated prefix: `[attr|="value"]`

### 🏗️ Maintenance
- Updated `hyper_render_core` dependency to `^1.3.3`

## [1.3.2] - 2026-05-19

### 🔒 Security

- **`HtmlAdapter` URL scheme gate (defence-in-depth)** — `<img src>` and `<a href>` are now routed through `UrlSafety.isSafe` (from `hyper_render_core`) **after** `_resolveUrl` runs. Even when callers bypass `HtmlSanitizer` (calling `HtmlAdapter().parse(...)` directly, or rendering with `sanitize: false`), `javascript:`, `vbscript:`, `file:`, `mhtml:`, `about:`, `data:image/svg`, and control-character smuggling variants now collapse to inert `#` (links) or `''` (images). Mirrors the same gate the Markdown and Delta adapters already applied.

### 🚀 Performance

- **`HtmlAdapter.extractCss` regex fast-path** — for inputs ≥ 32 KB or with no `<style` tag at all (the common Markdown/Delta case), `extractCss` skips the full html5lib parse on the UI thread and uses a focused regex. Saves 50–300 ms on a 200 KB document on a mid-range Android, eliminating the synchronous parse stall that occurred on every initial render. Small inputs continue to use the full DOM parser for fidelity.

### 🧪 Tests

- **+29 tests added** across `html_url_safety_test`, `css_parser_test`, `extract_css_perf_test`. Covers scheme blocklist, smuggling, multiple `<style>` blocks, case-insensitive matching, fast-path threshold behaviour, comma/class/id selectors, keyframes round-trip.

## [1.3.1] - 2026-05-14

### 🏗️ Maintenance
- Updated `hyper_render_core` dependency to `^1.3.1`

## [1.3.0] - 2026-05-03

### ✨ New Features
- **HTML tag coverage**: Full support for `h4`–`h6`, `section`, `article`, `main`, `aside`, `header`, `footer`, `nav`, `figure`, `figcaption`, `dl`/`dt`/`dd`, `summary`, `u`, `s`, `del`, `ins`, `small`, `q`, `cite`, `abbr`, `time`, `sup`, `sub`, `var`, `kbd`, `samp`, `bdi`, `bdo`, `dfn`, `wbr`
- **`display: none`**: Elements with `display: none` are now correctly skipped — no more `[edit]` links leaking from Wikipedia-style HTML
- **`<pre>` / code blocks**: Inline code and code blocks now render via `CodeBlockWidget`
- **`<hr>`**: Renders as a styled `BlockNode` with a border instead of a `LineBreakNode`
- **CSS Grid**: `display: grid` with row/column track sizing, `gap`, and span support
- **RTL/BiDi**: `direction: rtl` for Arabic, Hebrew, and Persian content

### 🐛 Bug Fixes
- **Whitespace preservation**: Whitespace-only text nodes between inline elements no longer dropped — fixes missing spaces between `<span>` siblings
- **`appendChild` for top-level nodes**: Fixed parent reference not being set for top-level nodes added to the document root
- **Shared `ComputedStyle` mutation**: `_defaultStyles` map now returns `.copyWith()` copies — prevents cross-node style bleed
- **Link XSS**: `javascript:`, `vbscript:`, and `data:` hrefs are sanitized and blocked
- **`<details>`/`<summary>`**: Fixed double-render issue on expanded details elements
- **`@override` analyzer warning**: `parseKeyframes()` no longer carries `@override` annotation — `flutter analyze` reports 0 issues
- **CSS float class detection**: `_containsFloatChild` now detects Bootstrap/Tailwind float class patterns

### 🔬 Tests
- Added regression tests for `display:none`, `<pre>`, whitespace handling

## [1.2.0] - 2026-03-30

- Initial release: HTML → UDT adapter with CSS float, Flexbox, table colspan/rowspan, ruby, XSS sanitization
