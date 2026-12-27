import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hyper_render/hyper_render.dart';
import 'ai_streaming_demo.dart';

String getActiveDemo() {
  try {
    final f = File('/tmp/active_demo.txt');
    if (f.existsSync()) {
      final val = f.readAsStringSync().trim();
      if (val.isNotEmpty) return val;
    }
  } catch (_) {}
  return 'float';
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DemoAutoPlayerApp());
}

class DemoAutoPlayerApp extends StatelessWidget {
  const DemoAutoPlayerApp({super.key});

  Widget _floatCard({
    required List<Color> colors,
    required IconData icon,
    required String label,
  }) {
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 44),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0F172A);
    return MaterialApp(
      title: 'HyperRender 1.15 Showcase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          primary: const Color(0xFF2563EB),
          surface: const Color(0xFFFFFFFF),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        appBarTheme: const AppBarTheme(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: AutoPlayerHost(demoName: getActiveDemo()),
    );
  }
}

class AutoPlayerHost extends StatefulWidget {
  final String demoName;
  const AutoPlayerHost({super.key, required this.demoName});

  @override
  State<AutoPlayerHost> createState() => _AutoPlayerHostState();
}

class _AutoPlayerHostState extends State<AutoPlayerHost> {
  final ScrollController _scrollController = ScrollController();
  final HyperViewerController _viewerController = HyperViewerController();
  Timer? _scrollTimer;

