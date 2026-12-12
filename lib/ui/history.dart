import 'package:flutter/material.dart';

import '../state.dart';
import 'common.dart';
import 'vault.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  String _fmt(int ts) {
    final d = DateTime.fromMillisecondsSinceEpoch(ts);
    String t(int n) => n.toString().padLeft(2, '0');
    return '${t(d.day)}/${t(d.month)} ${t(d.hour)}:${t(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.l;
    final items = s.history;
    if (items.isEmpty) {
      return Center(
        child: FadeSlide(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.history_rounded, size: 64),
            const SizedBox(height: 10),
            Text(l.t('hist_empty'), style: Theme.of(context).textTheme.titleMedium),
          ]),
        ),
      );
    }
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
        child: Row(children: [
          Text('${items.length} ${l.t('count')}'),
          const Spacer(),
          TextButton.icon(
            onPressed: s.clearHistory,
            icon: const Icon(Icons.delete_sweep_rounded, size: 20),
            label: Text(l.t('clear_all')),
          ),
        ]),
      ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final h = items[i];
            return FadeSlide(
              index: i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(h.pwd,
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                            ),
                            Text(_fmt(h.ts),
                                style: Theme.of(context).textTheme.bodySmall),
                          ]),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 20),
                      onPressed: () => s.copy(context, h.pwd),
                    ),
                    IconButton(
                      icon: const Icon(Icons.bookmark_add_rounded, size: 20),
                      onPressed: () => showEntryEditor(context, password: h.pwd),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}
