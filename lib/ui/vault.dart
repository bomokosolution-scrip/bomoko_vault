import 'package:flutter/material.dart';

import '../state.dart';
import '../tools.dart';
import 'common.dart';

class VaultPage extends StatefulWidget {
  const VaultPage({super.key});

  @override
  State<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends State<VaultPage> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.l;
    final k = q.toLowerCase();
    final items = s.entries
        .where((e) =>
            k.isEmpty ||
            e.title.toLowerCase().contains(k) ||
            e.username.toLowerCase().contains(k))
        .toList();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(children: [
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                hintText: l.t('search'),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.black.withValues(alpha: .35)
                    : Colors.white.withValues(alpha: .7),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF7043),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () => showEntryEditor(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(l.t('add')),
          ),
        ]),
      ),
      Expanded(
        child: items.isEmpty
            ? _Empty(l.t('empty_title'), l.t('empty_sub'))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                itemCount: items.length,
                itemBuilder: (_, i) => FadeSlide(
                  key: ValueKey(items[i].id),
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _EntryTile(items[i]),
                  ),
                ),
              ),
      ),
    ]);
  }
}

class _Empty extends StatelessWidget {
  final String title, sub;
  const _Empty(this.title, this.sub);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FadeSlide(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const AppLogo(size: 90),
            const SizedBox(height: 20),
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(sub, textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}

class _EntryTile extends StatefulWidget {
  final Entry e;
  const _EntryTile(this.e);

  @override
  State<_EntryTile> createState() => _EntryTileState();
}

class _EntryTileState extends State<_EntryTile> {
  bool shown = false;

  Color _avatar(String t) {
    const cs = [
      Color(0xFFFF7043),
      Color(0xFF42A5F5),
      Color(0xFF66BB6A),
      Color(0xFFAB47BC),
      Color(0xFFFFB300),
      Color(0xFF26A69A),
    ];
    return cs[t.codeUnits.fold<int>(0, (a, b) => a + b) % cs.length];
  }

  Future<void> _confirmDelete() async {
    final s = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.l.t('delete_q')),
        content: Text(widget.e.title),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(s.l.t('cancel'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(c, true),
              child: Text(s.l.t('delete'))),
        ],
      ),
    );
    if (ok == true) s.remove(widget.e.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final e = widget.e;
    final letter = e.title.isEmpty ? '?' : e.title[0].toUpperCase();
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            backgroundColor: _avatar(e.title),
            foregroundColor: Colors.white,
            child: Text(letter,
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              if (e.username.isNotEmpty || e.note.isNotEmpty)
                Text(e.username.isNotEmpty ? e.username : e.note,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                shown ? e.password : '•' * (e.password.length.clamp(1, 14).toInt()),
                key: ValueKey(shown),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Show',
            icon: Icon(shown
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded),
            onPressed: () => setState(() => shown = !shown),
          ),
          IconButton(
            tooltip: s.l.t('copy'),
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => s.copy(context, e.password),
          ),
          IconButton(
            tooltip: s.l.t('edit_entry'),
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => showEntryEditor(context, entry: e),
          ),
          IconButton(
            tooltip: s.l.t('delete'),
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            onPressed: _confirmDelete,
          ),
        ]),
      ]),
    );
  }
}

Future<void> showEntryEditor(BuildContext context,
    {Entry? entry, String? password}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _Editor(entry: entry, password: password),
  );
}

class _Editor extends StatefulWidget {
  final Entry? entry;
  final String? password;
  const _Editor({this.entry, this.password});

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.entry?.title);
  late final _user = TextEditingController(text: widget.entry?.username);
  late final _note = TextEditingController(text: widget.entry?.note);
  late final _pass = TextEditingController(
      text: widget.entry?.password ?? widget.password ?? '');
  bool _show = false;

  @override
  void dispose() {
    _title.dispose();
    _user.dispose();
    _note.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final s = AppScope.of(context);
    final nav = Navigator.of(context);
    final msg = s.l.t('saved');
    await s.upsert(Entry(
      id: widget.entry?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      username: _user.text.trim(),
      password: _pass.text,
      note: _note.text.trim(),
      ts: DateTime.now().millisecondsSinceEpoch,
    ));
    nav.pop();
    if (mounted) snack(nav.context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppScope.of(context).l;
    String? req(String? v) => (v == null || v.trim().isEmpty) ? l.t('required') : null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(widget.entry == null ? l.t('new_entry') : l.t('edit_entry'),
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              validator: req,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                  labelText: l.t('f_title'),
                  prefixIcon: const Icon(Icons.label_rounded),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _user,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                  labelText: l.t('f_user'),
                  prefixIcon: const Icon(Icons.person_rounded),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pass,
              validator: req,
              obscureText: !_show,
              decoration: InputDecoration(
                labelText: l.t('f_pass'),
                prefixIcon: const Icon(Icons.key_rounded),
                border: const OutlineInputBorder(),
                suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    icon: Icon(_show
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded),
                    onPressed: () => setState(() => _show = !_show),
                  ),
                  IconButton(
                    tooltip: l.t('generate'),
                    icon: const Icon(Icons.autorenew_rounded),
                    onPressed: () =>
                        setState(() => _pass.text = PasswordTools.generate(16)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              decoration: InputDecoration(
                  labelText: l.t('f_note'),
                  prefixIcon: const Icon(Icons.link_rounded),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.t('cancel'))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF7043)),
                    onPressed: _save,
                    child: Text(l.t('save'))),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
