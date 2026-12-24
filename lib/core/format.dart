/// Compact number and timer formatting helpers.
class Fmt {
  Fmt._();

  static String compact(int value) {
    final neg = value < 0;
    final abs = value.abs();
    String body;
    if (abs >= 1000000) {
      final v = abs / 1000000.0;
      body = '${v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}m';
    } else if (abs >= 10000) {
      final v = abs / 1000.0;
      body = '${v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1)}k';
    } else {
      body = abs.toString();
    }
    return neg ? '-$body' : body;
  }

  static String grouped(int value) {
    final s = value.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(s[i]);
    }
    return value < 0 ? '-${buf.toString()}' : buf.toString();
  }

  static String mmss(int totalSeconds) {
    final s = totalSeconds < 0 ? 0 : totalSeconds;
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  static String hhmmss(int totalSeconds) {
    final s = totalSeconds < 0 ? 0 : totalSeconds;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${sec.toString().padLeft(2, '0')}';
  }

  static String dateKey(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  static int secondsUntilLocalMidnight(DateTime now) {
    final local = now.toLocal();
    final nextMidnight = DateTime(local.year, local.month, local.day + 1);
    return nextMidnight.difference(local).inSeconds.clamp(0, 86400);
  }
}
