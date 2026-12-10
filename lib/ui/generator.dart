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

  String _gen() => PasswordTools.generate(len.round(),
      up: up, low: low, dig: dig, sym: sym);

  void _regen() => setState(() => pwd = _gen());

  Color? _charColor(String ch, bool dark) {
    if (RegExp(r'[0-9]').hasMatch(ch)) {
      return dark ? const Color(0xFF80D8FF) : const Color(0xFF0277BD);
    }
    if (RegExp(r'[A-Za-z]').hasMatch(ch)) return null;
    return dark ? const Color(0xFFFF8A80) : const Color(0xFFC62828);
  }

  Widget _opt(String key, bool value, ValueChanged<bool> on) {
    final s = AppScope.of(context);
    return CheckboxListTile(
      value: value,
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(s.l.t(key)),
      onChanged: (v) {
        final count = [up, low, dig, sym].where((e) => e).length;
        if (v == false && count == 1) {
          snack(context, s.l.t('min_one'));
          return;
        }
        setState(() {
          on(v ?? false);
          pwd = _gen();
        });
      },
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        FadeSlide(
          index: 0,
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(l.t('strength'),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  IconButton(
                    tooltip: l.t('clear'),
                    icon: const Icon(Icons.backspace_outlined),
                    onPressed: () => setState(() => pwd = ''),
                  ),
                ]),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(l.t('s$lvl'),
                      key: ValueKey(lvl),
                      style: TextStyle(
                          color: col, fontSize: 22, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: pwd.isEmpty ? 0 : (lvl + 1) / 4),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      color: col,
                      backgroundColor: Colors.white.withValues(alpha: .18),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: pwd.isEmpty ? null : () => s.copy(context, pwd),
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.all(12),
                    alignment: Alignment.center,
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
                            child: c),
                      ),
                      child: Text.rich(
                        TextSpan(children: [
                          for (final ch in pwd.split(''))
                            TextSpan(
                                text: ch,
                                style: TextStyle(color: _charColor(ch, dark)))
                        ]),
                        key: ValueKey(pwd),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Slider(
                  value: len,
                  min: 4,
                  max: 64,
                  divisions: 60,
                  label: len.round().toString(),
                  onChanged: (v) => setState(() {
                    len = v;
                    pwd = _gen();
                  }),
                ),
                Center(
                  child: Text('${l.t('length')}: ${len.round()}',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlide(
          index: 1,
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.t('options'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                _opt('upper', up, (v) => up = v),
                _opt('lower', low, (v) => low = v),
                _opt('digits', dig, (v) => dig = v),
                _opt('symbols', sym, (v) => sym = v),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlide(
          index: 2,
          child: Row(children: [
            _Btn(Icons.autorenew_rounded, l.t('generate'),
                const Color(0xFF4CAF50), _regen),
            const SizedBox(width: 10),
            _Btn(Icons.copy_rounded, l.t('copy'), const Color(0xFF2196F3),
                () => pwd.isEmpty ? null : s.copy(context, pwd)),
            const SizedBox(width: 10),
            _Btn(Icons.bookmark_add_rounded, l.t('save'),
                const Color(0xFFFF7043), () {
              if (pwd.isNotEmpty) showEntryEditor(context, password: pwd);
            }),
          ]),
        ),
      ],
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
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon),
          const SizedBox(height: 4),
          FittedBox(
              child: Text(label.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
      ),
    );
  }
}
