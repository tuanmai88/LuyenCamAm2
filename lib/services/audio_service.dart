import 'package:flutter/services.dart';
import 'dart:math';

/// Tổng hợp âm thanh piano qua MethodChannel → Android AudioTrack native
/// Không cần bất kỳ package âm thanh nào.
class AudioService {
  static const _ch = MethodChannel('com.eartrainer.app/audio');
  static double volume = 0.8;

  static double _midiToHz(int midi) =>
      440.0 * pow(2.0, (midi - 69) / 12.0);

  static Future<void> playNote(int midi, {double duration = 0.6}) async {
    try {
      await _ch.invokeMethod('playNote', {
        'frequency': _midiToHz(midi),
        'duration':  duration,
        'volume':    volume,
      });
    } catch (_) {
      // Silently ignore if native not available (e.g. emulator without audio)
    }
  }

  static Future<void> playSequence(List<int> midis, {double gap = 0.55}) async {
    for (int i = 0; i < midis.length; i++) {
      await playNote(midis[i]);
      if (i < midis.length - 1) {
        await Future.delayed(Duration(milliseconds: (gap * 1000).round()));
      }
    }
  }

  static Future<void> playSuccess() async {
    for (final midi in [60, 64, 67, 72]) {
      await playNote(midi, duration: 0.25);
      await Future.delayed(const Duration(milliseconds: 160));
    }
  }

  static Future<void> playError() async =>
      playNote(48, duration: 0.3);
}
