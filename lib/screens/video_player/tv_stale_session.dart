/// Tracks one TV player's absence without a timer: Android can freeze Dart
/// while the panel is off, so the decision is made from timestamps on return.
class TvStaleSession {
  TvStaleSession({DateTime Function()? now}) : _now = now ?? DateTime.now {
    _foregroundSince = _now();
  }

  static const expiry = Duration(minutes: 30);
  final DateTime Function() _now;
  late DateTime _foregroundSince;
  DateTime? _awaySince;
  bool _expired = false;

  bool get isAway => _awaySince != null;
  bool get expired => _expired;

  /// Returns true only for the first signal of this absence. A native OFF
  /// snapshot can arrive after Flutter's hidden/paused callbacks.
  bool background({DateTime? at}) {
    final time = at ?? _now();
    // A newly launched player must not inherit yesterday's retained OFF.
    if (_expired || time.isBefore(_foregroundSince)) return false;
    final first = _awaySince == null;
    if (first || time.isBefore(_awaySince!)) _awaySince = time;
    return first;
  }

  bool expireIfNeeded() {
    final awaySince = _awaySince;
    if (awaySince != null && _now().difference(awaySince) >= expiry) _expired = true;
    return _expired;
  }

  /// Call only after checking expiry and the power snapshot. Short breaks
  /// keep the current player; subsequent wakes cannot reuse that old OFF.
  void foreground() {
    if (_expired) return;
    _awaySince = null;
    _foregroundSince = _now();
  }
}
