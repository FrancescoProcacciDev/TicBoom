---
name: TicBoom Modifiche
description: Contesto e regole per modificare l'app TicBoom (Flutter/GetX).
  Usare quando l'utente chiede qualsiasi modifica al codice di questo progetto.
---

## Contesto (NON ri-analizzare il progetto da zero)
Tutto è documentato in `README.md`: stack, architettura, rotte, flusso di
gioco, persistenza, tema, debito tecnico. Leggilo come fonte di verità; se
un dettaglio manca, verifica solo il file specifico coinvolto.

Stack: Flutter 3.50 / Dart 3.14 via FVM · GetX + go_router +
shared_preferences · offline · l10n it/en. Architettura feature-first:
`lib/core/` (trasversale) + `lib/features/<feature>/view/...`.

## Regole
1. Applica solo la modifica richiesta: niente refactor non richiesti.
2. `core/` non importa `features/`; le feature non si importano tra loro.
3. Controller GetX via binding di rotta (eccezioni: customCategory, gamePlay, gameOver).
4. Chiavi persistenza solo in `lib/core/utils/app_key_store.dart`;
   stringhe utente solo in `lib/l10n/app_it.arb` + `app_en.arb`.
5. Tema scuro via `app_colors.dart` / `app_text_styles.dart`; il light
   theme è inerte di proposito.

## Non toccare senza approvazione esplicita
- `lib/app.dart` (bypass onboarding deliberato)
- `lib/core/game/timer_range.dart` (contiene range di test commentati)
- `android/app/ticboom-release-key.jks` e `android/key.properties`
- `assets/data/questions_*.json` (chiavi categoria identiche it/en)

## Verifica
Dopo la modifica: `fvm flutter analyze`. Se la modifica è sostanziale,
aggiorna il README.