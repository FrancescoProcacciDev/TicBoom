import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ticboom/core/routing/app_route.dart';
import 'package:ticboom/core/utils/app_key_store.dart';
import 'package:ticboom/l10n/app_localizations.dart';

/// Controller della splash screen con caricamento REALE a step.
///
/// La barra non è un timer finto: il progresso sale solo quando un task di
/// avvio vero viene completato (pesi: prefs ~15%, logo asset ~35%, l10n ~20%,
/// warm-up + buffer ~30%). Terminati tutti i task reali — e rispettata la
/// durata minima di visibilità — la barra completa visivamente il 100% e la
/// navigazione verso la home parte AUTOMATICAMENTE (una sola volta, guard
/// anti doppio nav). Un timeout di sicurezza (5s) porta comunque a home se
/// qualcosa si blocca.
class SplashController extends GetxController {
  /// Durata minima di visibilità della splash (brand visibility), combinata
  /// col tempo reale dei task: se i task finiscono prima, il residuo è solo
  /// buffer di visibilità, non "caricamento".
  static const Duration _minSplashDuration = Duration(milliseconds: 2500);

  /// Timeout di sicurezza complessivo: dopo 5s si va comunque a home.
  static const Duration _safetyTimeout = Duration(seconds: 5);

  /// Timeout difensivo per il precache del logo: se lo stream dell'immagine
  /// non emette, il task di warm-up non deve bloccare lo splash.
  static const Duration _precacheTimeout = Duration(seconds: 2);

  /// Timeout difensivo per il task di decodifica del logo: se il codec resta
  /// appeso (asset anomalo), il task viene saltato e si prosegue comunque.
  static const Duration _decodeLogoTimeout = Duration(seconds: 3);

  /// Timeout difensivo per l'attesa del frame nella verifica l10n: con l'app
  /// in background i frame sono sospesi e senza timeout il task resterebbe
  /// appeso. In caso di timeout la verifica viene saltata in silenzio.
  static const Duration _endOfFrameTimeout = Duration(seconds: 2);

  /// Pausa dopo il raggiungimento del 100%: dà al TweenAnimationBuilder
  /// della pagina (700ms) il tempo di completare visivamente la barra prima
  /// della navigazione, altrimenti l'utente non vede mai il 100%.
  static const Duration _completedDisplayDuration =
      Duration(milliseconds: 750);

  /// Percentuale mostrata al completamento di ciascun task:
  /// prefs 15% → logo 50% → l10n 70% → warm-up/buffer 100%.
  static const List<int> _stepPercents = [15, 50, 70, 100];

  /// Percentuale corrente della miccia (0-100), aggornata per step
  /// COMPLETATO (mai a tick arbitrari). Le transizioni visive sono smussate
  /// dal TweenAnimationBuilder nella pagina.
  final percent = 0.obs;

  bool _navigated = false;
  late final DateTime _startedAt;
  Timer? _safetyTimer;

  /// Context della pagina splash, allegato dal widget al primo build: serve
  /// ai task di avvio che devono risolvere AppLocalizations (Get.context è
  /// null perché l'app usa MaterialApp.router, non GetMaterialApp).
  final Completer<BuildContext> _splashContext = Completer<BuildContext>();
  BuildContext? _splashContextValue;

  /// Registra il BuildContext della pagina splash (idempotente).
  void attachSplashContext(BuildContext context) {
    if (_splashContext.isCompleted) {
      return;
    }
    _splashContextValue = context;
    _splashContext.complete(context);
  }

  /// Attende il context della splash con timeout: se non arriva in tempo, il
  /// task l10n viene saltato in silenzio e lo splash prosegue.
  Future<BuildContext?> _waitForSplashContext() async {
    if (_splashContext.isCompleted) {
      return _splashContextValue;
    }
    try {
      return await _splashContext.future.timeout(const Duration(seconds: 5));
    } on TimeoutException {
      return null;
    }
  }

  @override
  void onInit() {
    super.onInit();
    _startedAt = DateTime.now();
    _safetyTimer = Timer(_safetyTimeout, goHome);
    unawaited(_runStartupTasks());
  }

  @override
  void onClose() {
    _safetyTimer?.cancel();
    super.onClose();
  }

  /// Sequenza reale di avvio: ogni task aggiorna il progresso solo quando
  /// è terminato (in successo o fallimento loggato).
  Future<void> _runStartupTasks() async {
    // Task 1 (~15%): configurazione/preferenze.
    try {
      await _readStartupPreferences();
    } catch (e, s) {
      _logStepFailure('lettura preferenze', e, s);
    }
    percent.value = _stepPercents[0];

    // Task 2 (~35%): decodifica asset grafici principali.
    try {
      await _decodeLogoAsset().timeout(_decodeLogoTimeout);
    } catch (e, s) {
      _logStepFailure('decodifica logo', e, s);
    }
    percent.value = _stepPercents[1];

    // Task 3 (~20%): verifica risorse localizzate. Il context arriva dalla
    // pagina via [attachSplashContext]; se non arriva entro 5s il task viene
    // saltato in silenzio e lo splash prosegue come prima.
    try {
      final context = await _waitForSplashContext();
      if (context != null && context.mounted) {
        await _verifyLocalizedResources(context);
      }
    } catch (e, s) {
      _logStepFailure('risorse localizzate', e, s);
    }
    percent.value = _stepPercents[2];

    // Task 4 (~30% residuo): warm-up reale + buffer di durata minima.
    try {
      await _warmUpHomeResources();
    } catch (e, s) {
      _logStepFailure('warm-up risorse home', e, s);
    }
    percent.value = _stepPercents[3];

    // Pausa di completamento visivo: senza questa attesa la navigazione
    // parte nello stesso frame del 100% e la barra non mostra mai l'arrivo
    // a 100 (resta visivamente ferma all'ultimo step, il 70%).
    await Future<void>.delayed(_completedDisplayDuration);

    // Caricamento reale COMPLETATO: auto-navigazione verso la home, una
    // sola volta (goHome contiene il guard anti doppio nav).
    goHome();
  }

