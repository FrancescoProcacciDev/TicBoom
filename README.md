# TicBoom

> Documento di onboarding del progetto. Ogni informazione qui presente è stata verificata sul codice sorgente (working tree, branch `dev`).
> Ultima revisione: **15 dicembre 2026**.

TicBoom è un **gioco party per smartphone** in cui i giocatori devono rispondere a domande a scelta multipla prima che la "bomba" esploda. Il dispositivo passa di mano in mano: chi lo tiene in mano quando la bomba esplode perde. La durata della bomba è **segreta** e casuale, quindi ogni manche crea tensione.

L'app è **100% offline**: nessun backend, nessun account, nessuna telemetria. Le domande sono distribuite come asset JSON dentro l'app e le categorie personalizzate sono salvate localmente.

---

## 1. Stato del progetto

| Aspetto | Stato |
| --- | --- |
| Fase | **In evoluzione attiva** — feature core funzionanti, numerose aree in costruzione |
| Piattaforme | Android e iOS |
| Versione dichiarata | `1.0.0+3` (`pubspec.yaml:19`) |
| Ultima modifica | 15/12/2026 — splash: la barra di caricamento completa visivamente al 100% prima della navigazione |
| Test automatici | **Assenti** (nessuna directory `test/`) |
| CI/CD | **Assente** |
| Licenza | **Assente** (nessun file `LICENSE`) |
| Static analysis | 0 error, 0 warning, 5 info (3 `prefer_initializing_formals` + 2 deprecazioni nel file generato l10n, vedi §14) |
| Branch di lavoro corrente | `dev` |

> **Attenzione**: questo documento descrive lo stato attuale, non una visione di progetto. Diverse sezioni marcate come *non attivo* o *debito noto* (§13) sono codice presente ma non raggiungibile dall'utente.

---

## 2. Stack tecnologico

**Flutter 3.50.0** (stable) · **Dart 3.14.0** · gestito con **FVM 4.0.5**

| Ambito | Tecnologia | Versione |
| --- | --- | --- |
| Framework UI | Flutter | 3.50.0 (pin in `.fvmrc`) |
| Linguaggio | Dart | SDK `^3.14.0` |
| State management / DI | GetX | `^4.7.3` |
| Navigazione | go_router | `^18.1.4` |
| Persistenza locale | shared_preferences | `^2.5.6` |
| Audio | audioplayers | `^6.4.0` |
| Vibrazione (esplosione e haptics di gioco) | vibration | `^3.2.1` |
| Networking (predisposto, non usato) | dio | `^5.11.1` |
| Localizzazione | flutter_localizations + intl | intl `^0.20.3` |
| Font | google_fonts | `^9.0.0` |
| Material components | material_ui | `^1.1.0` |
| Device info | device_info_plus | `^13.3.0` *(non usata)* |
| App info | package_info_plus | `^10.2.2` *(non usata)* |
| Display mode | flutter_displaymode | `^0.7.0` *(non usata)* |
| Link esterni | url_launcher | `^6.3.3` *(non usata)* |
| Placeholder UI | skeletonizer | `^3.0.0` *(non usata)* |
| Lint | flutter_lints | `^6.0.0` |
| Icone app | flutter_launcher_icons | `^0.14.4` |
| Splash nativo | flutter_native_splash | `^2.4.8` |
| Icone Cupertino | cupertino_icons | `^1.0.8` |

### Toolchain native

| Piattaforma | Dettaglio |
| --- | --- |
| Android | Gradle `9.5.0`, Android Gradle Plugin `9.3.1`, Kotlin `2.4.20`, Java/JVM `17`, `applicationId` = `com.francescoprocaccidev.ticboom` (`android/app/build.gradle.kts`) |
| iOS | Xcode, `CFBundleDisplayName` = `Ticboom`, bundle id `io.flutter.flutter.app` (`ios/Runner/Info.plist`) |
| Editor | VS Code con `.vscode/launch.json` (3 configurazioni: dev / test / prod) e `dart.flutterSdkPath` = `.fvm/versions/3.50.0` |

---

## 3. Prerequisiti e setup

