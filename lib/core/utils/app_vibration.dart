import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';
import 'package:ticboom/core/utils/app_key_store.dart';

/// Helper statico per la vibrazione del dispositivo all'esplosione della
/// bomba: chiede lo switch "Vibrazione Esplosione Bomba" persistito nelle
/// impostazioni (AppKeyStore.explosionVibrationEnabled) prima di vibrare.
/// Chiave assente => vibrazione disattivata (default OFF).
abstract final class AppVibration {
  static const _defaultEnabled = false;

  /// Vibrazione lunga "da esplosione":
  /// - Android con controllo ampiezza: pattern 600ms intenso, pausa 150ms,
  ///   300ms medi.
  /// - Android senza controllo ampiezza: stesso pattern senza intensità.
  /// - iOS (pattern e intensità non supportati dal pacchetto): sequenza
  ///   simulata di 3 vibrazioni brevi ravvicinate, ~1.2s percepiti.
  /// - Piattaforme senza vibratore: colpo aptico forte come fallback.
  static Future<void> explosion() async {
    if (!_enabled()) {
      return;
    }
    final hasVibrator = await Vibration.hasVibrator();
    if (!hasVibrator) {
      await HapticFeedback.heavyImpact();
      return;
    }
    final hasAmplitudeControl = await Vibration.hasAmplitudeControl();
    if (hasAmplitudeControl) {
      await Vibration.vibrate(
        pattern: const [0, 600, 150, 300],
        intensities: const [0, 255, 0, 160],
      );
      return;
    }
    if (Platform.isIOS) {
      await Vibration.vibrate();
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await Vibration.vibrate();
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await Vibration.vibrate();
      return;
    }
    await Vibration.vibrate(pattern: const [0, 600, 150, 300]);
  }

  /// True se lo switch "Vibrazione Esplosione Bomba" è attivo. Lettura
  /// sincrona: SharedPreferences è già caricato dai core bindings prima di
  /// ogni schermata.
  static bool _enabled() {
    final preferences = Get.find<SharedPreferences>();
    return preferences.getBool(AppKeyStore.explosionVibrationEnabled) ??
        _defaultEnabled;
  }
}
