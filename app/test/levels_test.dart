import 'package:arrows/levels.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden.dart';

int fingerprint(Level level) {
  var h = 17;
  for (final a in level.arrows) {
    for (final c in a.cells) {
      h = (h * 31 + c.x * 64 + c.y) % 0x40000000;
    }
    h = (h * 31 + a.dir.x * 2 + a.dir.y + 5) % 0x40000000;
  }
  return h;
}

void main() {
  test('levels 1 to 60 match the web version', () {
    final wrong = [
      for (var n = 1; n <= golden.length; n++)
        if (fingerprint(Level.make(n)) != golden[n - 1]) n
    ];
    expect(wrong, isEmpty);
  });

  test('levels 1 to 300 can always be solved', () {
    for (var n = 1; n <= 300; n++) {
      final level = Level.make(n), grid = level.grid();
      final left = {for (var i = 0; i < level.arrows.length; i++) i};
      while (left.isNotEmpty) {
        final free = left
            .where((i) => level.look(grid, level.arrows[i]).id < 0)
            .toList();
        expect(free, isNotEmpty, reason: 'level $n is stuck');
        for (final i in free) {
          left.remove(i);
          for (final c in level.arrows[i].cells) {
            grid[c.y * level.cols + c.x] = -1;
          }
        }
      }
    }
  });
}
