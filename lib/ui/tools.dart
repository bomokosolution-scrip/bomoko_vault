import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import 'common.dart';

// ───────────── utilitaires Smali ─────────────
String smaliStr(String s) {
  final b = StringBuffer();
  String u(int n) => '\\u${n.toRadixString(16).padLeft(4, '0')}';
  for (final r in s.runes) {
    if (r == 0x5c) {
      b.write(r'\\');
    } else if (r == 0x22) {
      b.write(r'\"');
    } else if (r == 10) {
      b.write(r'\n');
    } else if (r == 13) {
    } else if (r == 9) {
      b.write(r'\t');
    } else if (r > 0xFFFF) {
      final v = r - 0x10000;
      b.write(u(0xD800 + (v >> 10)) + u(0xDC00 + (v & 0x3FF)));
    } else if (r < 32 || r > 126) {
      b.write(u(r));
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

int? parseColor(String s) {
  var h = s.trim().replaceAll('#', '');
  if (h.length == 6) h = 'FF$h';
  if (h.length != 8) return null;
  return int.tryParse(h, radix: 16)?.toSigned(32);
}

Color? toColor(String s) {
  final v = parseColor(s);
  return v == null ? null : Color(v & 0xFFFFFFFF);
}

String _pk(String p) => p.trim().replaceAll('.', '/').replaceAll(RegExp(r'^/|/$'), '');

String genToast(String pkg, String text, int tc, int c1, int c2, int style,
    int pos, int dur) {
  const ori = ['TOP_BOTTOM', 'RIGHT_LEFT', 'BOTTOM_TOP', 'LEFT_RIGHT'];
  const grav = [80, 17, 48];
  return r'''
.class public L@PKG@/BomokoToast;
.super Ljava/lang/Object;

.method public static show(Landroid/content/Context;)V
    .locals 6

    new-instance v0, Landroid/widget/TextView;
    invoke-direct {v0, p0}, Landroid/widget/TextView;-><init>(Landroid/content/Context;)V
    const-string v1, "@TEXT@"
    invoke-virtual {v0, v1}, Landroid/widget/TextView;->setText(Ljava/lang/CharSequence;)V
    const v1, @TC@
    invoke-virtual {v0, v1}, Landroid/widget/TextView;->setTextColor(I)V
    const/16 v1, 0x30
    const/16 v2, 0x20
    invoke-virtual {v0, v1, v2, v1, v2}, Landroid/widget/TextView;->setPadding(IIII)V

    new-instance v1, Landroid/graphics/drawable/GradientDrawable;
    sget-object v2, Landroid/graphics/drawable/GradientDrawable$Orientation;->@ORI@:Landroid/graphics/drawable/GradientDrawable$Orientation;
    const/4 v3, 0x2
    new-array v3, v3, [I
    const v4, @C1@
    const/4 v5, 0x0
    aput v4, v3, v5
    const v4, @C2@
    const/4 v5, 0x1
    aput v4, v3, v5
    invoke-direct {v1, v2, v3}, Landroid/graphics/drawable/GradientDrawable;-><init>(Landroid/graphics/drawable/GradientDrawable$Orientation;[I)V
    const/high16 v2, 0x41a00000
    invoke-virtual {v1, v2}, Landroid/graphics/drawable/GradientDrawable;->setCornerRadius(F)V
    invoke-virtual {v0, v1}, Landroid/widget/TextView;->setBackground(Landroid/graphics/drawable/Drawable;)V

    new-instance v1, Landroid/widget/Toast;
    invoke-direct {v1, p0}, Landroid/widget/Toast;-><init>(Landroid/content/Context;)V
    invoke-virtual {v1, v0}, Landroid/widget/Toast;->setView(Landroid/view/View;)V
    const/4 v2, @DUR@
    invoke-virtual {v1, v2}, Landroid/widget/Toast;->setDuration(I)V
    const/16 v2, @GRAV@
    const/4 v3, 0x0
    const/16 v4, 0x64
    invoke-virtual {v1, v2, v3, v4}, Landroid/widget/Toast;->setGravity(III)V
    invoke-virtual {v1}, Landroid/widget/Toast;->show()V
    return-void
.end method
'''
      .replaceAll('@PKG@', _pk(pkg))
      .replaceAll('@TEXT@', smaliStr(text))
      .replaceAll('@TC@', '$tc')
      .replaceAll('@C1@', '$c1')
      .replaceAll('@C2@', '$c2')
      .replaceAll('@ORI@', ori[style])
      .replaceAll('@GRAV@', '${grav[pos]}')
      .replaceAll('@DUR@', '$dur');
}

String _action(int a, String url) {
  switch (a) {
    case 1:
      return '''    new-instance v0, Landroid/content/Intent;
    const-string v1, "android.intent.action.VIEW"
    const-string v2, "${smaliStr(url)}"
    invoke-static {v2}, Landroid/net/Uri;->parse(Ljava/lang/String;)Landroid/net/Uri;
    move-result-object v2
    invoke-direct {v0, v1, v2}, Landroid/content/Intent;-><init>(Ljava/lang/String;Landroid/net/Uri;)V
    iget-object v1, p0, @CLS@;->a:Landroid/app/Activity;
    invoke-virtual {v1, v0}, Landroid/app/Activity;->startActivity(Landroid/content/Intent;)V''';
    case 2:
      return '''    iget-object v0, p0, @CLS@;->a:Landroid/app/Activity;
    invoke-virtual {v0}, Landroid/app/Activity;->finish()V''';
    default:
      return '    invoke-interface {p1}, Landroid/content/DialogInterface;->dismiss()V';
  }
}

String _listener(String pkg, int n, int action, String url) {
  final cls = 'L${_pk(pkg)}/BomokoDialog\$$n;';
  return '''.class $cls
.super Ljava/lang/Object;
.implements Landroid/content/DialogInterface\$OnClickListener;

.field private final a:Landroid/app/Activity;

.method constructor <init>(Landroid/app/Activity;)V
    .locals 0
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    iput-object p1, p0, ${cls.replaceAll(';', '')};->a:Landroid/app/Activity;
    return-void
.end method

.method public onClick(Landroid/content/DialogInterface;I)V
    .locals 3
${_action(action, url).replaceAll('@CLS@', cls.replaceAll(';', ''))}
    return-void
.end method
''';
}

Map<String, String> genDialog(String pkg, String title, String msg, bool cancel,
    String pos, int posAct, String url, String neg, int negAct) {
  final p = _pk(pkg);
  final b = StringBuffer(r'''.class public L@PKG@/BomokoDialog;
.super Ljava/lang/Object;

.method public static show(Landroid/app/Activity;)V
    .locals 4

    new-instance v0, Landroid/app/AlertDialog$Builder;
    invoke-direct {v0, p0}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;)V
    const-string v1, "@T@"
    invoke-virtual {v0, v1}, Landroid/app/AlertDialog$Builder;->setTitle(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;
    const-string v1, "@M@"
    invoke-virtual {v0, v1}, Landroid/app/AlertDialog$Builder;->setMessage(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;
    const/4 v1, @C@
    invoke-virtual {v0, v1}, Landroid/app/AlertDialog$Builder;->setCancelable(Z)Landroid/app/AlertDialog$Builder;
'''
      .replaceAll('@PKG@', p)
      .replaceAll('@T@', smaliStr(title))
      .replaceAll('@M@', smaliStr(msg))
      .replaceAll('@C@', cancel ? '0x1' : '0x0'));
  final files = <String, String>{};
  if (pos.isNotEmpty) {
    b.write('''
    const-string v1, "${smaliStr(pos)}"
    new-instance v2, L$p/BomokoDialog\$1;
    invoke-direct {v2, p0}, L$p/BomokoDialog\$1;-><init>(Landroid/app/Activity;)V
    invoke-virtual {v0, v1, v2}, Landroid/app/AlertDialog\$Builder;->setPositiveButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface\$OnClickListener;)Landroid/app/AlertDialog\$Builder;
''');
    files['smali/$p/BomokoDialog\$1.smali'] = _listener(pkg, 1, posAct, url);
  }
  if (neg.isNotEmpty) {
    b.write('''
    const-string v1, "${smaliStr(neg)}"
    new-instance v2, L$p/BomokoDialog\$2;
    invoke-direct {v2, p0}, L$p/BomokoDialog\$2;-><init>(Landroid/app/Activity;)V
    invoke-virtual {v0, v1, v2}, Landroid/app/AlertDialog\$Builder;->setNegativeButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface\$OnClickListener;)Landroid/app/AlertDialog\$Builder;
''');
    files['smali/$p/BomokoDialog\$2.smali'] = _listener(pkg, 2, negAct, '');
  }
  b.write('''
    invoke-virtual {v0}, Landroid/app/AlertDialog\$Builder;->show()Landroid/app/AlertDialog;
    return-void
.end method
''');
  return {'smali/$p/BomokoDialog.smali': b.toString(), ...files};
}

String genNotif(String pkg, String title, String msg, String url, int color) {
  final intent = url.isEmpty
      ? ''
      : '''
    new-instance v2, Landroid/content/Intent;
    const-string v3, "android.intent.action.VIEW"
    const-string v4, "${smaliStr(url)}"
    invoke-static {v4}, Landroid/net/Uri;->parse(Ljava/lang/String;)Landroid/net/Uri;
    move-result-object v4
    invoke-direct {v2, v3, v4}, Landroid/content/Intent;-><init>(Ljava/lang/String;Landroid/net/Uri;)V
    const/4 v3, 0x0
    const/high16 v4, 0xc000000
    invoke-static {p0, v3, v2, v4}, Landroid/app/PendingIntent;->getActivity(Landroid/content/Context;ILandroid/content/Intent;I)Landroid/app/PendingIntent;
    move-result-object v2
    invoke-virtual {v1, v2}, Landroid/app/Notification\$Builder;->setContentIntent(Landroid/app/PendingIntent;)Landroid/app/Notification\$Builder;
''';
  return r'''
.class public L@PKG@/BomokoNotif;
.super Ljava/lang/Object;

.method public static show(Landroid/content/Context;)V
    .locals 6

    const-string v0, "notification"
    invoke-virtual {p0, v0}, Landroid/content/Context;->getSystemService(Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v0
    check-cast v0, Landroid/app/NotificationManager;

    sget v1, Landroid/os/Build$VERSION;->SDK_INT:I
    const/16 v2, 0x1a
    if-lt v1, v2, :old

    new-instance v1, Landroid/app/NotificationChannel;
    const-string v2, "bomoko_channel"
    const-string v3, "Bomoko"
    const/4 v4, 0x3
    invoke-direct {v1, v2, v3, v4}, Landroid/app/NotificationChannel;-><init>(Ljava/lang/String;Ljava/lang/CharSequence;I)V
    invoke-virtual {v0, v1}, Landroid/app/NotificationManager;->createNotificationChannel(Landroid/app/NotificationChannel;)V
    new-instance v1, Landroid/app/Notification$Builder;
    invoke-direct {v1, p0, v2}, Landroid/app/Notification$Builder;-><init>(Landroid/content/Context;Ljava/lang/String;)V
    goto :build

    :old
    new-instance v1, Landroid/app/Notification$Builder;
    invoke-direct {v1, p0}, Landroid/app/Notification$Builder;-><init>(Landroid/content/Context;)V

    :build
    const-string v2, "@TITLE@"
    invoke-virtual {v1, v2}, Landroid/app/Notification$Builder;->setContentTitle(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;
    const-string v2, "@MSG@"
    invoke-virtual {v1, v2}, Landroid/app/Notification$Builder;->setContentText(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;
    const v2, 0x1080027
    invoke-virtual {v1, v2}, Landroid/app/Notification$Builder;->setSmallIcon(I)Landroid/app/Notification$Builder;
    const v2, @COLOR@
    invoke-virtual {v1, v2}, Landroid/app/Notification$Builder;->setColor(I)Landroid/app/Notification$Builder;
    const/4 v2, 0x1
    invoke-virtual {v1, v2}, Landroid/app/Notification$Builder;->setAutoCancel(Z)Landroid/app/Notification$Builder;
@INTENT@
    invoke-virtual {v1}, Landroid/app/Notification$Builder;->build()Landroid/app/Notification;
    move-result-object v1
    const/16 v2, 0x457
    invoke-virtual {v0, v2, v1}, Landroid/app/NotificationManager;->notify(ILandroid/app/Notification;)V
    return-void
.end method
'''
      .replaceAll('@PKG@', _pk(pkg))
      .replaceAll('@TITLE@', smaliStr(title))
      .replaceAll('@MSG@', smaliStr(msg))
      .replaceAll('@COLOR@', '$color')
      .replaceAll('@INTENT@', intent);
}

// ───────────── widgets communs ─────────────
class ToolPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const ToolPage({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: children),
      );
}

Widget tf(String label, String v, ValueChanged<String> on, {int lines = 1}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        initialValue: v,
        onChanged: on,
        minLines: lines,
        maxLines: lines,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder(), isDense: true),
      ),
    );

