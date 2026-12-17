import 'package:apidemo/coralCay/island.dart';
import 'package:apidemo/coralCay/shore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Dual-grid masks share every pixel along matching edges', () {
    const n = DualGrid.step;
    final grid = DualGrid();
    for (int m = 0; m < 16; m++) {
      for (var k = 0; k < 4; k++) {
        grid.heights[(k ~/ 2) * (DualGrid.n + 1) + k % 2] = (m & (1 << k)) == 0
            ? -1
            : 1;
      }
      expect(grid.mask(0, 0, 0), m);
      final tile = DualGrid.tiles[m];
      for (int b = 0; b < 16; b++) {
        final other = DualGrid.tiles[b];
        for (int i = 0; i < n; i++) {
          if ((m >> 1) & 5 == b & 5) {
            expect(tile[i * n + n - 1], other[i * n]);
          }
          if (m >> 2 == b & 3) {
            expect(tile[(n - 1) * n + i], other[i]);
          }
        }
      }
    }
  });

  test(
    'Orbit can be interrupted and inspection transitions are reversible',
    () {
      final game = CayGame()..orbit = true;
      game.update(.05);
      expect(game.angle, greaterThan(CayGame.initialAngle));
      game.drag(-100, 500);
      expect(game.orbit, isFalse);
      expect(game.pitch, greaterThan(0));
      game.inspect = true;
      for (int i = 0; i < 12; i++) {
        game.update(.05);
      }
      expect(game.overhead, 1);
      game.reset();
      for (int i = 0; i < 12; i++) {
        game.update(.05);
      }
      expect(game.overhead, 0);
      expect(game.angle, CayGame.initialAngle);
    },
  );
}