  ScrollController get _activeController =>
      widget.demoName == 'performance'
          ? _viewerController.scrollController
          : _scrollController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _startContinuousScroll();
      });
    });
  }

  void _startContinuousScroll() {
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 32), (timer) {
      final ctrl = _activeController;
      if (!ctrl.hasClients) return;
      final max = ctrl.position.maxScrollExtent;
      if (max <= 0) return;

      final current = ctrl.offset;
      if (current >= max) {
        ctrl.jumpTo(0);
      } else {
        final step = widget.demoName == 'performance' ? 5.0 : 2.0;
        ctrl.jumpTo((current + step).clamp(0.0, max));
      }
    });
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scrollController.dispose();
    _viewerController.dispose();
    super.dispose();
  }

  Widget _floatCard({
    required List<Color> colors,
    required IconData icon,
    required String label,
  }) {
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 44),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.demoName == 'ai_streaming') {
      return const AiStreamingDemo(autoStart: true);
    }

    final String title;
    final String badge;
    final Color accent;
    final String htmlContent;
    var mode = HyperRenderMode.sync;

    switch (widget.demoName) {
      case 'ruby':
        title = 'Ruby & CJK Typography';
        badge = 'W3C RUBY';
        accent = const Color(0xFF2563EB);
        htmlContent = '''
<div style="font-family: sans-serif; padding: 20px 18px; line-height: 1.9; color: #0F172A;">
  <div style="background: #0F172A; color: #FFFFFF; padding: 18px 20px; border-radius: 14px; margin-bottom: 18px;">
    <p style="font-size: 11px; letter-spacing: 1.5px; color: #38BDF8; font-weight: bold; margin: 0 0 6px 0;">CJK &amp; KINSOKU ENGINE</p>
    <h2 style="font-size: 22px; color: #FFFFFF; margin: 0 0 6px 0; line-height: 1.25;">Ruby &amp; Furigana Precision</h2>
    <p style="font-size: 13px; color: #CBD5E1; margin: 0; line-height: 1.5;">Centered base-glyph annotations with Kinsoku line-breaking rules and crisp baseline alignment.</p>
  </div>

  <div style="background: #FFFFFF; padding: 20px; border-radius: 14px; border: 1px solid #E2E8F0; border-left: 4px solid #2563EB; margin-bottom: 16px;">
    <p style="font-size: 11px; font-weight: bold; color: #2563EB; letter-spacing: 1px; margin: 0 0 10px 0;">JAPANESE FURIGANA</p>
    <p style="font-size: 24px; margin: 10px 0; line-height: 2.1;">
      <ruby>漢<rt style="font-size: 11px; color: #2563EB;">かん</rt>字<rt style="font-size: 11px; color: #2563EB;">じ</rt></ruby>の<ruby>読<rt style="font-size: 11px; color: #2563EB;">よ</rt></ruby>み<ruby>方<rt style="font-size: 11px; color: #2563EB;">かた</rt></ruby>を<ruby>表<rt style="font-size: 11px; color: #2563EB;">ひょう</rt>示<rt style="font-size: 11px; color: #2563EB;">じ</rt></ruby>します。
    </p>
    <p style="font-size: 22px; margin: 12px 0; line-height: 2.1;">
      <ruby>超<rt style="font-size: 11px; color: #0284C7;">ちょう</rt>高<rt style="font-size: 11px; color: #0284C7;">こう</rt>速<rt style="font-size: 11px; color: #0284C7;">そく</rt></ruby>レンダリングエンジン <ruby>HyperRender<rt style="font-size: 10px; color: #0284C7;">ハイパー</rt></ruby>
    </p>
    <p style="font-size: 20px; margin: 12px 0 4px 0; line-height: 2.1; color: #334155;">
      <ruby>吾<rt style="font-size: 10px; color: #64748B;">わが</rt>輩<rt style="font-size: 10px; color: #64748B;">はい</rt></ruby>は<ruby>猫<rt style="font-size: 10px; color: #64748B;">ねこ</rt></ruby>である。<ruby>名<rt style="font-size: 10px; color: #64748B;">な</rt>前<rt style="font-size: 10px; color: #64748B;">まえ</rt></ruby>はまだ<ruby>無<rt style="font-size: 10px; color: #64748B;">な</rt></ruby>い。
    </p>
  </div>

  <div style="background: #FFFBEB; padding: 18px 20px; border-radius: 14px; border: 1px solid #FDE68A; border-left: 4px solid #D97706; margin-bottom: 16px;">
    <p style="font-size: 11px; font-weight: bold; color: #B45309; letter-spacing: 1px; margin: 0 0 10px 0;">CHINESE PINYIN</p>
    <p style="font-size: 25px; margin: 6px 0; line-height: 2.1; color: #78350F;">
      <ruby>東<rt style="font-size: 12px; color: #B45309;">dōng</rt>京<rt style="font-size: 12px; color: #B45309;">jīng</rt></ruby>、<ruby>北<rt style="font-size: 12px; color: #B45309;">běi</rt>京<rt style="font-size: 12px; color: #B45309;">jīng</rt></ruby>、<ruby>臺<rt style="font-size: 12px; color: #B45309;">tái</rt>北<rt style="font-size: 12px; color: #B45309;">běi</rt></ruby>
    </p>
    <p style="font-size: 13px; color: #92400E; margin: 6px 0 0 0; line-height: 1.5;">
      Inline annotation tracks adapt cleanly across font sizes, dark themes, and mixed Latin + CJK paragraphs.
    </p>
  </div>

  <div style="background: #F1F5F9; padding: 14px 18px; border-radius: 12px; border: 1px solid #E2E8F0;">
    <p style="font-size: 13px; color: #475569; margin: 0; line-height: 1.6;">
      <b>Ideal for:</b> language-learning readers, e-books, manga viewers, dictionaries, and bilingual publishing apps.
    </p>
  </div>
</div>
''';
        break;

      case 'selection':
        title = 'Continuous Text Selection';
        badge = 'NO CRASH';
        accent = const Color(0xFF0D9488);
        htmlContent = '''
<div style="font-family: sans-serif; padding: 20px 18px; line-height: 1.65; color: #0F172A;">
  <div style="background: #0F172A; color: #FFFFFF; padding: 18px 20px; border-radius: 14px; margin-bottom: 16px;">
    <p style="font-size: 11px; letter-spacing: 1.5px; color: #2DD4BF; font-weight: bold; margin: 0 0 6px 0;">SINGLE RENDEROBJECT</p>
    <h2 style="font-size: 22px; color: #FFFFFF; margin: 0 0 6px 0;">Crash-Free Selection</h2>
    <p style="font-size: 13px; color: #CBD5E1; margin: 0;">Select smoothly across headings, paragraphs, callouts, and table cells without multi-widget selection failures.</p>
  </div>

  <div style="background: #EFF6FF; border: 1px solid #BFDBFE; border-left: 4px solid #2563EB; padding: 14px 16px; margin-bottom: 16px; border-radius: 12px;">
    <p style="font-size: 13px; font-weight: bold; color: #1D4ED8; margin: 0 0 4px 0;">Cross-Block Selection</p>
    <p style="font-size: 14px; color: #1E3A8A; margin: 0;">Long-press anywhere in this callout, drag across the structured table below, and continue into the summary card with native handles intact.</p>
  </div>

  <table style="width: 100%; border-collapse: collapse; margin: 14px 0; border: 1px solid #CBD5E1;">
    <tr style="background-color: #1E293B;">
      <th style="background-color: #1E293B; color: #FFFFFF; padding: 10px 12px; text-align: left; font-size: 13px;">Capability</th>
      <th style="background-color: #1E293B; color: #FFFFFF; padding: 10px 12px; text-align: left; font-size: 13px;">HyperRender</th>
    </tr>
    <tr style="background-color: #FFFFFF;">
      <td style="padding: 10px 12px; border-top: 1px solid #E2E8F0; font-size: 13px;"><b>Paragraphs + Headings</b></td>
      <td style="padding: 10px 12px; border-top: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 13px;">Continuous</td>
    </tr>
    <tr style="background-color: #F8FAFC;">
      <td style="padding: 10px 12px; border-top: 1px solid #E2E8F0; font-size: 13px;"><b>Across Table Cells</b></td>
      <td style="padding: 10px 12px; border-top: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 13px;">Supported</td>
    </tr>
    <tr style="background-color: #FFFFFF;">
      <td style="padding: 10px 12px; border-top: 1px solid #E2E8F0; font-size: 13px;"><b>Long Documents</b></td>
      <td style="padding: 10px 12px; border-top: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 13px;">Virtualized Mode</td>
    </tr>
  </table>

  <blockquote style="background: #F0FDF4; border-left: 4px solid #16A34A; margin: 16px 0; padding: 14px 16px; border-radius: 10px; color: #166534; font-size: 14px;">
    "One unified text coordinate space means drag-to-select feels like a real browser, even inside complex editorial articles."
  </blockquote>

  <div style="background: #1E293B; color: #E2E8F0; padding: 14px 16px; border-radius: 10px; font-family: monospace; font-size: 12px; line-height: 1.6; margin-bottom: 16px;">
    HyperViewer(html: doc, selectable: true)
  </div>

  <div style="background: #FFFFFF; border: 1px solid #E2E8F0; border-radius: 12px; padding: 16px; margin-bottom: 16px;">
    <h3 style="color: #0F172A; font-size: 15px; margin: 0 0 8px 0;">Copy-Ready Editorial Content</h3>
    <p style="color: #334155; font-size: 14px; margin: 0 0 10px 0;">
      Readers expect native copy, share, and dictionary lookup across headings, rich inline spans, links, and table cells. HyperRender computes one unified selection range across the entire document.
    </p>
    <p style="color: #475569; font-size: 13.5px; margin: 0;">
      Works on Android, iOS, macOS, Windows, Linux, and Web/WASM with zero platform-view overhead.
    </p>
  </div>

  <div style="background: #FFFBEB; border: 1px solid #FDE68A; border-left: 4px solid #D97706; border-radius: 12px; padding: 14px 16px;">
    <p style="color: #92400E; font-size: 13px; margin: 0;"><b>Long-doc safe:</b> Switch to <code>HyperRenderMode.virtualized</code> for book-length chapters and AI transcripts.</p>
  </div>
</div>
''';
        break;

      case 'table':
        title = 'W3C 2-Pass Smart Tables';
        badge = 'COLSPAN / ROWSPAN';
        accent = const Color(0xFF2563EB);
        htmlContent = '''
<div style="font-family: sans-serif; padding: 20px 18px; line-height: 1.55; color: #0F172A;">
  <div style="background: #0F172A; color: #FFFFFF; padding: 18px 20px; border-radius: 14px; margin-bottom: 16px;">
    <p style="font-size: 11px; letter-spacing: 1.5px; color: #60A5FA; font-weight: bold; margin: 0 0 6px 0;">W3C LAYOUT ALGORITHM</p>
    <h2 style="font-size: 22px; color: #FFFFFF; margin: 0 0 6px 0;">Smart Table Engine</h2>
    <p style="font-size: 13px; color: #CBD5E1; margin: 0;">Full colspan, rowspan, border-collapse, dark-theme contrast, and 2-pass column sizing.</p>
  </div>

  <table style="width: 100%; border-collapse: collapse; margin: 12px 0; border: 1px solid #CBD5E1;">
    <tr style="background-color: #1D4ED8;">
      <th colspan="3" style="background-color: #1D4ED8; color: #FFFFFF; text-align: center; font-size: 14px; padding: 12px;">HyperRender 1.15 Feature Matrix</th>
    </tr>
    <tr style="background-color: #1E293B;">
      <th style="background-color: #1E293B; color: #FFFFFF; text-align: left; padding: 10px 12px; font-size: 12px;">Module</th>
      <th style="background-color: #1E293B; color: #FFFFFF; text-align: left; padding: 10px 12px; font-size: 12px;">Capability</th>
      <th style="background-color: #1E293B; color: #FFFFFF; text-align: left; padding: 10px 12px; font-size: 12px;">Status</th>
    </tr>
    <tr style="background-color: #FFFFFF;">
      <td rowspan="2" style="padding: 10px 12px; border: 1px solid #E2E8F0; font-weight: bold; font-size: 12px; color: #1D4ED8; background-color: #EFF6FF;">Layout</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">CSS Float Left / Right</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 12px;">Native IFC</td>
    </tr>
    <tr style="background-color: #F8FAFC;">
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Flexbox &amp; CSS Grid</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 12px;">Built-in</td>
    </tr>
    <tr style="background-color: #FFFFFF;">
      <td rowspan="2" style="padding: 10px 12px; border: 1px solid #E2E8F0; font-weight: bold; font-size: 12px; color: #7C3AED; background-color: #F5F3FF;">Content</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">CJK Ruby / Furigana</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 12px;">Kinsoku</td>
    </tr>
    <tr style="background-color: #F8FAFC;">
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Inline SVG &amp; Code</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 12px;">Built-in</td>
    </tr>
    <tr style="background-color: #FFFFFF;">
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-weight: bold; font-size: 12px; color: #0F766E; background-color: #F0FDFA;">AI / LLM</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Token Streaming</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; color: #059669; font-weight: bold; font-size: 12px;">Ready</td>
    </tr>
  </table>

  <div style="background: #F1F5F9; padding: 14px 16px; border-radius: 12px; border: 1px solid #E2E8F0; margin-top: 14px; margin-bottom: 16px;">
    <p style="font-size: 13px; color: #334155; margin: 0; line-height: 1.55;">
      Merged cells never draw stray inner gridlines. Borders, cell backgrounds, and text-decoration styles follow browser rules.
    </p>
  </div>

  <h3 style="color: #0F172A; font-size: 15px; margin: 14px 0 8px 0;">Regional Support Matrix</h3>
  <table style="width: 100%; border-collapse: collapse; border: 1px solid #CBD5E1; margin-bottom: 16px;">
    <tr style="background-color: #0F766E;">
      <th style="background-color: #0F766E; color: #FFFFFF; text-align: left; padding: 10px 12px; font-size: 12px;">Script</th>
      <th style="background-color: #0F766E; color: #FFFFFF; text-align: left; padding: 10px 12px; font-size: 12px;">Annotation</th>
      <th style="background-color: #0F766E; color: #FFFFFF; text-align: left; padding: 10px 12px; font-size: 12px;">Line Break</th>
    </tr>
    <tr style="background-color: #FFFFFF;">
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;"><b>Japanese</b></td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Furigana</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Kinsoku</td>
    </tr>
    <tr style="background-color: #F8FAFC;">
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;"><b>Chinese</b></td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Pinyin / Zhuyin</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Kinsoku</td>
    </tr>
    <tr style="background-color: #FFFFFF;">
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;"><b>Latin / RTL</b></td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Inline spans</td>
      <td style="padding: 10px 12px; border: 1px solid #E2E8F0; font-size: 12px;">Word wrap</td>
    </tr>
  </table>

  <div style="background: #FFFFFF; border: 1px solid #E2E8F0; border-left: 4px solid #2563EB; padding: 14px 16px; border-radius: 10px;">
    <p style="font-size: 13px; color: #334155; margin: 0;"><b>2-pass sizing:</b> columns balance automatically for wide descriptions and compact status badges without horizontal overflow.</p>
  </div>
</div>
''';
        break;

      case 'comparison':
        title = 'Architecture Overview';
        badge = 'ENGINE';
        accent = const Color(0xFF059669);
        htmlContent = '''
<div style="font-family: sans-serif; padding: 20px 18px; line-height: 1.6; color: #0F172A;">
  <div style="background: #0F172A; color: #FFFFFF; padding: 18px 20px; border-radius: 14px; margin-bottom: 16px;">
    <p style="font-size: 11px; letter-spacing: 1.5px; color: #4ADE80; font-weight: bold; margin: 0 0 6px 0;">ARCHITECTURE COMPARISON</p>
    <h2 style="font-size: 22px; color: #FFFFFF; margin: 0 0 6px 0;">RenderObject vs Widget Tree</h2>
    <p style="font-size: 13px; color: #CBD5E1; margin: 0;">Design differences that shape layout accuracy, selection, and long-document scaling.</p>
  </div>

  <div style="background: #FFFFFF; border: 1px solid #BBF7D0; border-top: 4px solid #16A34A; border-radius: 14px; padding: 16px 18px; margin-bottom: 14px;">
    <p style="font-size: 12px; font-weight: bold; color: #15803D; letter-spacing: 0.8px; margin: 0 0 8px 0;">HYPERRENDER 1.15</p>
    <p style="color: #14532D; margin: 6px 0; font-size: 13.5px;"><b>Core:</b> Custom inline formatting RenderObject</p>
    <p style="color: #14532D; margin: 6px 0; font-size: 13.5px;"><b>CSS Float:</b> Text wraps left &amp; right around floats</p>
    <p style="color: #14532D; margin: 6px 0; font-size: 13.5px;"><b>Selection:</b> Unified across blocks &amp; tables</p>
    <p style="color: #14532D; margin: 6px 0; font-size: 13.5px;"><b>Typography:</b> CJK Ruby, Furigana &amp; Kinsoku</p>
    <p style="color: #14532D; margin: 6px 0; font-size: 13.5px;"><b>Platforms:</b> Android, iOS, Web/WASM, Desktop</p>
    <p style="color: #14532D; margin: 6px 0 0 0; font-size: 13.5px;"><b>Security:</b> XSS sanitization enabled by default</p>
  </div>

  <div style="background: #FFFFFF; border: 1px solid #FECACA; border-top: 4px solid #DC2626; border-radius: 14px; padding: 16px 18px; margin-bottom: 14px;">
    <p style="font-size: 12px; font-weight: bold; color: #B91C1C; letter-spacing: 0.8px; margin: 0 0 8px 0;">TYPICAL WIDGET-TREE RENDERERS</p>
    <p style="color: #7F1D1D; margin: 6px 0; font-size: 13.5px;"><b>Core:</b> Deeply nested Column / Row / RichText widgets</p>
    <p style="color: #7F1D1D; margin: 6px 0; font-size: 13.5px;"><b>CSS Float:</b> Elements stack vertically instead of wrapping</p>
    <p style="color: #7F1D1D; margin: 6px 0; font-size: 13.5px;"><b>Selection:</b> Breaks or lags across block boundaries</p>
    <p style="color: #7F1D1D; margin: 6px 0 0 0; font-size: 13.5px;"><b>CJK Ruby:</b> Limited or missing Kinsoku rules</p>
  </div>

  <div style="background: #EFF6FF; border: 1px solid #BFDBFE; border-radius: 12px; padding: 14px 16px;">
    <p style="font-size: 13px; color: #1E3A8A; margin: 0;"><b>Drop-in compat:</b> import <code>hyper_render/compat/flutter_html.dart</code> to migrate existing screens in one line.</p>
  </div>
</div>
''';
        break;

      case 'performance':
        title = 'Virtualized Long Docs';
        badge = 'VIRTUALIZED';
        accent = const Color(0xFF7C3AED);
        mode = HyperRenderMode.virtualized;
        final buf = StringBuffer();
        buf.write('<div style="font-family: sans-serif; padding: 18px 16px; color: #0F172A;">');
        buf.write('''
<div style="background: #0F172A; color: #FFFFFF; padding: 18px 20px; border-radius: 14px; margin-bottom: 16px;">
  <p style="font-size: 11px; letter-spacing: 1.5px; color: #C084FC; font-weight: bold; margin: 0 0 6px 0;">HYPER_RENDER_MODE.VIRTUALIZED</p>
  <h2 style="font-size: 21px; color: #FFFFFF; margin: 0 0 6px 0;">60-Section Streamed Document</h2>
  <p style="font-size: 13px; color: #CBD5E1; margin: 0;">Only visible sections are built and painted while scrolling smoothly through long articles.</p>
</div>
''');
        final colors = ['#2563EB', '#0D9488', '#7C3AED', '#D97706', '#059669'];
        final tags = ['LAYOUT', 'PARSER', 'TABLE', 'RUBY', 'STREAM'];
        for (int i = 1; i <= 60; i++) {
          final c = colors[(i - 1) % colors.length];
          final t = tags[(i - 1) % tags.length];
          final bg = i % 2 == 0 ? '#FFFFFF' : '#F8FAFC';
          buf.write('''
<div style="background: $bg; border: 1px solid #E2E8F0; border-left: 4px solid $c; padding: 12px 14px; margin-bottom: 10px; border-radius: 10px;">
  <p style="font-size: 11px; font-weight: bold; color: $c; letter-spacing: 0.8px; margin: 0 0 4px 0;">$t &bull; SECTION $i OF 60</p>
  <p style="font-size: 13.5px; color: #334155; margin: 0; line-height: 1.5;">Chunked virtualized rendering paints only the active viewport window, keeping scroll responsive for books, logs, and AI transcripts.</p>
</div>
''');
        }
        buf.write('</div>');
        htmlContent = buf.toString();
        break;

      case 'float':
      default:
        title = 'CSS Float Layout';
        badge = 'W3C IFC';
        accent = const Color(0xFF2563EB);
        htmlContent = '''
<div style="font-family: sans-serif; padding: 20px 18px; line-height: 1.65; color: #0F172A;">
  <div style="background: #0F172A; color: #FFFFFF; padding: 18px 20px; border-radius: 14px; margin-bottom: 18px;">
    <p style="font-size: 11px; letter-spacing: 1.5px; color: #38BDF8; font-weight: bold; margin: 0 0 6px 0;">EDITORIAL LAYOUT</p>
    <h2 style="font-size: 22px; color: #FFFFFF; margin: 0 0 6px 0;">CSS Float Wrapping</h2>
    <p style="font-size: 13px; color: #CBD5E1; margin: 0;">Real magazine-style text flow around left and right floated figures, just like a browser.</p>
  </div>

  <h3 style="color: #1D4ED8; font-size: 16px; margin: 0 0 10px 0;">Float Left Artwork</h3>
  <img src="float-left" style="float: left; width: 112px; height: 112px; margin: 4px 14px 8px 0;" />
  <p style="font-size: 14px; color: #334155; margin: 0 0 10px 0;">
    Paragraph copy flows smoothly beside the floated artwork on the left. Once the lines clear the bottom edge of the figure, text naturally expands back to the full container width with zero overlap.
  </p>
  <p style="font-size: 14px; color: #334155; margin: 0 0 14px 0;">
    HyperRender implements W3C inline formatting context float placement natively inside a single Flutter RenderObject, giving news readers and e-book apps true magazine columns.
  </p>
  <div style="clear: both; height: 16px;"></div>

  <h3 style="color: #7C3AED; font-size: 16px; margin: 0 0 10px 0;">Float Right Figure</h3>
  <img src="float-right" style="float: right; width: 112px; height: 112px; margin: 4px 0 8px 14px;" />
  <p style="font-size: 14px; color: #334155; margin: 0 0 10px 0;">
    Right-floated elements clip the line measure dynamically on every wrapped row. Both sides stay balanced with crisp margins and clean editorial typography.
  </p>
  <p style="font-size: 14px; color: #334155; margin: 0 0 14px 0;">
    Combine left and right floats with <b>clear: both</b>, tables, inline SVG, and continuous text selection without spawning a WebView.
  </p>
  <div style="clear: both; height: 16px;"></div>

  <div style="background: #EFF6FF; border: 1px solid #BFDBFE; border-left: 4px solid #2563EB; border-radius: 12px; padding: 14px 16px;">
    <p style="font-size: 13px; color: #1E3A8A; margin: 0;"><b>W3C Float Carryover:</b> floats stay active across multiple sibling paragraphs until cleared or passed vertically.</p>
  </div>
</div>
''';
        break;
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  letterSpacing: -0.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: accent.withValues(alpha: 0.6)),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
      body: mode == HyperRenderMode.virtualized
          ? HyperViewer(
              html: htmlContent,
              selectable: true,
              controller: _viewerController,
              mode: HyperRenderMode.virtualized,
            )
          : SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 72),
                child: HyperViewer(
                  html: htmlContent,
                  selectable: true,
                  mode: HyperRenderMode.sync,
                  widgetBuilder: (node) {
                    if (node is AtomicNode && node.tagName == 'img') {
                      if (node.src == 'float-left') {
                        return _floatCard(
                          colors: const [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
                          icon: Icons.landscape_rounded,
                          label: 'FLOAT LEFT',
                        );
                      }
                      if (node.src == 'float-right') {
                        return _floatCard(
                          colors: const [Color(0xFF6D28D9), Color(0xFFC026D3)],
                          icon: Icons.auto_awesome_mosaic_rounded,
                          label: 'FLOAT RIGHT',
                        );
                      }
                    }
                    return null;
                  },
                ),
              ),
            ),
    );
  }
}