class ColorField extends StatefulWidget {
  final String label, initial;
  final ValueChanged<String> onChanged;
  const ColorField(
      {super.key, required this.label, required this.initial, required this.onChanged});

  @override
  State<ColorField> createState() => _ColorFieldState();
}

class _ColorFieldState extends State<ColorField> {
  late final _c = TextEditingController(text: widget.initial);
  static const _pal = [
    '#FFFFFF', '#000000', '#F44336', '#E91E63', '#9C27B0', '#673AB7', '#3F51B5',
    '#2196F3', '#03A9F4', '#00BCD4', '#009688', '#4CAF50', '#8BC34A', '#CDDC39',
    '#FFEB3B', '#FFC107', '#FF9800', '#FF7043', '#795548', '#607D8B',
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pick() {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        content: Wrap(spacing: 10, runSpacing: 10, children: [
          for (final h in _pal)
            GestureDetector(
              onTap: () {
                _c.text = h;
                widget.onChanged(h);
                Navigator.pop(d);
                setState(() {});
              },
              child: CircleAvatar(radius: 18, backgroundColor: toColor(h)),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: _c,
          onChanged: (v) {
            widget.onChanged(v);
            setState(() {});
          },
          decoration: InputDecoration(
            labelText: widget.label,
            border: const OutlineInputBorder(),
            isDense: true,
            prefixIcon: Icon(Icons.circle, color: toColor(_c.text) ?? Colors.grey),
            suffixIcon: IconButton(icon: const Icon(Icons.palette_rounded), onPressed: _pick),
          ),
        ),
      );
}

class SmaliOutput extends StatelessWidget {
  final Map<String, String> files;
  final String call, note;
  const SmaliOutput({super.key, required this.files, required this.call, required this.note});

  Widget _block(BuildContext c, String name, String code) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassCard(
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(name,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  snack(c, AppScope.of(c).l.tr('Copié', 'Copied'));
                },
              ),
            ]),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(code,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppScope.of(context).l;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final e in files.entries) _block(context, e.key, e.value),
      _block(context, l.tr('Ligne à ajouter dans onCreate de l\'activité', 'Line to add in the activity onCreate'), call),
      Text(note, style: const TextStyle(fontSize: 12)),
    ]);
  }
}

