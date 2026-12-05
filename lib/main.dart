// Scam Shield: offline scam message + call protection for India.
// Tabs: Check • Protect • Learn.   English • हिंदी • मराठी

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
import 'strings.dart';

void main() => runApp(const ScamShieldApp());

const _brand = Color(0xFF3949AB);
const _scamColor = Color(0xFFD32F2F);
const _susColor = Color(0xFFEF6C00);
const _safeColor = Color(0xFF2E7D32);

// ---------------------------------------------------------------------------
// Bridge to the Android side (protection, permissions, shared text)
// ---------------------------------------------------------------------------
class Native {
  static const _ch = MethodChannel('scam_shield/native');

  static Future<String?> takePendingText() async {
    try {
      return await _ch.invokeMethod<String>('takePendingText');
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> status() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('status');
      return m ?? <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<T?> ask<T>(String method, [Map<String, dynamic>? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } catch (_) {
      return null;
    }
  }

  static Future<void> run(String method, [Map<String, dynamic>? args]) async {
    try {
      await _ch.invokeMethod(method, args);
    } catch (_) {}
  }
}

typedef Tr = String Function(String key);

class ScamShieldApp extends StatelessWidget {
  const ScamShieldApp({super.key});

  ThemeData _theme(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: _brand, brightness: b);
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
      appBarTheme: AppBarTheme(backgroundColor: scheme.surface, scrolledUnderElevation: 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scam Shield',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const RootPage(),
    );
  }
}

// ---------------------------------------------------------------------------
// Root: language, tabs, welcome screen, incoming shared text
// ---------------------------------------------------------------------------
class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> with WidgetsBindingObserver {
  String _lang = 'en';
  int _tab = 0;
  bool _ready = false;
  bool _showIntro = false;
  ScamModel? _model;
  String? _error;
  Map<String, dynamic> _status = {};
  final _checkKey = GlobalKey<CheckTabState>();

  String t(String key) => kText[_lang]![key] ?? kText['en']![key] ?? key;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    final s = await Native.status();
    final lang = s['lang'] as String?;
    if (!mounted) return;
    setState(() {
      _status = s;
      if (lang != null && kText.containsKey(lang)) _lang = lang;
      // Show the welcome screen on first launch (only when running on Android).
      _showIntro = s.isNotEmpty && s['onboarded'] != true;
      _ready = true;
    });
    try {
      final m = await ScamModel.load();
      if (!mounted) return;
      setState(() => _model = m);
      _takeShared();
    } catch (e) {
      if (mounted) setState(() => _error = 'Model failed to load: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _takeShared();
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final s = await Native.status();
    if (mounted) setState(() => _status = s);
  }

  /// A message shared to the app, selected in another app, or opened from an alert.
  Future<void> _takeShared() async {
    if (_model == null) return;
    final text = await Native.takePendingText();
    if (text == null || text.trim().isEmpty) return;
    setState(() {
      _tab = 0;
      _showIntro = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkKey.currentState?.checkText(text);
    });
  }

  void _setLang(String l) {
    setState(() => _lang = l);
    Native.run('setLang', {'lang': l});
  }

  void _finishIntro(bool setUp) {
    Native.run('setBool', {'key': 'onboarded', 'value': true});
    setState(() {
      _showIntro = false;
      if (setUp) _tab = 1;
    });
  }

  Widget _langPicker() => SegmentedButton<String>(
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: const [
          ButtonSegment(value: 'en', label: Text('EN')),
          ButtonSegment(value: 'hi', label: Text('हि')),
          ButtonSegment(value: 'mr', label: Text('म')),
        ],
        selected: {_lang},
        onSelectionChanged: (s) => _setLang(s.first),
      );

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_showIntro) {
      return IntroScreen(t: t, langPicker: _langPicker(), onDone: _finishIntro);
    }
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/icon.png', width: 28, height: 28, errorBuilder: (context, error, stack) => const Icon(Icons.shield)),
            const SizedBox(width: 10),
            Flexible(child: Text(t('title'), overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [Padding(padding: const EdgeInsets.only(right: 8), child: _langPicker())],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            CheckTab(
              key: _checkKey,
              model: _model,
              error: _error,
              t: t,
              status: _status,
              onOpenProtect: () => setState(() => _tab = 1),
            ),
            ProtectTab(t: t, status: _status, onChanged: _refresh),
            LearnTab(t: t, lang: _lang, onWhy: () => setState(() => _showIntro = true)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 1) _refresh();
        },
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.search), selectedIcon: const Icon(Icons.manage_search), label: t('tab_check')),
          NavigationDestination(
              icon: const Icon(Icons.shield_outlined), selectedIcon: const Icon(Icons.shield), label: t('tab_protect')),
          NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book), label: t('tab_learn')),
        ],
      ),
    );
  }
}

