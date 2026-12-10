import 'dart:math';

class PasswordTools {
  static const _up = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const _low = 'abcdefghijklmnopqrstuvwxyz';
  static const _dig = '0123456789';
  static const _sym = '!@#\$%^&*';

  /// Génération cryptographiquement sûre, avec au moins un caractère par type choisi.
  static String generate(int len,
      {bool up = true, bool low = true, bool dig = true, bool sym = true}) {
    final r = Random.secure();
    final sets = <String>[
      if (up) _up,
      if (low) _low,
      if (dig) _dig,
      if (sym) _sym,
    ];
    if (sets.isEmpty) return '';
    final all = sets.join();
    final chars = <String>[for (final s in sets) s[r.nextInt(s.length)]];
    while (chars.length < len) {
      chars.add(all[r.nextInt(all.length)]);
    }
    chars.shuffle(r);
    return chars.take(len).join();
  }

  /// 0 = faible, 1 = moyen, 2 = fort, 3 = très fort
  static int strength(String p) {
    if (p.isEmpty) return 0;
    var classes = 0;
    if (RegExp(r'[A-Z]').hasMatch(p)) classes++;
    if (RegExp(r'[a-z]').hasMatch(p)) classes++;
    if (RegExp(r'[0-9]').hasMatch(p)) classes++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) classes++;
    var score = classes;
    if (p.length >= 12) score++;
    if (p.length >= 16) score++;
    if (p.length < 8) score = min(score, 2);
    if (score <= 2) return 0;
    if (score <= 4) return 1;
    if (score == 5) return 2;
    return 3;
  }
}