Widget _previewBox(Widget child, {AlignmentGeometry align = Alignment.center}) =>
    Container(
      height: 150,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      alignment: align,
      decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .35),
          borderRadius: BorderRadius.circular(18)),
      child: child,
    );

// ───────────── accueil des outils ─────────────
class ToolsPage extends StatelessWidget {
  const ToolsPage({super.key});

  void _open(BuildContext c, Widget w) =>
      Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

  void _dialogs(BuildContext c) {
    final l = AppScope.of(c).l;
    final items = [
      ['Simple Dialog', true],
      ['Animated Dialog', false],
      ['Animated Dialog (CheckBox)', false],
      ['Expiration Dialog', false],
      ['iOS Dialogs', false],
      ['Any Dialog Patcher', false],
      ['Custom Dialog Server', false],
    ];
    showModalBottomSheet(
      context: c,
      showDragHandle: true,
      builder: (s) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Dialog Makers',
              style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          for (final it in items)
            ListTile(
              title: Text(it[0] as String),
              trailing: (it[1] as bool)
                  ? const Icon(Icons.chevron_right_rounded)
                  : Text(l.tr('Bientôt', 'Soon'), style: const TextStyle(fontSize: 12)),
              enabled: it[1] as bool,
              onTap: () {
                Navigator.pop(s);
                _open(c, const DialogMaker());
              },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppScope.of(context).l;
    Widget tile(IconData ic, Color col, String label, VoidCallback f) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: f,
              child: GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(children: [
                  CircleAvatar(
                      radius: 28,
                      backgroundColor: col,
                      child: Icon(ic, color: Colors.white, size: 30)),
                  const SizedBox(height: 10),
                  Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        );
    return ListView(padding: const EdgeInsets.fromLTRB(10, 4, 10, 110), children: [
      FadeSlide(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                  colors: [Color(0xFF8DA2B5), Color(0xFF3D7BD6)]),
            ),
            child: Column(children: [
              const AppLogo(size: 84),
              const SizedBox(height: 12),
              Text(l.tr('Bienvenue sur Bomoko Hub', 'Welcome to Bomoko Hub'),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      ),
      FadeSlide(
        index: 1,
        child: Row(children: [
          tile(Icons.notifications_active_rounded, const Color(0xFFF44336),
              'Toast Maker', () => _open(context, const ToastMaker())),
          tile(Icons.chat_bubble_rounded, const Color(0xFF2196F3), 'Dialog Maker',
              () => _dialogs(context)),
        ]),
      ),
      FadeSlide(
        index: 2,
        child: Row(children: [
          tile(Icons.notifications_rounded, const Color(0xFF4CAF50),
              'Notification Maker', () => _open(context, const NotifMaker())),
          const Expanded(child: SizedBox()),
        ]),
      ),
    ]);
  }
}

// ───────────── Toast Maker ─────────────
class ToastMaker extends StatefulWidget {
  const ToastMaker({super.key});

  @override
  State<ToastMaker> createState() => _ToastMakerState();
}

class _ToastMakerState extends State<ToastMaker> {
  String pkg = 'com.bomoko', text = 'Bomoko Solution', tc = '#FFFFFF';
  String c1 = '#FF7043', c2 = '#8E24AA';
  int style = 0, pos = 0, dur = 1;
  Map<String, String>? out;

  @override
  Widget build(BuildContext context) {
    final l = AppScope.of(context).l;
    const dirs = [
      [Alignment.topCenter, Alignment.bottomCenter],
      [Alignment.centerRight, Alignment.centerLeft],
      [Alignment.bottomCenter, Alignment.topCenter],
      [Alignment.centerLeft, Alignment.centerRight],
    ];
    final al = [Alignment.bottomCenter, Alignment.center, Alignment.topCenter][pos];
    return ToolPage(title: 'Gradient Toast Maker', children: [
      _previewBox(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
                begin: dirs[style][0],
                end: dirs[style][1],
                colors: [toColor(c1) ?? Colors.grey, toColor(c2) ?? Colors.grey]),
          ),
          child: Text(text, style: TextStyle(color: toColor(tc), fontWeight: FontWeight.w600)),
        ),
        align: al,
      ),
      tf('Package Smali', pkg, (v) => pkg = v),
      tf('Toast Title', text, (v) => setState(() => text = v)),
      ColorField(label: 'Title Color', initial: tc, onChanged: (v) => setState(() => tc = v)),
      ColorField(label: 'Gradient Color 1', initial: c1, onChanged: (v) => setState(() => c1 = v)),
      ColorField(label: 'Gradient Color 2', initial: c2, onChanged: (v) => setState(() => c2 = v)),
      SegmentedButton<int>(
        showSelectedIcon: false,
        selected: {style},
        onSelectionChanged: (v) => setState(() => style = v.first),
        segments: const [
          ButtonSegment(value: 0, label: Text('T-B')),
          ButtonSegment(value: 1, label: Text('R-L')),
          ButtonSegment(value: 2, label: Text('B-T')),
          ButtonSegment(value: 3, label: Text('L-R')),
        ],
      ),
      const SizedBox(height: 10),
      SegmentedButton<int>(
        showSelectedIcon: false,
        selected: {pos},
        onSelectionChanged: (v) => setState(() => pos = v.first),
        segments: const [
          ButtonSegment(value: 0, label: Text('Bottom')),
          ButtonSegment(value: 1, label: Text('Center')),
          ButtonSegment(value: 2, label: Text('Top')),
        ],
      ),
      const SizedBox(height: 10),
      SegmentedButton<int>(
        showSelectedIcon: false,
        selected: {dur},
        onSelectionChanged: (v) => setState(() => dur = v.first),
        segments: const [
          ButtonSegment(value: 1, label: Text('Long')),
          ButtonSegment(value: 0, label: Text('Short')),
        ],
      ),
      const SizedBox(height: 14),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () {
          final a = parseColor(tc), b = parseColor(c1), c = parseColor(c2);
          if (a == null || b == null || c == null) {
            snack(context, l.tr('Couleur invalide (#RRGGBB)', 'Invalid color (#RRGGBB)'));
            return;
          }
          setState(() => out = {
                'smali/${_pk(pkg)}/BomokoToast.smali':
                    genToast(pkg, text, a, b, c, style, pos, dur)
              });
        },
        child: const Text('Generate Smali'),
      ),
      if (out != null) ...[
        const SizedBox(height: 14),
        SmaliOutput(
          files: out!,
          call: 'invoke-static {p0}, L${_pk(pkg)}/BomokoToast;->show(Landroid/content/Context;)V',
          note: l.tr(
              'Note : sur Android 11+, les toasts personnalisés sont ignorés si l\'application cible l\'API 30 ou plus.',
              'Note: on Android 11+, custom toasts are ignored if the app targets API 30 or higher.'),
        ),
      ],
    ]);
  }
}