bool _messagesOn(Map<String, dynamic> s) =>
    s['listener'] == true && s['notifications'] != false && s['live_enabled'] != false;

// ---------------------------------------------------------------------------
// Welcome screen (first launch, and from Learn → "Why Scam Shield?")
// ---------------------------------------------------------------------------
class IntroScreen extends StatefulWidget {
  final Tr t;
  final Widget langPicker;
  final void Function(bool setUp) onDone;
  const IntroScreen({super.key, required this.t, required this.langPicker, required this.onDone});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _page = 0;
  static const _count = 4;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => _pages.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final tt = Theme.of(context).textTheme;
    final last = _page == _count - 1;

    Widget page(IconData icon, Color color, String title, Widget body) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
          child: Column(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(icon, size: 64, color: color),
              ),
              const SizedBox(height: 28),
              Text(title, textAlign: TextAlign.center, style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              body,
            ],
          ),
        );

    Widget para(String key) => Text(t(key), textAlign: TextAlign.center, style: tt.bodyLarge);

    Widget feature(IconData icon, String key) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: _brand),
              const SizedBox(width: 12),
              Expanded(child: Text(t(key), style: tt.bodyLarge)),
            ],
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  widget.langPicker,
                  const Spacer(),
                  if (!last) TextButton(onPressed: () => widget.onDone(false), child: Text(t('ob_skip'))),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  page(Icons.gpp_maybe_outlined, _scamColor, t('ob1_t'), para('ob1_b')),
                  page(
                    Icons.shield_outlined,
                    _brand,
                    t('ob2_t'),
                    Column(children: [
                      feature(Icons.sms_outlined, 'f_live'),
                      feature(Icons.call_outlined, 'f_calls'),
                      feature(Icons.campaign_outlined, 'f_alarm'),
                      feature(Icons.lightbulb_outline, 'f_explain'),
                      feature(Icons.translate, 'f_lang'),
                    ]),
                  ),
                  page(Icons.lock_outline, _safeColor, t('ob3_t'), para('ob3_b')),
                  page(Icons.verified_user_outlined, _brand, t('ob4_t'), para('ob4_b')),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _count; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? _brand : _brand.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                      onPressed: last ? () => widget.onDone(true) : _next,
                      child: Text(last ? t('ob_start') : t('ob_next')),
                    ),
                  ),
                  if (last) TextButton(onPressed: () => widget.onDone(false), child: Text(t('ob_later'))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 1: check a message
// ---------------------------------------------------------------------------
class CheckTab extends StatefulWidget {
  final ScamModel? model;
  final String? error;
  final Tr t;
  final Map<String, dynamic> status;
  final VoidCallback onOpenProtect;
  const CheckTab({
    super.key,
    required this.model,
    required this.error,
    required this.t,
    required this.status,
    required this.onOpenProtect,
  });

  @override
  State<CheckTab> createState() => CheckTabState();
}

class CheckTabState extends State<CheckTab> {
  final _controller = TextEditingController();
  Analysis? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Fill the box with [text] and check it right away.
  void checkText(String text) {
    _controller.text = text;
    _check();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      setState(() {
        _controller.text = data!.text!;
        _result = null;
      });
    }
  }

  void _check() {
    final m = widget.model;
    final text = _controller.text.trim();
    if (m == null || text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _result = analyze(m, text));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final tt = Theme.of(context).textTheme;
    final protected = _messagesOn(widget.status);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xFF3949AB), Color(0xFF5E35B1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.shield, color: Colors.white, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(t('check_head'),
                        style: tt.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(t('check_sub'), style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
              if (widget.status.isNotEmpty) ...[
                const SizedBox(height: 12),
                ActionChip(
                  onPressed: widget.onOpenProtect,
                  avatar: Icon(protected ? Icons.check_circle : Icons.error_outline,
                      size: 18, color: protected ? _safeColor : _susColor),
                  label: Text(protected ? t('prot_on') : t('prot_off')),
                  backgroundColor: Colors.white,
                  labelStyle: const TextStyle(color: Colors.black87),
                  side: BorderSide.none,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (widget.error != null) Text(widget.error!, style: const TextStyle(color: _scamColor)),
        TextField(
          controller: _controller,
          minLines: 5,
          maxLines: 10,
          onChanged: (_) {
            if (_result != null) setState(() => _result = null);
          },
          decoration: InputDecoration(hintText: widget.model == null ? t('loading') : t('hint')),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            IconButton.filledTonal(onPressed: _paste, icon: const Icon(Icons.content_paste), tooltip: t('paste')),
            const SizedBox(width: 4),
            IconButton(
              onPressed: () => setState(() {
                _controller.clear();
                _result = null;
              }),
              icon: const Icon(Icons.clear),
              tooltip: t('clear'),
            ),
            const Spacer(),
            FilledButton.icon(
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14)),
              onPressed: widget.model == null ? null : _check,
              icon: const Icon(Icons.search),
              label: Text(t('check')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_result != null) ResultCard(result: _result!, t: t),
        if (_result == null) ...[
          Row(
            children: [
              const Icon(Icons.tips_and_updates_outlined, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(t('share_tip'), style: tt.bodySmall)),
            ],
          ),
          const SizedBox(height: 14),
          Text(t('examples'), style: tt.titleSmall),
          const SizedBox(height: 6),
          for (final ex in kExamples)
            Card(
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.chat_bubble_outline, size: 20),
                title: Text(ex, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () => setState(() {
                  _controller.text = ex;
                  _result = null;
                }),
              ),
            ),
        ],
      ],
    );
  }
}

class ResultCard extends StatelessWidget {
  final Analysis result;
  final Tr t;
  const ResultCard({super.key, required this.result, required this.t});

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon, String label) = switch (result.verdict) {
      Verdict.scam => (_scamColor, Icons.dangerous, t('scam')),
      Verdict.suspicious => (_susColor, Icons.warning_amber_rounded, t('suspicious')),
      Verdict.safe => (_safeColor, Icons.verified_user, t('safe')),
    };
    final todo = switch (result.verdict) {
      Verdict.scam => ['do_scam1', 'do_scam2', 'do_scam3'],
      Verdict.suspicious => ['do_sus1', 'do_sus2', 'do_scam2'],
      Verdict.safe => ['do_safe1'],
    };
    final risk = result.scamProb.clamp(0.0, 1.0);
    final tt = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color, width: 2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: color,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label,
                      style: tt.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(t('confidence'), style: tt.labelLarge),
                    const Spacer(),
                    Text('${(risk * 100).round()}%', style: tt.labelLarge?.copyWith(color: color)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: risk,
                    minHeight: 10,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.15),
                  ),
                ),
                if (result.type != null) ...[
                  const SizedBox(height: 12),
                  Chip(
                    avatar: Icon(Icons.label_outline, size: 18, color: color),
                    label: Text('${t('type')}: ${t('t_${result.type}')}'),
                  ),
                ],
                const SizedBox(height: 12),
                Text(t('why'), style: tt.titleSmall),
                const SizedBox(height: 4),
                if (result.flags.isEmpty)
                  Text('• ${t('noflags')}')
                else
                  for (final f in result.flags)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.flag, size: 18, color: color),
                          const SizedBox(width: 8),
                          Expanded(child: Text(t(f))),
                        ],
                      ),
                    ),
                const SizedBox(height: 12),
                Text(t('todo'), style: tt.titleSmall),
                const SizedBox(height: 4),
                for (final d in todo)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check, size: 18, color: color),
                        const SizedBox(width: 8),
                        Expanded(child: Text(t(d))),
                      ],
                    ),
                  ),
                if (result.verdict != Verdict.safe) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: color),
                        onPressed: () => Native.run('dial', {'number': '1930'}),
                        icon: const Icon(Icons.call),
                        label: Text(t('call1930')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Native.run('openUrl', {'url': 'https://cybercrime.gov.in'}),
                        icon: const Icon(Icons.report_outlined),
                        label: Text(t('report_online')),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 2: protection (messages + calls + alerts)
// ---------------------------------------------------------------------------
class ProtectTab extends StatefulWidget {
  final Tr t;
  final Map<String, dynamic> status;
  final Future<void> Function() onChanged;
  const ProtectTab({super.key, required this.t, required this.status, required this.onChanged});

  @override
  State<ProtectTab> createState() => _ProtectTabState();
}

class _ProtectTabState extends State<ProtectTab> {
  final _blockCtrl = TextEditingController();
  final Map<String, bool> _local = {}; // switch changes shown before status refreshes

  @override
  void didUpdateWidget(covariant ProtectTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _local.clear();
  }

  @override
  void dispose() {
    _blockCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _s => widget.status;
  bool _b(String k, [bool d = false]) => _local[k] ?? (_s[k] as bool?) ?? d;
  int _i(String k) => (_s[k] as int?) ?? 0;

  Future<void> _set(String key, bool value) async {
    setState(() => _local[key] = value);
    await Native.run('setBool', {'key': key, 'value': value});
    await widget.onChanged();
  }

  void _snack(String key) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.t(key))));
  }

  Future<void> _testAlert() async {
    final r = await Native.ask<String>('testAlert');
    if (!mounted) return;
    _snack(switch (r) {
      'blocked' => 'test_blocked',
      'silent' => 'test_silent',
      _ => 'test_sent',
    });
  }

  Future<void> _block() async {
    final ok = await Native.ask<bool>('blockNumber', {'number': _blockCtrl.text});
    if (!mounted) return;
    if (ok == true) _blockCtrl.clear();
    FocusScope.of(context).unfocus();
    _snack(ok == true ? 'block_ok' : 'block_bad');
    await widget.onChanged();
  }

  Future<void> _afterSettings(String method) async {
    await Native.run(method);
    await Future<void>.delayed(const Duration(seconds: 1));
    await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final access = _b('listener');
    final alerts = _b('notifications', true);
    final live = _b('live_enabled', true);
    final msgOn = access && alerts && live;
    final callSupported = _b('call_supported');
    final callRole = _b('call_role');
    final callProtect = _b('call_protect', true);
    final callOn = callRole && callProtect;
    final needsAlertStep = ((_s['sdk'] as int?) ?? 0) >= 33;

    Widget statusTile(IconData icon, String label, bool on) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (on ? _safeColor : cs.outline).withValues(alpha: on ? 0.12 : 0.10),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(icon, color: on ? _safeColor : cs.outline),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: tt.titleSmall),
                      Text(on ? t('on') : t('off'),
                          style: tt.bodySmall?.copyWith(color: on ? _safeColor : cs.outline, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    Widget step(String title, String sub, bool done, VoidCallback onAllow) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? _safeColor : cs.outline),
          title: Text(title),
          subtitle: Text(sub),
          trailing: done
              ? Text(t('done'), style: const TextStyle(color: _safeColor))
              : FilledButton(onPressed: onAllow, child: Text(t('allow'))),
        );

    Widget sw(IconData icon, String title, String? sub, bool value, ValueChanged<bool>? onChanged) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(icon),
          title: Text(title),
          subtitle: sub == null ? null : Text(sub),
          value: value,
          onChanged: onChanged,
        );

    Widget section(IconData icon, String title, List<Widget> children) => Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(icon, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(title, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 6),
                ...children,
              ],
            ),
          ),
        );

    Widget stat(int value, String label, Color color) => Expanded(
          child: Column(
            children: [
              Text('$value', style: tt.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.bold)),
              Text(label, textAlign: TextAlign.center, style: tt.bodySmall),
            ],
          ),
        );

    return RefreshIndicator(
      onRefresh: widget.onChanged,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(children: [
            statusTile(Icons.sms_outlined, t('msg_prot'), msgOn),
            const SizedBox(width: 10),
            statusTile(Icons.call_outlined, t('call_prot'), callOn),
          ]),
          const SizedBox(height: 8),

          // Messages
          section(Icons.sms_outlined, t('msg_section'), [
            Text(t('live_desc'), style: tt.bodySmall),
            step(t('step_access'), t('step_access_sub'), access, () => _afterSettings('openListenerSettings')),
            if (!access) ...[
              Text(t('restricted'), style: tt.bodySmall),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Native.run('openAppSettings'),
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: Text(t('open_settings')),
                ),
              ),
            ],
            if (needsAlertStep)
              step(t('step_notif'), t('step_notif_sub'), alerts, () => _afterSettings('requestNotifications')),
            sw(Icons.power_settings_new, t('sw_live'), null, live, (v) => _set('live_enabled', v)),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(t('watch'), style: tt.labelLarge),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final (key, icon) in [
                  ('sms', Icons.sms_outlined),
                  ('whatsapp', Icons.chat_outlined),
                  ('telegram', Icons.send_outlined),
                ])
                  FilterChip(
                    avatar: Icon(icon, size: 18),
                    label: Text(t('w_$key')),
                    selected: _b('watch_$key', true),
                    onSelected: live ? (v) => _set('watch_$key', v) : null,
                  ),
              ],
            ),
            sw(Icons.notifications_paused_outlined, t('sw_sus'), t('sw_sus_sub'), _b('alert_suspicious', true),
                live ? (v) => _set('alert_suspicious', v) : null),
          ]),

          // Calls
          section(Icons.call_outlined, t('call_section'), [
            Text(t('call_desc'), style: tt.bodySmall),
            if (callSupported)
              step(t('call_step'), t('call_step_sub'), callRole, () => _afterSettings('requestCallRole'))
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(t('call_unsupported'), style: tt.bodySmall?.copyWith(color: _susColor)),
              ),
            sw(Icons.power_settings_new, t('sw_call'), null, callProtect, (v) => _set('call_protect', v)),
            if (callSupported)
              sw(Icons.volume_off_outlined, t('sw_silence'), t('sw_silence_sub'), _b('silence_risky'),
                  callProtect ? (v) => _set('silence_risky', v) : null),
            sw(Icons.videocam_outlined, t('sw_wa_calls'), t('sw_wa_calls_sub'), _b('watch_wa_calls', true),
                callProtect ? (v) => _set('watch_wa_calls', v) : null),
            const Divider(),
            Row(
              children: [
                const Icon(Icons.block, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text('${t('blocked_n')}: ${_i('blocked')}')),
                if (_i('blocked') > 0)
                  TextButton(
                    onPressed: () async {
                      await Native.run('clearBlocked');
                      await widget.onChanged();
                    },
                    child: Text(t('clear_all')),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _blockCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: t('block_hint'),
                      isDense: true,
                      prefixIcon: const Icon(Icons.dialpad),
                    ),
                    onSubmitted: (_) => _block(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(onPressed: _block, child: Text(t('block'))),
              ],
            ),
            const SizedBox(height: 8),
            Text(t('call_note'), style: tt.bodySmall?.copyWith(color: cs.outline)),
          ]),

          // Alerts
          section(Icons.campaign_outlined, t('sound_title'), [
            sw(Icons.volume_up_outlined, t('sw_sound'), t('sw_sound_sub'), _b('scam_sound', true),
                (v) => _set('scam_sound', v)),
            sw(Icons.repeat, t('sw_repeat'), t('sw_repeat_sub'), _b('scam_repeat'),
                _b('scam_sound', true) ? (v) => _set('scam_repeat', v) : null),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _testAlert,
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(t('test_alert')),
              ),
            ),
            const SizedBox(height: 6),
          ]),

          // Stats
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(t('stats'), style: tt.titleSmall)),
                      TextButton(
                        onPressed: () async {
                          await Native.run('resetStats');
                          await widget.onChanged();
                        },
                        child: Text(t('reset')),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      stat(_i('checked'), t('s_checked'), cs.primary),
                      stat(_i('scams'), t('s_scams'), _scamColor),
                      stat(_i('suspicious'), t('s_sus'), _susColor),
                      stat(_i('calls'), t('s_calls'), const Color(0xFF6A1B9A)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Privacy
          section(Icons.lock_outline, t('privacy'), [
            for (final k in ['priv1', 'priv2', 'priv3', 'priv4', 'priv5'])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check, size: 18, color: _safeColor),
                    const SizedBox(width: 8),
                    Expanded(child: Text(t(k))),
                  ],
                ),
              ),
            const SizedBox(height: 4),
          ]),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 3: learn about scams + help
