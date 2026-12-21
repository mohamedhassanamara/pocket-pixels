import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Haptic { light, medium, heavy, select }

class HapticsService {
  bool enabled = true;

  void fire(Haptic kind) {
    if (!enabled) return;
    unawaited(switch (kind) {
      Haptic.light => HapticFeedback.lightImpact(),
      Haptic.medium => HapticFeedback.mediumImpact(),
      Haptic.heavy => HapticFeedback.heavyImpact(),
      Haptic.select => HapticFeedback.selectionClick(),
    });
  }
}

final hapticsProvider = Provider<HapticsService>((ref) => HapticsService());
