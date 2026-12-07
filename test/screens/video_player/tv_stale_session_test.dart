import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/screens/video_player/tv_stale_session.dart';

void main() {
  late DateTime now;
  late TvStaleSession session;
  setUp(() {
    now = DateTime(2026, 12, 7, 20);
    session = TvStaleSession(now: () => now);
  });

  test('expires at 30 minutes even when no timer ran in standby', () {
    session.background();
    now = now.add(const Duration(minutes: 30));
    expect(session.expireIfNeeded(), isTrue);
    session.foreground();
    expect(session.expired, isTrue);
  });

  test('a short break preserves playback and starts a new absence next time', () {
    session.background();
    now = now.add(const Duration(minutes: 29, seconds: 59));
    expect(session.expireIfNeeded(), isFalse);
    session.foreground();
    now = now.add(const Duration(days: 1));
    expect(session.expireIfNeeded(), isFalse);
    session.background();
    expect(session.expireIfNeeded(), isFalse);
  });

  test('hidden, paused and repeated native snapshots cannot extend the deadline', () {
    final standbyAt = now;
    expect(session.background(), isTrue);
    now = now.add(const Duration(minutes: 20));
    expect(session.background(), isFalse);
    expect(session.background(at: standbyAt), isFalse);
    now = now.add(const Duration(minutes: 10));
    expect(session.expireIfNeeded(), isTrue);
  });

  test('native OFF discovered on wake expires a resident player', () {
    final standbyAt = now.add(const Duration(minutes: 1));
    now = now.add(const Duration(hours: 8));
    expect(session.background(at: standbyAt), isTrue);
    expect(session.expireIfNeeded(), isTrue);
  });

  test('a new launch ignores OFF history predating its own session', () {
    expect(session.background(at: now.subtract(const Duration(hours: 8))), isFalse);
    expect(session.isAway, isFalse);
    expect(session.expireIfNeeded(), isFalse);
  });

  test('a short resumed session ignores its previously consumed native OFF', () {
    final standbyAt = now;
    session.background(at: standbyAt);
    now = now.add(const Duration(minutes: 1));
    session.foreground();
    now = now.add(const Duration(hours: 8));
    expect(session.background(at: standbyAt), isFalse);
    expect(session.expireIfNeeded(), isFalse);
  });
}
