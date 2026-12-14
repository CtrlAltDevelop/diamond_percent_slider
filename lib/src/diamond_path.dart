import 'dart:ui';

/// The most sizes kept; a slider uses two or three, so this is slack.
const int diamondPathCacheLimit = 16;

final Map<double, Path> _cache = <double, Path>{};

/// Number of cached paths, for tests.
int get diamondPathCacheSize => _cache.length;

/// A diamond centred on the origin, [size] across.
///
/// Cached per size and shared, so it must be drawn after a translate and never
/// mutated. Saves building a Path per node per paint.
Path diamondPathOfSize(double size) {
  final Path? hit = _cache.remove(size);
  if (hit != null) return _cache[size] = hit;
  if (_cache.length >= diamondPathCacheLimit) {
    _cache.remove(_cache.keys.first);
  }
  final double half = size / 2;
  return _cache[size] = Path()
    ..moveTo(0, -half)
    ..lineTo(half, 0)
    ..lineTo(0, half)
    ..lineTo(-half, 0)
    ..close();
}
