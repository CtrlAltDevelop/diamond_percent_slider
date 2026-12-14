import 'package:diamond_percent_slider/src/diamond_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('diamondPathOfSize', () {
    test('returns the same Path instance for the same size', () {
      expect(identical(diamondPathOfSize(8), diamondPathOfSize(8)), isTrue);
    });

    test('returns different paths for different sizes', () {
      expect(
        diamondPathOfSize(8).getBounds().width,
        isNot(diamondPathOfSize(14).getBounds().width),
      );
    });

    test('is centred on the origin and as wide as asked', () {
      final bounds = diamondPathOfSize(10).getBounds();
      expect(bounds.center.dx, 0);
      expect(bounds.center.dy, 0);
      expect(bounds.width, 10);
    });

    test('stays bounded however many sizes are requested', () {
      for (var i = 1; i <= 200; i++) {
        diamondPathOfSize(i.toDouble());
      }
      expect(diamondPathCacheSize, lessThanOrEqualTo(diamondPathCacheLimit));
    });
  });
}