  /// Task 1 (~15%): lettura configurazione/preferenze.
  ///
  /// Le SharedPreferences sono già aperte da App prima di runApp
  /// (app.dart: `await SharedPreferences.getInstance()`); qui si verifica
  /// che le chiavi realmente usate dall'app siano leggibili:
  /// - [AppKeyStore.onboardingAccepted]: letto dal guard onboarding;
  /// - [AppKeyStore.soundFxMuted]: letto da HomeController.
  Future<void> _readStartupPreferences() async {
    final preferences = Get.find<SharedPreferences>();
    final onboardingAccepted =
        preferences.getBool(AppKeyStore.onboardingAccepted) ?? false;
    final soundFxMuted = preferences.getBool(AppKeyStore.soundFxMuted);
    debugPrint(
      'Splash: preferenze leggibili '
      '(onboardingAccepted=$onboardingAccepted, soundFxMuted=$soundFxMuted).',
    );
  }

  /// Task 2 (~35%): decodifica reale dell'asset logo che la splash mostra.
  ///
  /// Carica i byte da rootBundle e li decodifica con il codec dell'engine
  /// (dart:ui instantiateImageCodec), attendendo il primo frame.
  Future<void> _decodeLogoAsset() async {
    final data = await rootBundle.load('assets/images/logo.jpg');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    debugPrint(
      'Splash: logo decodificato (${frame.image.width}x${frame.image.height}).',
    );
    frame.image.dispose();
    codec.dispose();
  }

  /// Task 3 (~20%): verifica che le risorse localizzate siano risolvibili.
  ///
  /// Verifica a runtime che AppLocalizations risolva una chiave usata dalla
  /// splash, usando il context allegato dalla pagina.
  Future<void> _verifyLocalizedResources(BuildContext context) async {
    // Timeout difensivo: con l'app in background i frame sono sospesi e
    // senza timeout l'attesa resterebbe appesa. Si prosegue comunque.
    try {
      await WidgetsBinding.instance.endOfFrame.timeout(_endOfFrameTimeout);
    } on TimeoutException {
      debugPrint('Splash: endOfFrame in timeout, verifica l10n saltata.');
      return;
    }
    if (!context.mounted) {
      debugPrint('Splash: context non montato, verifica l10n saltata.');
      return;
    }
    final l10n = AppLocalizations.of(context);
    if (l10n.loadingFuse.isEmpty) {
      throw StateError('Chiavi l10n della splash non risolvibili.');
    }
    debugPrint('Splash: chiavi AppLocalizations risolte a runtime.');
  }

  /// Task 4 (~30% residuo): warm-up reale + buffer di durata minima.
  ///
  /// - Pre-cache del logo nel Flutter ImageCache (quello usato da Image.asset
  ///   della hero): reale warm-up, evita jank al primo paint.
  /// - Il residuo è un buffer che porta la durata totale a ~2,5s. NON è un
  ///   timer finto di caricamento: serve solo a garantire una durata minima
  ///   di visibilità del brand, così la splash non lampeggia se i task reali
  ///   finiscono prima (task di "margin/buffer" dichiarato).
  Future<void> _warmUpHomeResources() async {
    final context = _splashContextValue;
    if (context != null && context.mounted) {
      await precacheImage(
        const AssetImage('assets/images/logo.jpg'),
        context,
      ).timeout(_precacheTimeout);
    }
    final remaining = _minSplashDuration - DateTime.now().difference(_startedAt);
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }
  }

  /// Logga il fallimento di un task e prosegue: la navigazione non viene
  /// mai bloccata da una splash rotta.
  void _logStepFailure(String task, Object error, StackTrace stackTrace) {
    debugPrint('Splash: task "$task" fallito, si prosegue comunque: $error');
    debugPrint('$stackTrace');
  }

  /// Ciclo dei puntini rimosso: la pill top del nuovo design contiene solo
  /// un puntino "ping" animato, senza testo e senza frame ellipsis.

  /// Naviga verso la home una sola volta (guard anti doppio nav), chiamata
  /// automaticamente a caricamento reale completato oppure dal timeout di
  /// sicurezza.
  void goHome() {
    if (_navigated) {
      return;
    }
    _navigated = true;
    // Garanzia di completamento: qualunque percorso porti alla home
    // (sequenza normale oppure timer di sicurezza), la barra termina
    // sempre visivamente al 100%.
    percent.value = _stepPercents[3];
    Get.find<GoRouter>().go(AppRoute.home.path);
  }
}
