import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../utils/app_logger.dart';
import 'tv_sleep_service.dart';

class TvPowerState {
  const TvPowerState({
    this.supported = false,
    this.isInteractive = true,
    this.generation = 0,
    this.sequence = -1,
    this.lastStandbyAt,
  });

  final bool supported;
  final bool isInteractive;
  final int generation;
  final int sequence;
  final DateTime? lastStandbyAt;

  factory TvPowerState.fromMap(Map<dynamic, dynamic> data) {
    final standbyAt = data['lastStandbyAtEpochMs'] as int?;
    return TvPowerState(
      supported: data['supported'] == true,
      isInteractive: data['isInteractive'] != false,
      generation: (data['generation'] as num?)?.toInt() ?? 0,
      sequence: (data['sequence'] as num?)?.toInt() ?? 0,
      lastStandbyAt: standbyAt == null ? null : DateTime.fromMillisecondsSinceEpoch(standbyAt),
    );
  }
}

/// Actual Android TV standby, independent of temporary overlays or app switching.
/// The native snapshot retains OFF history if Flutter was suspended until wake.
class TvPowerService with WidgetsBindingObserver {
  TvPowerService._() : _readStateOverride = null, _platformEventsOverride = null;

  @visibleForTesting
  TvPowerService.forTesting({
    required Future<Map<dynamic, dynamic>?> Function() readState,
    required Stream<Map<dynamic, dynamic>> platformEvents,
  }) : _readStateOverride = readState,
       _platformEventsOverride = platformEvents;

  static final instance = TvPowerService._();
  static const eventChannel = EventChannel('com.vexilyze/tv_power');
  final Future<Map<dynamic, dynamic>?> Function()? _readStateOverride;
  final Stream<Map<dynamic, dynamic>>? _platformEventsOverride;
  final _events = StreamController<TvPowerState>.broadcast(sync: true);
  StreamSubscription<dynamic>? _subscription;
  bool _started = false;
  Future<TvPowerState>? _refreshing;
  TvPowerState _state = const TvPowerState();

  TvPowerState get state => _state;
  Stream<TvPowerState> get events => _events.stream;

  void ensureStarted() {
    if (_started || (_readStateOverride == null && !TvSleepService.isAndroidTv)) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _subscription = (_platformEventsOverride ?? eventChannel.receiveBroadcastStream()).listen(
      (dynamic event) {
        if (event is Map) _apply(event);
      },
      onError: (Object error) {
        if (error is! MissingPluginException) appLogger.w('TV power observation failed', error: error);
      },
    );
    unawaited(refresh());
  }

  Future<TvPowerState> refresh() {
    ensureStarted();
    if (!_started) return Future.value(_state);
    return _refreshing ??= _readState().whenComplete(() => _refreshing = null);
  }

  Future<TvPowerState> _readState() async {
    try {
      final data = await (_readStateOverride?.call() ?? TvSleepService.channel.invokeMapMethod('getPowerState'));
      if (data != null) _apply(data);
    } on MissingPluginException {
      // Older hosts and non-Android test engines have no standby channel.
    } on PlatformException catch (error) {
      appLogger.w('Could not read TV power state', error: error);
    }
    return _state;
  }

  void _apply(Map<dynamic, dynamic> data) {
    final next = TvPowerState.fromMap(data);
    // A method reply can arrive after a newer event. Never roll back OFF history
    // or turn a delayed pre-wake snapshot into another apparent standby.
    if (!next.supported || next.sequence <= _state.sequence) return;
    _state = next;
    _events.add(next);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  @visibleForTesting
  Future<void> dispose() async {
    if (_started) WidgetsBinding.instance.removeObserver(this);
    await _subscription?.cancel();
    await _events.close();
  }
}