// ---------------------------------------------------------------------------
class LearnTab extends StatelessWidget {
  final Tr t;
  final String lang;
  final VoidCallback onWhy;
  const LearnTab({super.key, required this.t, required this.lang, required this.onWhy});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          color: _scamColor.withValues(alpha: 0.10),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.sos_outlined, color: _scamColor),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t('help_title'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                ]),
                const SizedBox(height: 6),
                Text(t('help_sub'), style: tt.bodySmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: _scamColor),
                      onPressed: () => Native.run('dial', {'number': '1930'}),
                      icon: const Icon(Icons.call),
                      label: Text(t('call1930')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Native.run('openUrl', {'url': 'https://cybercrime.gov.in'}),
                      icon: const Icon(Icons.report_outlined),
                      label: Text(t('report_online')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Native.run('openUrl', {'url': 'https://sancharsaathi.gov.in'}),
                      icon: const Icon(Icons.phone_disabled_outlined),
                      label: Text(t('chakshu')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: Icon(Icons.shield_outlined, color: cs.primary),
            title: Text(t('why_btn')),
            trailing: const Icon(Icons.chevron_right),
            onTap: onWhy,
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('tips_title'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (final (icon, key) in [
                  (Icons.account_balance_outlined, 'tip_1600'),
                  (Icons.local_police_outlined, 'tip_arrest'),
                  (Icons.pin_outlined, 'tip_pin'),
                  (Icons.android_outlined, 'tip_apk'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: cs.primary),
                        const SizedBox(width: 12),
                        Expanded(child: Text(t(key))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(t('learn_title'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        ),
        for (final e in kLearn.entries)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              shape: const Border(),
              title: Text(t('t_${e.key}')),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('how'), style: tt.titleSmall),
                const SizedBox(height: 2),
                Text((e.value[lang] ?? e.value['en']!)[0]),
                const SizedBox(height: 8),
                Text(t('stay_safe'), style: tt.titleSmall),
                const SizedBox(height: 2),
                Text((e.value[lang] ?? e.value['en']!)[1]),
              ],
            ),
          ),
      ],
    );
  }
}
