<div align="center">

# hyper_render_core

**Single-`RenderObject` layout & Universal Document Tree (UDT) core engine for HyperRender**

[![pub.dev](https://img.shields.io/pub/v/hyper_render_core?style=flat-square&color=02569B&label=pub.dev)](https://pub.dev/packages/hyper_render_core)
[![pub points](https://img.shields.io/pub/points/hyper_render_core?style=flat-square&color=0D9488&label=pub%20points)](https://pub.dev/packages/hyper_render_core/score)
[![CI](https://img.shields.io/github/actions/workflow/status/brewkits/hyper_render/analyze.yml?branch=main&style=flat-square&label=CI)](https://github.com/brewkits/hyper_render/actions)
[![License](https://img.shields.io/badge/License-MIT-2563EB?style=flat-square)](https://opensource.org/licenses/MIT)

</div>

---

Core rendering engine for [HyperRender](https://pub.dev/packages/hyper_render) — the single `RenderObject` that drives CSS float layout, crash-free text selection, and CJK/Furigana typography in Flutter.

Most apps should depend on [`hyper_render`](https://pub.dev/packages/hyper_render) instead, which bundles everything. Use this package directly if you need the engine without the HTML/Markdown parsers, or if you are building a parser plugin.

---

## Installation

```yaml
dependencies:
  hyper_render_core: ^1.15.2
```

---

## AI & LLM Streaming Architecture

HyperRender Core provides low-level streaming controllers and syntax auto-repair engines for AI chat:

```dart
import 'package:hyper_render_core/hyper_render_core.dart';

final controller = HyperStreamingController(
  throttleDuration: Duration(milliseconds: 16), // 60 FPS aligned for typical chat-length streams
  maxThrottleDuration: Duration(milliseconds: 200), // ceiling the interval backs off to
);
// The notification interval widens automatically once the buffer passes
// 10,000 / 50,000 characters, bounding total reparse cost over a long
// stream's lifetime — most chat-length responses never leave the 16ms tier.

// Append tokens or bind to streams:
controller.bindStream(myTokenStream);

// Syntax Auto-Repair:
final safeMarkdown = StreamSyntaxNormalizer.normalizeMarkdown(controller.text);
```

---

## Usage

### Build a document and render it

```dart
import 'package:hyper_render_core/hyper_render_core.dart';

final document = DocumentNode(children: [
  BlockNode(tagName: 'h1', children: [TextNode(text: 'Hello World')]),
  BlockNode(tagName: 'p', children: [
    TextNode(text: 'Welcome to '),
    InlineNode(tagName: 'strong', children: [TextNode(text: 'HyperRender')]),
    TextNode(text: '!'),
  ]),
]);

HyperRenderWidget(document: document)
```

### Plug in an HTML parser

```dart
import 'package:hyper_render_core/hyper_render_core.dart';
import 'package:hyper_render_html/hyper_render_html.dart';

final document = HtmlContentParser().parse('<h1>Hello</h1><p>World</p>');

HyperRenderWidget(document: document)
```

### Custom tag plugins

Register a `HyperNodePlugin` to render arbitrary HTML tags as Flutter widgets:

```dart
class MyCardPlugin implements HyperNodePlugin {
  @override List<String> get tagNames => ['my-card'];
  @override bool get isInline => false; // true = flows with text

  @override
  Widget? buildWidget(UDTNode node, HyperPluginBuildContext ctx) {
    return Card(child: Text(node.textContent));
  }
}

HyperRenderWidget(
  document: document,
  pluginRegistry: HyperPluginRegistry()..register(MyCardPlugin()),
)
```

---

## UDT Node Types

| Type | Description |
|------|-------------|
| `DocumentNode` | Root container |
| `BlockNode` | Block-level element (`div`, `p`, `h1`–`h6`, `ul`, `ol`, …) |
| `InlineNode` | Inline element (`span`, `a`, `strong`, `em`, …) |
| `TextNode` | Text content |
| `AtomicNode` | Non-text inline (`img`, `video`) |
| `RubyNode` | Ruby / Furigana annotation |
| `TableNode` / `TableRowNode` / `TableCellNode` | Table structure |
| `DetailsNode` | Interactive `<details>`/`<summary>` |
| `LineBreakNode` | `<br>` |

---

## Plugin Interfaces

Implement these to extend the engine:

| Interface | Purpose |
|-----------|---------|
| `ContentParser` | HTML, Markdown, or Delta parsing |
| `CodeHighlighter` | Syntax highlighting for `<code>` / `<pre>` |
| `CssParserInterface` | CSS stylesheet parsing |
| `ImageClipboardHandler` | Image copy / share |

---

## HyperRender Ecosystem

| Package | Description |
|---------|-------------|
| [hyper_render](https://pub.dev/packages/hyper_render) | Main package — `HyperViewer` widget, HTML + Markdown rendering |
| **[hyper_render_core](https://pub.dev/packages/hyper_render_core)** | **Core engine: UDT model, `RenderHyperBox`, plugin API** ← you are here |
| [hyper_render_html](https://pub.dev/packages/hyper_render_html) | HTML + CSS → UDT parser |
| [hyper_render_markdown](https://pub.dev/packages/hyper_render_markdown) | Markdown (GFM) → UDT parser |
| [hyper_render_highlight](https://pub.dev/packages/hyper_render_highlight) | Syntax highlighting for `<code>` / `<pre>` blocks |
| [hyper_render_epub](https://pub.dev/packages/hyper_render_epub) | EPUB 2/3 reader container & archive decoder *(opt-in)* |
| [hyper_render_clipboard](https://pub.dev/packages/hyper_render_clipboard) | Image copy / save / share *(opt-in)* |
| [hyper_render_math](https://pub.dev/packages/hyper_render_math) | LaTeX / MathML rendering *(opt-in)* |
| [hyper_render_devtools](https://pub.dev/packages/hyper_render_devtools) | Flutter DevTools inspector |

[Source](https://github.com/brewkits/hyper_render/tree/main/packages/hyper_render_core) · [Issues](https://github.com/brewkits/hyper_render/issues) · [Changelog](CHANGELOG.md)

---

## License

MIT — see [LICENSE](LICENSE).

---

<div align="center">

**[BrewKits](https://brewkits.dev)** &nbsp;·&nbsp; [HyperRender Monorepo](https://github.com/brewkits/hyper_render) &nbsp;·&nbsp; [pub.dev](https://pub.dev/packages/hyper_render_core) &nbsp;·&nbsp; [Live Playground](https://brewkits.github.io/hyper_render/)

</div>
