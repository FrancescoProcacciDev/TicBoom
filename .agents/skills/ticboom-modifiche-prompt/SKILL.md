---
name: ticboom-modifiche-prompt
description: Contesto e regole per modificare l'app TicBoom (Flutter/GetX). Usare quando l'utente chiede qualsiasi modifica al codice di questo progetto: evita di ri-analizzare struttura, design e funzionalità e parti dal contesto già documentato.
---

# Contesto progetto TicBoom

**NON ri-analizzare il progetto da zero.** Tutto è già documentato in `README.md`
(nella root del progetto): stack, architettura, rotte, flusso di gioco,
persistenza, tema, audio, l10n, debito tecnico (§13) e linee guida per agenti
AI (§15). Il README è la fonte di verità: se un dettaglio che serve non c'è,
verifica **solo** il file specifico coinvolto nella richiesta, non tutto il progetto.

## Stack in sintesi

- Flutter 3.50 / Dart 3.14 via **FVM** (`.fvmrc`) · Android + iOS · 100% offline, nessun backend
- **GetX** (stato/DI) + **go_router** (navigazione) + **shared_preferences** (persistenza)
- **audioplayers** + **vibration** (audio/feedback) · **google_fonts** (Space Grotesk + Geist)
- l10n it/en (`intl` + `flutter_localizations`)
- Comandi: `fvm flutter run -t lib/entrypoints/<env>/main.dart` con `<env>` = dev | test | prod

## Architettura in sintesi

Feature-first + Clean Architecture leggera:

- `lib/core/` — trasversale: game (game_service, game_session, timer_range,
  sound_fx, bgm, category_style), questions (asset + custom), routing
  (12 rotte + guard in `lib/core/routing/app_route.dart`), styles, view (tema
  + widget comuni), utils, config, bindings
- `lib/features/<feature>/view/{pages,controllers,bindings,widgets}` —
  feature: splash, onboarding (bypassata), home, setup, game, rules, settings,
  profile (stub), party_rooms (placeholder), vault_records (placeholder)
- Flusso chiave: Home → "GIOCA SUBITO" → setup → `GameService.startGame()` →
  `/game-play` → esplosione → `/game-over`

## Regole da rispettare

1. Applica **solo la modifica richiesta**: niente refactor, rinomine o pulizie
   non richieste. Se la richiesta è ambigua, chiedi prima di implementare.
2. Regole di dipendenza: `core/` non importa `features/`; le feature non si
   importano tra loro — collaborazione solo via router e binding GetX.
3. Controller GetX via **binding di rotta** (eccezioni esistenti senza binding:
   `customCategory`, `gamePlay`, `gameOver` con `Get.put` in pagina).
4. Chiavi di persistenza **solo** in `lib/core/utils/app_key_store.dart`;
   stringhe utente **solo** in `lib/l10n/app_it.arb` (template) + `app_en.arb`.
5. Colori da `lib/core/styles/app_colors.dart`, testi da
   `lib/core/styles/app_text_styles.dart`. Tema scuro (sfondo `#121318`);
   il light theme è di fatto inerte **di proposito**, non "sistemarlo" senza richiesta.

## Non toccare senza approvazione esplicita dell'utente

- `lib/app.dart` — bypass onboarding deliberato (righe ~22-27)
- `lib/core/game/timer_range.dart` — contiene range di test (3 s) committati
  come commento: prima di ogni build verificare che i valori classici 45–120
  siano attivi
- `android/app/ticboom-release-key.jks` e `android/key.properties` —
  keystore release, insostituibili per pubblicare
- `assets/data/questions_it.json` / `questions_en.json` — le chiavi di
  categoria devono restare identiche tra le due lingue

## Debito già noto (non "scoprirla", va segnalata solo se va toccata)

Selettore giocatori nascosto (sempre 4) · stub/placeholder: profile,
party_rooms, vault_records · dipendenze mai usate (dio, ecc.) · debugPrint
diagnostici attivi.

## Verifica dopo la modifica

Nessun test né CI: lancia `fvm flutter analyze` e correggi eventuali errori.
Se la modifica è sostanziale (nuova feature, rotta, chiave di persistenza),
**aggiorna il README**.
