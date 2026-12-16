import 'dart:async';
import 'dart:ui';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/app_settings.dart';

/// How a GlassSurface paints itself.
enum GlassMode {
  /// Blur + saturation boost + specular rim — the full look.
  full,

  /// Blur and tint only: cheaper, for weaker devices.
  simple,

  /// Opaque surface, no backdrop reads at all.
  off,
}

/// What this device can afford when the user leaves the setting on "auto".
/// Starts at [GlassMode.full]; [FrameBudgetMonitor] demotes it to
/// [GlassMode.simple] (remembered across launches) if frames run late.
final deviceGlassCapabilityProvider = NotifierProvider<DeviceGlassCapability, GlassMode>(DeviceGlassCapability.new);

class DeviceGlassCapability extends Notifier<GlassMode> {
  static const _key = 'glass.autoDemoted';

  @override
  GlassMode build() {
    unawaited(_load());
    return GlassMode.full;
  }

  Future<void> _load() async {
    if (await ref.read(settingsPrefsProvider).getBool(_key) ?? false) state = GlassMode.simple;
  }

  Future<void> demote() async {
    if (state == GlassMode.simple) return;
    state = GlassMode.simple;
    await ref.read(settingsPrefsProvider).setBool(_key, true);
  }
}

/// The user's preference resolved against the device and system settings.
GlassMode resolveGlassMode({
  required GlassPreference preference,
  required GlassMode capability,
  required bool highContrast,
}) {
  if (highContrast) return GlassMode.off;
  return switch (preference) {
    GlassPreference.off => GlassMode.off,
    GlassPreference.simple => GlassMode.simple,
    GlassPreference.full => GlassMode.full,
    GlassPreference.auto => capability,
  };
}

/// Hands the resolved mode and the reduce-motion flag down to every
/// GlassSurface without each one needing a ProviderScope lookup.
class GlassScope extends InheritedWidget {
  const GlassScope({super.key, required this.mode, required this.reduceMotion, required super.child});

  final GlassMode mode;
  final bool reduceMotion;

  static GlassScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassScope>() ??
      const GlassScope(mode: GlassMode.simple, reduceMotion: false, child: SizedBox.shrink());

  @override
  bool updateShouldNotify(GlassScope oldWidget) => mode != oldWidget.mode || reduceMotion != oldWidget.reduceMotion;
}

/// Watches real frame timings while full glass is on. If too many frames
/// miss the display's budget, asks [onSlow] to fall back to simple glass.
/// Samples once per app run, after a warm-up, so it costs nothing later.
class FrameBudgetMonitor {
  FrameBudgetMonitor({required this.onSlow, this.sampleSize = 180, this.slowShare = 0.2});

  final VoidCallback onSlow;
  final int sampleSize;
  final double slowShare;

  final List<FrameTiming> _samples = [];
  Timer? _warmUp;
  bool _registered = false;

  bool get isActive => _warmUp != null || _registered;

  void start() {
    if (isActive) return;
    _samples.clear();
    // Skip start-up frames (shader warm-up, first layout).
    _warmUp = Timer(const Duration(seconds: 3), () {
      _warmUp = null;
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
      _registered = true;
    });
  }

  /// Safe at any point: during the warm-up nothing is registered yet, so
  /// only the timer is cancelled (removing an unregistered callback asserts).
  void stop() {
    _warmUp?.cancel();
    _warmUp = null;
    if (_registered) {
      _registered = false;
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
  }

  void _onTimings(List<FrameTiming> timings) {
    _samples.addAll(timings);
    if (_samples.length < sampleSize) return;
    final refresh = PlatformDispatcher.instance.views.firstOrNull?.display.refreshRate ?? 60;
    final budget = Duration(microseconds: (1e6 / refresh * 1.5).round());
    final slow = _samples.where((t) => t.totalSpan > budget).length;
    stop();
    if (slow / _samples.length >= slowShare) onSlow();
  }
}
