import 'dart:math';

import 'package:flutter/material.dart';

import '../state.dart';
import '../tools.dart';
import 'common.dart';
import 'vault.dart';

const _levelColors = [
  Color(0xFFFF5252),
  Color(0xFFFFB300),
  Color(0xFF66BB6A),
  Color(0xFF00E676),
];

class GeneratorPage extends StatefulWidget {
  const GeneratorPage({super.key});

  @override
  State<GeneratorPage> createState() => _GeneratorPageState();
}

class _GeneratorPageState extends State<GeneratorPage>
    with AutomaticKeepAliveClientMixin {
  double len = 12;
  bool up = true, low = true, dig = true, sym = true;
  String pwd = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    pwd = _gen();
  }

  String _gen() =>
      PasswordTools.generate(len.round(), up: up, low: low, dig: dig, sym: sym);

  Color? _charColor(String ch, bool dark) {
    if (RegExp(r'[0-9]').hasMatch(ch)) {
      return dark ? const Color(0xFF80D8FF) : const Color(0xFF0277BD);
    }
    if (RegExp(r'[A-Za-z]').hasMatch(ch)) return null;
    return dark ? const Color(0xFFFF8A80) : const Color(0xFFC62828);
  }

  Widget _opt(String key, bool value, ValueChanged<bool> on) {
    final s = AppScope.of(context);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          final count = [up, low, dig, sym].where((e) => e).length;
          if (value && count == 1) {
            snack(context, s.l.t('min_one'));
            return;
          }
          setState(() {
            on(!value);
            pwd = _gen();
          });
        },
        child: Row(children: [
          Checkbox(
              value: value,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: null),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(s.l.t(key), style: const TextStyle(fontSize: 13)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = AppScope.of(context);
    final l = s.l;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lvl = PasswordTools.strength(pwd);
    final col = _levelColors[lvl];
    final lines = pwd.length <= 22 ? 1 : (pwd.length <= 44 ? 2 : 3);
    final perLine = max(1, (pwd.length / lines).ceil());

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(children: [
        FadeSlide(
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(l.t('strength'), style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(l.t('s$lvl'),
                      key: ValueKey(lvl),
                      style: TextStyle(
                          color: col, fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                const Spacer(),
                SizedBox(
                  width: 36,
                  height: 36,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: l.t('clear'),
                    icon: const Icon(Icons.backspace_outlined, size: 20),
                    onPressed: () => setState(() => pwd = ''),
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween(end: pwd.isEmpty ? 0 : (lvl + 1) / 4),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: v,
                    minHeight: 6,
                    color: col,
                    backgroundColor: Colors.white.withValues(alpha: .18),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(builder: (context, c) {
                final fs = ((c.maxWidth - 24) / (perLine * 0.62)).clamp(9.0, 19.0);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: pwd.isEmpty
                      ? null
                      : () {
                          s.addHistory(pwd);
                          s.copy(context, pwd);
                        },
                  child: Container(
                    width: double.infinity,
                    height: 76,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    clipBehavior: Clip.hardEdge,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: dark ? .25 : .07),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: ScaleTransition(
                              scale: Tween(begin: .9, end: 1.0).animate(a),
                              child: c)),
                      child: Text.rich(
                        TextSpan(children: [
                          for (final ch in pwd.split(''))
                            TextSpan(
                                text: ch,
                                style: TextStyle(color: _charColor(ch, dark)))
                        ]),
                        key: ValueKey(pwd),
                        textAlign: TextAlign.center,
                        maxLines: lines,
                        style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: fs,
                            height: 1.25,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                );
              }),
              SliderTheme(
                data: SliderTheme.of(context)
                    .copyWith(trackHeight: 3, overlayShape: SliderComponentShape.noOverlay),
                child: Slider(
                  value: len,
                  min: 4,
                  max: 64,
                  divisions: 60,
                  onChanged: (v) => setState(() {
                    len = v;
                    pwd = _gen();
                  }),
                ),
              ),
              Center(
                child: Text('${l.t('length')}: ${len.round()}',
                    style: const TextStyle(fontSize: 14)),
              ),
              const SizedBox(height: 4),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        FadeSlide(
          index: 1,
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Column(children: [
              Row(children: [
                _opt('u_s', up, (v) => up = v),
                _opt('l_s', low, (v) => low = v),
              ]),
              Row(children: [
                _opt('d_s', dig, (v) => dig = v),
                _opt('y_s', sym, (v) => sym = v),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        FadeSlide(
          index: 2,
          child: Row(children: [
            _Btn(Icons.autorenew_rounded, l.t('generate'), const Color(0xFF4CAF50),
                () {
              setState(() => pwd = _gen());
              s.addHistory(pwd);
            }),
            const SizedBox(width: 8),
            _Btn(Icons.copy_rounded, l.t('copy'), const Color(0xFF2196F3), () {
              if (pwd.isEmpty) return;
              s.addHistory(pwd);
              s.copy(context, pwd);
            }),
            const SizedBox(width: 8),
            _Btn(Icons.bookmark_add_rounded, l.t('save'), const Color(0xFFFF7043),
                () {
              if (pwd.isEmpty) return;
              s.addHistory(pwd);
              showEntryEditor(context, password: pwd);
            }),
          ]),
        ),
      ]),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Btn(this.icon, this.label, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 22),
          const SizedBox(height: 2),
          FittedBox(
              child: Text(label.toUpperCase(),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12))),
        ]),
      ),
    );
  }
}
