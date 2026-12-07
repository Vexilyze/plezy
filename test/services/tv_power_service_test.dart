import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/sleep_timer_service.dart';
import 'package:plezy/services/tv_power_service.dart';

Map<String, dynamic> _state({int generation = 0, int sequence = 0, bool interactive = true}) => {
  'supported': true,
  'isInteractive': interactive,
  'generation': generation,
  'sequence': sequence,
  'lastStandbyAtEpochMs': generation == 0 ? null : 1234000,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('resume snapshot clears a timer even when both standby and wake events were missed', () async {
    final platform = StreamController<Map<String, dynamic>>.broadcast(sync: true);
    var snapshot = _state();
    final power = TvPowerService.forTesting(readState: () async => snapshot, platformEvents: platform.stream);
    final timer = SleepTimerService.withClock(() => DateTime.fromMillisecondsSinceEpoch(1233000), tvPower: power);
    var completions = 0;
    timer.bindPlayback(owner: Object(), onComplete: () => completions++);
    await power.refresh();
    timer.armEndOfVideo();
    expect(timer.isActive, isTrue);

    // Android kept the OFF generation while Dart was frozen through OFF and ON.
    snapshot = _state(generation: 1, sequence: 2);
    await power.refresh();
    timer.notifyVideoCompleted();
    timer.restartIfNeeded();
    expect(timer.isActive, isFalse);
    expect(completions, 0);
    expect(power.state.isInteractive, isTrue);
    expect(power.state.lastStandbyAt, DateTime.fromMillisecondsSinceEpoch(1234000));

    timer.dispose();
    await power.dispose();
    await platform.close();
  });

  test('first awake snapshot preserves a newly selected timer but cancels an older automatic restart', () async {
    final platform = StreamController<Map<String, dynamic>>.broadcast(sync: true);
    final firstReply = Completer<Map<String, dynamic>>();
    final power = TvPowerService.forTesting(readState: () => firstReply.future, platformEvents: platform.stream);
    var now = DateTime.fromMillisecondsSinceEpoch(1235000);
    final timer = SleepTimerService.withClock(() => now, tvPower: power);
    timer.armEndOfVideo();
    firstReply.complete(_state(generation: 1, sequence: 2)); // standby at 1234000, before this selection
    await power.refresh();
    expect(timer.isEndOfVideoMode, isTrue);

    // Reentry should not pretend that an old timer is a fresh user selection.
    final owner = Object();
    now = DateTime.fromMillisecondsSinceEpoch(1233000);
    timer.bindPlayback(owner: owner, onComplete: () {});
    timer.startTimer(const Duration(minutes: 30));
    timer.unbindPlayback(owner);
    now = DateTime.fromMillisecondsSinceEpoch(1235000);
    timer.bindPlayback(owner: Object(), onComplete: () {});
    timer.restartIfNeeded();
    platform.add(_state(generation: 2, sequence: 4));
    expect(timer.isActive, isFalse);
    expect(timer.originalDuration, isNull);
    timer.dispose();
    await power.dispose();
    await platform.close();
  });

  test('late method replies cannot undo standby or a newer wake event', () async {
    final platform = StreamController<Map<String, dynamic>>.broadcast(sync: true);
    final reply = Completer<Map<String, dynamic>>();
    final power = TvPowerService.forTesting(readState: () => reply.future, platformEvents: platform.stream);
    final states = <TvPowerState>[];
    final subscription = power.events.listen(states.add);
    final pending = power.refresh();
    platform.add(_state(generation: 1, sequence: 1, interactive: false));
    platform.add(_state(generation: 1, sequence: 2));
    reply.complete(_state());
    final current = await pending;
    expect(current.generation, 1);
    expect(current.isInteractive, isTrue);
    expect(states.map((state) => state.isInteractive), [false, true]);
    await subscription.cancel();
    await power.dispose();
    await platform.close();
  });

  test('temporary lifecycle overlays and repeated awake snapshots preserve the timer', () async {
    final platform = StreamController<Map<String, dynamic>>.broadcast(sync: true);
    final power = TvPowerService.forTesting(readState: () async => _state(), platformEvents: platform.stream);
    final timer = SleepTimerService.withClock(DateTime.now, tvPower: power);
    timer.armEndOfVideo();
    await power.refresh();
    final revision = timer.revision;
    power.didChangeAppLifecycleState(AppLifecycleState.inactive);
    power.didChangeAppLifecycleState(AppLifecycleState.paused);
    power.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await power.refresh();
    expect(timer.isEndOfVideoMode, isTrue);
    expect(timer.revision, revision);

    platform.add(_state(generation: 1, sequence: 1, interactive: false));
    final cancelledRevision = timer.revision;
    platform.add(_state(generation: 1, sequence: 1, interactive: false));
    platform.add(_state(generation: 1, sequence: 2));
    expect(timer.isActive, isFalse);
    expect(timer.revision, cancelledRevision);

    timer.armEndOfVideo();
    expect(timer.isEndOfVideoMode, isTrue);
    timer.dispose();
    await power.dispose();
    await platform.close();
  });
}