// ───────────── Dialog Maker (Simple) ─────────────
class DialogMaker extends StatefulWidget {
  const DialogMaker({super.key});

  @override
  State<DialogMaker> createState() => _DialogMakerState();
}

class _DialogMakerState extends State<DialogMaker> {
  String pkg = 'com.bomoko', title = 'Bomoko Solution', msg = 'Bienvenue !';
  String pos = 'OK', neg = '', url = 'https://wa.me/243891989036';
  int posAct = 0, negAct = 0;
  bool cancel = true;
  Map<String, String>? out;

  @override
  Widget build(BuildContext context) {
    final l = AppScope.of(context).l;
    const acts = [
      ButtonSegment(value: 0, label: Text('Dismiss')),
      ButtonSegment(value: 1, label: Text('Open URL')),
      ButtonSegment(value: 2, label: Text('Exit')),
    ];
    return ToolPage(title: 'Simple Dialog', children: [
      _previewBox(Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            Text(msg, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text('${neg.isEmpty ? '' : '$neg    '}$pos',
                  style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      )),
      tf('Package Smali', pkg, (v) => pkg = v),
      tf('Title', title, (v) => setState(() => title = v)),
      tf('Message', msg, (v) => setState(() => msg = v), lines: 3),
      tf(l.tr('Bouton positif', 'Positive button'), pos, (v) => setState(() => pos = v)),
      SegmentedButton<int>(
          showSelectedIcon: false,
          selected: {posAct},
          onSelectionChanged: (v) => setState(() => posAct = v.first),
          segments: acts),
      const SizedBox(height: 10),
      if (posAct == 1) tf('URL', url, (v) => url = v),
      tf(l.tr('Bouton négatif (vide = aucun)', 'Negative button (empty = none)'), neg,
          (v) => setState(() => neg = v)),
      SegmentedButton<int>(
          showSelectedIcon: false,
          selected: {negAct},
          onSelectionChanged: (v) => setState(() => negAct = v.first),
          segments: const [
            ButtonSegment(value: 0, label: Text('Dismiss')),
            ButtonSegment(value: 2, label: Text('Exit')),
          ]),
      SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Cancelable'),
          value: cancel,
          onChanged: (v) => setState(() => cancel = v)),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () => setState(
            () => out = genDialog(pkg, title, msg, cancel, pos, posAct, url, neg, negAct)),
        child: const Text('Generate Smali'),
      ),
      if (out != null) ...[
        const SizedBox(height: 14),
        SmaliOutput(
          files: out!,
          call: 'invoke-static {p0}, L${_pk(pkg)}/BomokoDialog;->show(Landroid/app/Activity;)V',
          note: l.tr(
              'Copiez TOUS les fichiers dans le dossier smali de l\'application, puis ajoutez la ligne dans l\'onCreate d\'une Activity (p0 = l\'activité).',
              'Copy ALL files into the app\'s smali folder, then add the line in an Activity onCreate (p0 = the activity).'),
        ),
      ],
    ]);
  }
}