**Requisiti**: Flutter 3.50.0 via [FVM](https://fvm.app) (oppure Flutter 3.50.0 installato globalmente), Android Studio con SDK, Xcode con CocoaPods per iOS.

```bash
# 1. Installare le versioni richieste dal .fvmrc
fvm install

# 2. Installare le dipendenze
fvm flutter pub get

# 3. Avviare
fvm flutter run --target lib/entrypoints/dev/main.dart
```

> **Nota**: il comando `fvm` può stampare su stderr `Can't load Kernel binary: Invalid kernel binary format version (expected 127, found 141)`. È un rumore noto del binario FVM 4.0.5 e **non** indica un problema del progetto: i comandi Flutter/Dart funzionano e restituiscono exit code 0.

### Comandi utili

```bash
fvm flutter analyze                                    # analisi statica
fvm flutter gen-l10n                                   # rigenera lib/l10n/app_localizations*.dart dagli .arb (eseguito anche dalle build)
fvm flutter test                                       # (non esistono test: "Test directory \"test\" not found.")
fvm flutter run -t lib/entrypoints/dev/main.dart        # entrypoint di sviluppo
fvm flutter run -t lib/entrypoints/test/main.dart       # entrypoint di test
fvm flutter run -t lib/entrypoints/prod/main.dart       # entrypoint di produzione
fvm flutter build appbundle --release --target lib/entrypoints/prod/main.dart   # AAB firmato per Play Store
fvm flutter build ios --release                        # build iOS release
fvm flutter pub outdated                               # dipendenze obsolete
```

> **Nota — firma release Android**: la build release è firmata con il keystore `android/app/ticboom-release-key.jks`, configurato via `android/key.properties` (fuori dal versionamento). **Non perdere né il keystore né la password**: senza di essi non è più possibile pubblicare aggiornamenti dell'app.

### Build per Play Store

```bash
fvm flutter build appbundle --release --target lib/entrypoints/prod/main.dart
```

Il bundle firmato viene generato in `build/app/outputs/bundle/release/app-release.aab`. È il file da caricare su Google Play Console (testing interno o produzione). Per una nuova release, incrementare prima la versione in `pubspec.yaml` (es. `1.0.0+2`).

---

## 4. Architettura

Architettura **feature-first** con una **Clean Architecture leggera**. Ogni feature è isolata in `lib/features/<feature>/` e, quando ha logica, è suddivisa in `view/` (pagine, controller, widget, binding), `domain/` (use case, repository astratti) e `data/` (implementazioni concrete). Il codice trasversale e riutilizzabile vive in `lib/core/`.

```
lib/
├── app.dart                     # bootstrapApp + MaterialApp.router
├── entrypoints/
│   ├── dev/main.dart            # environment: dev
│   ├── test/main.dart           # environment: test
│   └── prod/main.dart           # environment: prod
├── core/
│   ├── bindings/core_bindings.dart      # registrazione DI GetX (tutte le dipendenze)
│   ├── config/app_config.dart           # AppConfig immutabile
│   ├── network/dio.dart                 # client HTTP (registrato, non usato)
│   ├── game/                            # game_service, game_session, timer_range,
│   │                                    # sound_fx_service, bgm_service, category_style
│   ├── questions/                       # domain/ + data/ : caricamento asset e custom
│   ├── routing/                         # app_route, routes, shell_routes, guards/
│   ├── shared_preferences/              # domain/ + data/ : wrapper su SharedPreferences
│   ├── styles/                          # app_colors, app_base_theme, app_text_styles,
│   │                                    # app_paddings, app_breakpoints
│   ├── utils/                           # app_key_store, app_haptics, extensions
│   └── view/                            # theme controller/repository/use case + widget comuni
├── features/
│   ├── onboarding/      # vista + controller + binding + use case + repository
│   ├── splash/          # schermata di avvio (logo, caricamento)
│   ├── home/            # CTA "GIOCA SUBITO", card regole, navigazione
│   ├── setup/           # configurazione partita + categorie custom (16 file)
│   ├── game/            # game_play + game_over (pagine e controller)
│   ├── rules/           # "Come si gioca"
│   ├── settings/        # effetti sonori, volume musica, haptics, versione
│   ├── profile/         # STUB
│   ├── party_rooms/     # PLACEHOLDER
│   └── vault_records/   # PLACEHOLDER
└── l10n/                # app_it.arb (template), app_en.arb, app_localizations*.dart
```

### Regole di dipendenza

- `core/` **non** dipende da `features/`.
- `features/` **non** si importano tra loro: la collaborazione avviene tramite il router (go_router) e i binding GetX.
- I controller GetX sono creati quasi sempre dai **binding** dichiarati per rotta (`lib/core/routing/routes.dart:67-87`). Tre eccezioni: `customCategory`, `gamePlay` e `gameOver` non hanno binding e registrano il controller direttamente nel ciclo di vita della pagina (`custom_category_page.dart:38`, `game_play_page.dart:39`, `game_over_page.dart:35`).
- Il **router è l'unico punto di contatto** tra schermate: si usa `context.go(...)` per sostituire la location e `context.push(...)` per lo stack.

### Bootstrapping (`lib/app.dart:16-48`)

1. `WidgetsFlutterBinding.ensureInitialized()` (negli entrypoint, `lib/entrypoints/*/main.dart:6`)
2. apertura di `SharedPreferences`
3. caricamento delle domande built-in dagli asset, **per una sola lingua** (quella del dispositivo, con fallback a `en`)
4. **scrittura forzata di `onboardingAccepted = true`** (bypass temporaneo, vedi §13.1)
5. registrazione delle dipendenze in `CoreBindings.dependencies()`
6. `runApp(TicboomApp)` con `MaterialApp.router`, tema reattivo e localizzazioni

### Configurazione e DI

`AppConfig` (`lib/core/config/app_config.dart`) è una classe immutabile con `environment`, `displayName`, `baseUrl`, `routerShape`. **Non esistono file `.env` né variabili d'ambiente**: la configurazione è **compile-time**, definita nei tre `main.dart`.

```dart
// lib/entrypoints/dev/main.dart:7-12 (identico in prod/ e test/)
const config = AppConfig(
  environment: 'dev',            // 'dev' | 'test' | 'prod'
  displayName: 'TicBoom',
  baseUrl: 'http://localhost:8080',
  routerShape: 'root',           // 'root' | 'shell'
);
```

`CoreBindings.dependencies()` registra, in quest'ordine: `AppConfig`, `SharedPreferences`, `Dio`, `QuestionsRepositoryImpl`, `GameService`, `SoundFxService`, `BgmService`, repository e use case del tema, repository e use case dell'onboarding, `ThemeController`, e infine il `GoRouter` (root o shell in base a `routerShape`).

---

## 5. Navigazione

12 rotte definite in `lib/core/routing/app_route.dart:2-13`:

| Rotta | Path | Schermata |
| --- | --- | --- |
| `splash` | `/splash` | Avvio con logo |
| `onboarding` | `/onboarding` | Accettazione (bypassata, vedi §13.1) |
| `home` | `/home` | Home con CTA "GIOCA SUBITO" |
| `profile` | `/profile` | Stub non raggiungibile |
| `gameConfig` | `/game-config` | Configurazione partita (setup) |
| `customCategory` | `/custom-category` | Creazione/modifica categoria custom |
| `gamePlay` | `/game-play` | Schermata di gioco con la bomba |
| `gameOver` | `/game-over` | Esito della manche |
| `howToPlayRules` | `/how-to-play-rules` | Regole |
| `gameSettings` | `/app-settings` | Impostazioni |
| `partyRooms` | `/party-rooms` | Placeholder |
| `vaultRecords` | `/vault-records` | Placeholder |

**Router root vs router shell.** `buildRootRouter` (`routes.dart:28`) costruisce le 12 rotte in modo piatto, senza tab bar globale. `buildShellRouter` (`shell_routes.dart:18`) usa invece uno `StatefulShellRoute.indexedStack` con 2 branch (home, profile) e una `NavigationBar`. La scelta dipende da `AppConfig.routerShape`, ma **tutti e tre gli entrypoint impostano `'root'`**: lo shell router è quindi codice attualmente irraggiungibile.

Nel router root la navigazione in basso è un widget locale (`AppBottomNav`) inserito manualmente in home, setup, settings, rules, party e vault. Le sue due voci sono **"Lobby" → `/home`** e **"Config" → `/app-settings`** (nota: "Config" porta alle impostazioni, non al setup della partita — `/game-config` è il setup).

**Guard onboarding** (`lib/core/routing/guards/onboarding_redirect.dart:8-22`): redirect globale applicato a tutte le rotte. Se `onboarding_accepted != true` e la rotta non è `/onboarding` → va a `/onboarding`; se è `true` e si è su `/onboarding` → va a `/home`.

---

## 6. Flusso di gioco

### Avvio di una manche

1. **Home** → CTA "GIOCA SUBITO" (haptic + 120 ms di delay) → `goPlay()` → `/game-config`
2. **Setup** (`SetupController`): default 4 giocatori, **nessuna categoria selezionata**, range timer "classico" 45–120 s. La CTA di avvio è abilitata solo con **almeno una categoria selezionata**
3. **Selezione categorie**: multi-select. "Categoria casuale" sostituisce la selezione con una singola categoria built-in; "seleziona/deseleziona tutte" agisce solo sulle built-in
4. `GameService.startGame()`:
   - estrae la categoria **uniformemente** fra quelle selezionate che hanno almeno una domanda;
   - pesca da un **mazzo mescolato per categoria**, consumato con `removeLast` e ricreato quando esaurito → nessuna ripetizione finché il mazzo non finisce;
   - estrae la **durata segreta** in modo uniforme nell'intervallo `[min, max]` inclusi;
   - crea un `GameSession` con `scadenza = inizio + durata`
5. Navigazione a `/game-play`

### La schermata di gioco

- Un **unico** `Timer.periodic(250 ms)` confronta `DateTime.now()` con `scadenza`.
- La **durata non è mostrata** ("durata segreta"): l'animazione della miccia (4 s) e il suono "TIC!/TAC…" (700 ms) sono **decorativi e slegati dal timer reale**.
- `GameSession` è immutabile con 5 campi: `categoria`, `domanda`, `numeroGiocatori`, `inizio`, `scadenza`; `secondiTrascorsi = now - inizio`.

### Scadenza ed esplosione

`_explode()` è idempotente (`_isExploded`): cancella il timer, suona l'esplosione, e naviga a `/game-over` **dopo 600 ms deliberati**.

**Robustezza in background:** la scadenza è un istante **assoluto**, non un conteggio, quindi sopravvive alla sospensione dei timer. Al `resumed` da background il controller forza un immediato `_checkDeadline()`: se la scadenza è passata in background, l'esplosione avviene **al rientro** (con ritardo percepito pari al tempo trascorso in background).

### Esito e rientro

- **Non esistono punteggi né squadre**: l'unico "risultato" è chi ha il telefono in mano (sconfitta) e i secondi resistiti.
- `GameOverController` legge `session.secondiTrascorsi` e lo mostra come "X s".
- Da game-over: **"Riprova"** → `/game-config` con sessione pulita; **"Home"** → `/home` con sessione pulita e `SetupController` eliminato.
- **Abbandono** durante la partita: dialog di conferma → timer e suoni fermati, sessione pulita, `SetupController` eliminato, ritorno a `/home`. Il back è intercettato con `PopScope(canPop: false)`.

---

## 7. Setup della partita

### Opzioni configurabili

| Opzione | Valori | Note |
| --- | --- | --- |
| Numero giocatori | 2–20, default 4 | **Selettore nascosto in UI** (`setup_page.dart:56-58`, `players_card.dart` interamente commentato): in pratica vale sempre 4. `numeroGiocatori` è memorizzato in `GameSession` ma **mai letto da nessuna UI**. |
| Categorie | multi-select, built-in + custom | Obbligatoria almeno una |
| Range detonatore | "30s – 100s" oppure "45s – 120s", **mutuamente esclusivo** | La durata effettiva è **sempre casuale** dentro il range: non esiste una durata esatta |

### Categorie personalizzate

`/custom-category` serve sia per creare (senza `extra`) sia per modificare (con `extra` = nome corrente).

- **Creazione**: card "+ Categoria Personalizzata" nella sezione custom del setup
- **Modifica**: icona matita sulla riga della categoria
- **Eliminazione**: icona cestino → dialog di conferma → delete + reload
- **Validazione**: nome non vuoto, **≤ 40 caratteri**, non duplicato (neppure in modifica, ignorando spazi), **almeno una domanda non vuota**; le righe domanda sono aggiungibili/rimovibili tranne l'ultima
- **Salvataggio**: crea o aggiorna (anche rinominando) → `reloadCategorie()` sul `SetupController` → `pop()` con snackbar
- **Collisione con le built-in**: vietata in creazione e in modifica

**Persistenza**: chiave SharedPreferences `custom_categories`, valore = **stringa JSON** nel formato `{ "NomeCategoria": ["domanda 1", "domanda 2"] }`. La lettura è tollerante a JSON corrotto; le domande sono trim-ate e quelle vuote scartate.

---

## 8. Dati: domande e categorie

### Formato degli asset

I file in `assets/data/` sono oggetti JSON **categoria → lista di stringhe**, senza altri campi:

```json
{
  "ANIME": ["Personaggi di One Piece", "..."],
  "ANIMALI": ["..."]
}
```

### Contenuto

- **2 lingue**: `questions_it.json` e `questions_en.json`. Le chiavi di primo livello sono **identiche tra le lingue**
- **12 categorie**: ANIME, ANIMALI, CIBO E BEVANDE, CALCIO, GEOGRAFIA, FILM E SERIE TV, MUSICA, VIDEOGIOCHI, VITA QUOTIDIANA, CULTURA GENERALE, SUPEREROI E FUMETTI, PAROLE E LETTERE
- **50 domande per categoria** → **600 domande per lingua**, 1200 totali

### Caricamento

- Le domande built-in vengono caricate **una sola volta all'avvio**, prima di `runApp`, per **una sola lingua**: quella del dispositivo (`en` o `it`), altrimenti fallback a `en`. Cambiare la lingua di sistema cambia le domande **al riavvio successivo**: **non esiste uno switch di lingua in-app**.
- Le domande sono tenute **in memoria**; le custom sono lette da SharedPreferences e unite alle built-in in `categories` (built-in prima, custom dopo).
- `questionsFor` cerca prima nel built-in, poi nel custom.
- Le label delle 12 categorie built-in sono tradotte in partita; le custom mostrano il **nome grezzo** e usano icone/colori di fallback (`category_style.dart`).

---

## 9. Persistenza locale

Tutto lo stato persistente è in **SharedPreferences**. Le chiavi sono centralizzate in `lib/core/utils/app_key_store.dart:1-9`:

| Chiave | Tipo | Contenuto |
| --- | --- | --- |
| `theme_mode` | String | Nome dell'enum `ThemeMode` |
| `onboarding_accepted` | bool | Accettazione onboarding (forzata a `true` all'avvio) |
| `soundFxMuted` | bool | Muto effetti sonori |
| `musicMuted` | bool | Solo per **migrazione legacy** → `musicVolume = 0` |
| `musicVolume` | int | Volume musica 0–100 (default 50), step 5 |
| `explosionVibrationEnabled` | bool | Vibrazione all'esplosione |
| `custom_categories` | String | JSON `{categoria: [domande]}` |

Non esistono chiavi per lingua, punteggi, record o progressi.

---

## 10. Impostazioni

La pagina `/app-settings` ha due sezioni, **"Audio & Feedback"** e **"Info Gioco"**. La persistenza è **immediata**, non esiste una CTA di salvataggio.

| Impostazione | Controllo | Effetto |
| --- | --- | --- |
| Effetti sonori | switch on/off | `SoundFxService.toggleSoundFx` → chiave `soundFxMuted`. Il volume degli SFX **non è regolabile** |
| Volume musica | slider 0–100, step 5 | `musicVolume`; volume 0 = disattivata, altrimenti ripresa dalla posizione di pausa. Applicato live |
| Vibrazione Esplosione | switch on/off | `explosionVibrationEnabled`; la vibrazione è applicata da `AppVibration` (pacchetto `vibration`) all'esplosione |
| Versione Bundle | riga informativa | Valore **statico** `v1.0.0` preso dalle stringhe l10n, **non** da `package_info_plus` |

---

## 11. Audio

### Asset (`assets/sounds/`, 10 file)

| File | Stato |
| --- | --- |
| `tic_tac_4.mp3` | **Usato** — tick della bomba |
| `explosion.mp3` | **Usato** — esplosione |
| `tic_boom_soundtrack_5.mp3` | **Usato** — BGM di sottofondo |
| `tic_tac.mp3`, `tic_tac_2.mp3`, `tic_tac_3.mp3` | Orfani |
| `tic_boom_soundtrack_1..4.mp3` | Orfani |

### Effetti sonori (`SoundFxService`)

Due `AudioPlayer` separati (tick e boom).
- `startTick` è un no-op se muto
- `prepareExplosion` **pre-carica e decodifica** il suono dell'esplosione con `AudioContextConfigFocus.mixWithOthers`, così l'esplosione suona senza latenza
- `playExplosion` fa `resume` del player pre-caricato e ferma il tick dopo 150 ms; fallback "al volo" se il player non è pronto
- Il mute è persistito e letto in `onInit`; il controller di gioco osserva `isMuted` con `ever` e ferma/riavvia il tick di conseguenza

### BGM (`BgmService`)

- Loop continuo su **tutte le schermate tranne partita e game-over**
- Player unico pre-caricato con `ReleaseMode.loop`
- Un **contatore di sospensioni** gestisce la sovrapposizione fra le due schermate che condividono il player
- In `paused` / `detached` la musica si mette in pausa, in `resumed` riprende
- `GamePlayController.onInit` e `GameOverController.onInit` chiamano `suspend()`; i rispettivi `onClose` chiamano `resume()`

### Haptics

`AppHaptics` (`lib/core/utils/app_haptics.dart`) legge `hapticsEnabled` a ogni colpo. Usato sulla CTA della home e sulla CTA delle regole. Attenzione: la chiave `hapticsEnabled` è **ancora letta** da `lib/core/game/app_haptics.dart:32`, ma **nessuna UI la scrive più**: resta quindi ai valori di default o a quelli eventualmente già presenti nello store.

La vibrazione dell'**esplosione** è invece gestita da `AppVibration` (`lib/core/utils/app_vibration.dart`, pacchetto `vibration`) sulla chiave `explosionVibrationEnabled` (vedi §10).

---

## 12. Tema, stile e localizzazione

### Tema

- `MaterialApp.router` con `theme: AppBaseTheme.light`, `darkTheme: AppBaseTheme.dark` e `themeMode: themeController.themeMode`
- `ThemeController` parte da `ThemeMode.system` e carica il valore persistito da `theme_mode`
- **Non esiste una UI per cambiare tema**: `setThemeMode` non è chiamato da nessuna UI né da altro codice (è solo definito in `theme_controller.dart:27-30`), quindi in pratica il tema resta `system`
- **Il light theme è di fatto inerte**: `AppBaseTheme` è costruito con `ColorScheme.fromSeed`, ma **tutte** le schermate usano le costanti scure di `AppColors` per sfondi, testi e superfici. In tema chiaro l'app resta visivamente scura, mentre i componenti Material di default (dialog, snackbar, text field) diventano chiari → **incoerenza visiva latente**
- `Theme.of(context)` è usato solo nell'onboarding

### Stile

- **Colori**: `lib/core/styles/app_colors.dart` (palette scura, con molti alias legacy)
- **Testi**: `lib/core/styles/app_text_styles.dart` — font Google **Space Grotesk** (headline, title, labelAction, labelPill, labelMono, displayHero) e **Geist** (body, caption); gli altri stili sono `TextStyle` puri senza famiglia esplicita
- **Padding**: `lib/core/styles/app_paddings.dart`
- **Breakpoint**: `lib/core/styles/app_breakpoints.dart` (non usato)

### Localizzazione

- `l10n.yaml`: `arb-dir: lib/l10n`, **template = `app_it.arb`** (l'italiano è la lingua di riferimento), `app_en.arb` secondaria, classe generata `AppLocalizations`
- Il locale dell'app è quello **del dispositivo**: non c'è selettore di lingua in-app
- La lingua delle **domande** segue la stessa regola (vedi §8)
- **Nota sui delegate**: `flutter gen-l10n` continua a generare nel file `app_localizations.dart` i delegate *legacy* (deprecati) da `flutter_localizations`, perché il template del toolchain non è ancora allineato. La lista effettivamente usata in produzione è fornita in `lib/app.dart:67-71`: `AppLocalizations.delegate` + `GlobalMaterialLocalizations.delegates` del pacchetto `material_ui`, che supportano nativamente `it` e `en`. Da rivisitare quando il toolchain aggiornerà il template.

---

## 13. Debito tecnico noto e aree incomplete

Elenco puntuale delle aree da conoscere prima di modificare il progetto. **Nessuno di questi è un bug aperto segnalato dall'utente**: sono stato del codice rilevato durante l'analisi.

### 13.1 Onboarding bypassato (codice morto)

`lib/app.dart:22-27` scrive `onboardingAccepted = true` **a ogni avvio**, prima che il router venga costruito. Conseguenze:
- la schermata `/onboarding` **non è mai raggiungibile** e il guard è inerte
- `OnboardingController`, i 2 use case e `OnboardingRepository` non vengono mai eseguiti
- le stringhe della pagina onboarding sono **hardcoded in italiano** e **non localizzate** (nessuna chiave in `app_it.arb`)

Per riattivare la feature: rimuovere la scrittura in `app.dart:22-27` e verificare il guard.

### 13.2 Stub e placeholder

| Feature | Stato |
| --- | --- |
| `profile` | Stub: `ProfileController` espone solo `title = 'Profile'.obs`; la pagina è AppBar + testo. **Non raggiungibile** da nessuna voce di UI |
| `party_rooms` | Placeholder: "Lobby multiplayer" / "Coming soon". Nessun controller, nessuna persistenza. Raggiungibile solo per URL diretto |
| `vault_records` | Placeholder: "Placeholder per la rotta vault-records (archivio record/partite)" / "Coming soon". Nessun controller, nessuna persistenza. Raggiungibile solo per URL diretto |

### 13.3 Dipendenze e codice mai usati

- **`Dio`** è registrato in `CoreBindings` (`core_bindings.dart:40`) e configurato (`lib/core/network/dio.dart`) ma **nessun consumer**: la rete non è usata. `baseUrl` è hardcoded a `http://localhost:8080` in **tutti e tre** gli entrypoint, anche in produzione.
- `flutter_displaymode`, `device_info_plus`, `package_info_plus`, `url_launcher`, `skeletonizer`: **zero import** in `lib/`.
- `PreferencesRepository` + implementazione: definiti ma **mai registrati** nei binding e mai usati (esiste solo `SharedPreferences` diretto).
- `app_breakpoints.dart` e `extensions.dart`: due estensioni `screenSize` concorrenti, **entrambe inutilizzate**.
- `app_paddings.dart`: solo definizioni, nessun uso.
- `GoRouterObserver` (`go_router_observer.dart`): classe vuota.
- `rootNavigatorKey` è **dichiarata due volte**: in `routes.dart:26` e in `shell_routes.dart:16`.
- `GameService` mantiene i mazzi in memoria per nome categoria (`_decks`): rinominare o eliminare una custom lascia il mazzo vecchio → possibile duplicazione di domande se una nuova categoria riusa lo stesso nome nella stessa sessione.

### 13.4 Giochi e regole non completati

- **Selettore giocatori disattivato** (`setup_page.dart:56-58`, TODO) → `numeroGiocatori` sempre 4 e mai visualizzato. Le chiavi l10n `setupSubtitle`, `giocatoriAlTavolo`, `riduciGiocatori`, `aumentaGiocatori` sono **orfane**.
- **Nessun punteggio, nessuna squadra, nessun round**: il modello di gioco è "chi tiene il telefono perde".
- `StateError` non gestita in `GameService.startGame` se nessuna categoria selezionata ha domande (`game_service.dart:65-67`). Oggi non è raggiungibile dalla UI (il repository scarta le liste vuote), ma `SetupController.canStart` non controlla il numero di domande.

### 13.5 Tema e impostazioni mancanti

- Nessuna UI per il cambio tema; light theme inerte per le costanti scure (§12)
- Nessuna UI per lingua, display mode, device info, package info, link esterni
- `ThemeRepositorySharedPrefsImpl.getThemeMode` usa `ThemeMode.values.byName`: un valore corrotto in prefs **solleva un'eccezione** invece di fare fallback a `system`

### 13.6 Commenti interni obsoleti o contraddittori

| File | Commento | Realtà |
| --- | --- | --- |
| `app_header.dart:12-13` | "toggle audio spostato nella futura pagina Settings" | Le impostazioni **esistono già** |
| `game_play_controller.dart:65` | mute "spostato anche nell'header di partita" | L'header di gioco ha **solo** il back |
| `sound_fx_service.dart:12-14` | "interruttore della home" | La home **non ha** un mute |
| `rules_page.dart:12-13` | "3 pill feature" | Le pill sono **2** |
| `splash_controller.dart:133-135` | "il pubspec dichiara solo assets/images/" | Il pubspec dichiara **anche** `assets/data/` e `assets/sounds/` |

### 13.7 Log di diagnostica temporanei ancora attivi

`debugPrint` in `splash_controller.dart` (7 occorrenze), `game_play_controller.dart:108,115`, `sound_fx_service.dart:70,87,97,105`, `bgm_service.dart:136`.

### 13.8 Timer di test

`lib/core/game/timer_range.dart` contiene un timer di test a 3 secondi (`TimerRange(3, 3)`), **commentato** nella versione committata. **Attenzione**: dal 15/12/2026 il working tree è pulito e la riga attiva è il range classico (45–120 s), committato. La riga di test, se riattivata accidentalmente, rende ogni manche durata 3 secondi.

### 13.9 Altro

- Il tempo mostrato a game-over è calcolato **alla costruzione della pagina**, quindi include i 600 ms post-esplosione: può risultare pari o 1 s superiore alla durata reale della bomba
- `package_info_plus` non è usata → la versione mostrata è una stringa statica (`v1.0.0`)
- Nessun `LICENSE`, `CHANGELOG`, `CONTRIBUTING`
- Nessun `.gitignore` per file `.env` (il progetto non usa env, quindi oggi è irrilevante)

---

## 14. Stato della qualità

### Analisi statica

```
fvm flutter analyze   # Flutter 3.50.0
→ 0 error, 0 warning, 5 info
```

| Info | Occorrenze | Causa |
| --- | --- | --- |
| `prefer_initializing_formals` | 3 | `lib/core/view/controllers/theme_controller.dart:10`; `lib/features/onboarding/view/controllers/onboarding_controller.dart:9-10` |
| `deprecated_member_use` | 2 | `GlobalMaterialLocalizations` e `GlobalCupertinoLocalizations` deprecati in `lib/l10n/app_localizations.dart:90-91`, file **generato** da `flutter gen-l10n` |

Il codice è **pulito a livello di errori e warning**. La migrazione da `package:flutter/material.dart` a `package:material_ui/material_ui.dart` è **completata**: 43 file su 43 (unico residuo un import **commentato** in `lib/features/setup/view/widgets/players_card.dart:5`). Le uniche deprecazioni rimaste sono nel file generato `app_localizations.dart:90-91` — delegate legacy di `flutter_localizations` — e **non sono correggibili a mano**: si risolveranno quando il toolchain di gen-l10n aggiornerà il template. Nel frattempo l'app le aggira fornendo i delegate di `material_ui` in `lib/app.dart:67-71` (vedi §12).

### Test

```
fvm flutter test
→ Test directory "test" not found.
```

**Non esiste alcun test**: nessuna directory `test/`, nessuna `integration_test/`, nessun file `*_test.dart`. L'unico file di test del repository è `ios/RunnerTests/RunnerTests.swift`, il template Xcode con `testExample()` **vuoto**.

Dove i test sarebbero più semplici da scrivere:
- `GameService` e `QuestionsRepositoryImpl` non hanno dipendenze da widget → testabili in isolamento
- `SoundFxService` e `BgmService` richiedono mock di `SharedPreferences` e del plugin audio

### Dipendenze

Risoluzione già completata (`.dart_tool/package_config.json` e `pubspec.lock` presenti). `flutter pub outdated` segnala:
- `cupertino_icons` 1.0.9 → 2.0.0 disponibile, ma bloccato a `<2.0.0` dal vincolo in `pubspec.yaml`
- tutte le `dev_dependencies` sono aggiornate
- alcune transitive con patch/minor disponibili (`jni`, `jni_flutter`, `vector_math`, `material_color_utilities`, `test_api`, `cli_util`)

### Nessuna CI/CD

Non esiste alcuna pipeline (`.github/`, `.gitlab-ci.yml`, `bitbucket-pipelines.yml`, `azure-pipelines.yml`, `codemagic.yaml`, `fastlane` assenti). I quality gate sono manuali: `flutter analyze` + build dei tre entrypoint.

---

## 15. Come lavorare in questo progetto

Linee guida per chi (o per un agente AI) modifica il codice.

1. **Prima di modificare**: `lib/core/bindings/core_bindings.dart` è il punto di registrazione di ogni dipendenza. Una nuova dipendenza va aggiunta lì **e** dichiarata in `pubspec.yaml`.
2. **Le dipendenze fra feature passano dal router**, non da import diretti. Nuove schermate: aggiungere la rotta in `app_route.dart`, il binding in `routes.dart`, il controller nella feature.
3. **I controller GetX nascono quasi sempre dai binding di rotta**. Le eccezioni sono `customCategory`, `gamePlay` e `gameOver`, che fanno `Get.put` direttamente nella pagina: quando aggiungi una schermata, preferisci un binding.
4. **La persistenza passa da `AppKeyStore`** (`lib/core/utils/app_key_store.dart`): le chiavi non si scrivono a mano.
5. **Le stringhe utente vanno in `lib/l10n/app_it.arb`** (template) e poi in `app_en.arb`. L'onboarding è l'unica eccezione attuale (stringhe hardcoded, vedi §13.1).
6. **Le domande si aggiungono agli asset JSON**, mantenendo le chiavi di categoria identiche tra `questions_it.json` e `questions_en.json`.
7. **Prima di toccare `timer_range.dart`**, verificare che il range classico sia attivo (§13.8).
8. **Prima di pubblicare**, sostituire la chiave di firma debug nella configurazione release Android (§3).
9. **Lint**: `always_declare_return_types: true` è attivo in `analysis_options.yaml`; `avoid_print` e `prefer_single_quotes` sono **disattivati** (quindi `print` e le stringhe con doppie virgolette sono ammessi).

---

## 16. Glossario

| Termine | Significato |
| --- | --- |
| **Manche** | Una singola partita: dalla selezione delle categorie alla schermata game-over |
| **Bomba** | Il timer segreto della manche; la sua durata è casuale e non mostrata |
| **Scadenza** | L'istante assoluto (`DateTime`) in cui la bomba esplode |
| **Mazzo (deck)** | La lista mescolata delle domande di una categoria, consumata con `removeLast` |
| **Custom category** | Categoria creata dall'utente con le proprie domande, persistita in SharedPreferences |
| **Range detonatore** | L'intervallo entro cui viene estratta casualmente la durata della bomba (30–100 s o 45–120 s) |
| **SFX** | Effetti sonori brevi (tick, esplosione), distinti dal BGM |
| **BGM** | Musica di sottofondo in loop |
| **Binding** | Classe GetX che registra controller e dipendenze per una rotta |
| **Entry point** | Un `main.dart` separato per ambiente (dev / test / prod) che costruisce l'`AppConfig` |
| **Stub** | Schermata con un controller vuoto, senza dati reali |

---

## 17. Mappa dei file chiave

| Percorso | Responsabilità |
| --- | --- |
| `lib/app.dart` | Bootstrap, caricamento domande, bypass onboarding, `MaterialApp.router` |
| `lib/entrypoints/{dev,test,prod}/main.dart` | Configurazione per ambiente e avvio |
| `lib/core/bindings/core_bindings.dart` | Registrazione di tutte le dipendenze GetX |
| `lib/core/config/app_config.dart` | Configurazione immutabile compilata |
| `lib/core/routing/app_route.dart` | Elenco delle 12 rotte |
| `lib/core/routing/routes.dart` | Router root + guard onboarding |
| `lib/core/routing/shell_routes.dart` | Router shell (attualmente irraggiungibile) |
| `lib/core/routing/guards/onboarding_redirect.dart` | Logica del guard onboarding |
| `lib/core/game/game_service.dart` | Selezione categoria, mazzo, durata casuale, creazione sessione |
| `lib/core/game/game_session.dart` | Modello immutabile della manche e semantica della scadenza |
| `lib/core/game/timer_range.dart` | Range del detonatore (attenzione al timer di test) |
| `lib/core/game/sound_fx_service.dart` | Tick ed esplosione |
| `lib/core/game/bgm_service.dart` | Musica di sottofondo in loop |
| `lib/core/game/category_style.dart` | Stile (icona/colore) delle categorie, fallback per le custom |
| `lib/core/questions/data/questions_asset_loader.dart` | Caricamento degli asset JSON per lingua |
| `lib/core/questions/data/repo_impl/questions_repository_impl.dart` | Built-in in memoria + custom persistite, CRUD |
| `lib/core/utils/app_key_store.dart` | Chiavi di persistenza centralizzate |
| `lib/core/utils/app_haptics.dart` | Vibrazione aptica di gioco: legge `hapticsEnabled`, ma nessuna UI governa più la chiave (valori di default/store preesistenti) |
| `lib/core/utils/app_vibration.dart` | Vibrazione dell'esplosione, governata da `explosionVibrationEnabled` (pacchetto `vibration`) |
| `lib/core/styles/app_colors.dart` | Palette |
| `lib/core/styles/app_base_theme.dart` | ThemeData light/dark |
| `lib/core/styles/app_text_styles.dart` | Stili di testo e font Google |
| `lib/core/view/controllers/theme_controller.dart` | Modalità tema reattiva |
| `lib/features/setup/view/controllers/setup_controller.dart` | Stato del setup: categorie, giocatori, range |
| `lib/features/setup/view/controllers/custom_category_controller.dart` | Validazione e CRUD categorie custom |
| `lib/features/game/view/controllers/game_play_controller.dart` | Timer, scadenza, esplosione, suoni, lifecycle |
| `lib/features/game/view/controllers/game_over_controller.dart` | Esito e rientro |
| `lib/features/settings/view/pages/settings_page.dart` | Schermata impostazioni |
| `lib/l10n/app_it.arb` | Template delle stringhe localizzate |
| `assets/data/questions_{it,en}.json` | 12 categorie × 50 domande per lingua |

---

*Documento generato dall'analisi del codice sorgente del repository (branch `dev`, working tree al 15/12/2026). Se il codice cambia in modo sostanziale, il README va aggiornato di conseguenza.*