// ───────────── Notification Maker ─────────────
class NotifMaker extends StatefulWidget {
  const NotifMaker({super.key});

  @override
  State<NotifMaker> createState() => _NotifMakerState();
}

class _NotifMakerState extends State<NotifMaker> {
  String pkg = 'com.bomoko', title = 'Bomoko Solution', msg = 'Nouvelle mise à jour disponible';
  String url = '', col = '#FF7043';
  Map<String, String>? out;

  @override
  Widget build(BuildContext context) {
    final l = AppScope.of(context).l;
    return ToolPage(title: 'Notification Maker', children: [
      _previewBox(Card(
        child: ListTile(
          leading: CircleAvatar(
              backgroundColor: toColor(col) ?? Colors.grey,
              child: const Icon(Icons.info_rounded, color: Colors.white)),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(msg, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      )),
      tf('Package Smali', pkg, (v) => pkg = v),
      tf('Title', title, (v) => setState(() => title = v)),
      tf('Message', msg, (v) => setState(() => msg = v)),
      tf('On-Click URL Link', url, (v) => url = v),
      ColorField(label: 'Icon Background Color', initial: col, onChanged: (v) => setState(() => col = v)),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () {
          final c = parseColor(col);
          if (c == null) {
            snack(context, l.tr('Couleur invalide (#RRGGBB)', 'Invalid color (#RRGGBB)'));
            return;
          }
          setState(() => out = {
                'smali/${_pk(pkg)}/BomokoNotif.smali': genNotif(pkg, title, msg, url, c)
              });
        },
        child: const Text('Generate Smali'),
      ),
      if (out != null) ...[
        const SizedBox(height: 14),
        SmaliOutput(
          files: out!,
          call: 'invoke-static {p0}, L${_pk(pkg)}/BomokoNotif;->show(Landroid/content/Context;)V',
          note: l.tr(
              'Android 13+ : l\'application cible doit avoir la permission POST_NOTIFICATIONS. L\'icône utilisée est l\'icône système par défaut.',
              'Android 13+: the target app needs the POST_NOTIFICATIONS permission. The default system icon is used.'),
        ),
      ],
    ]);
  }
}
