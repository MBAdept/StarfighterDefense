# Starfighter Defense für macOS

Portierung von Version 0.14.6, Ausgangsstand `db025754cc3331b8b1eef14c9c6b201bbc7d14be`
aus [MBAdept/StarfighterDefense](https://github.com/MBAdept/StarfighterDefense).

## Starten

`StarfighterDefense-macOS-universal.dmg` öffnen und **Starfighter Defense.app**
auf **Applications** ziehen. Alternativ die ZIP-Datei entpacken und die App öffnen.
Godot muss zum Spielen nicht installiert sein.

Die Universal-App enthält **arm64** für Apple Silicon und **x86_64** für Intel.
Die Exportvorlage setzt macOS 13 für Apple Silicon bzw. macOS 11 für Intel voraus.
Die Grafik verwendet Forward+ mit Metal auf Apple Silicon; auf Intel greift Godots
Vulkan-Fallback über MoltenVK. Für ältere Grafikgeräte ist auch der OpenGL-Fallback aktiviert.
Retina-Auflösung ist aktiviert. Bei geringer Bildrate unter Optionen die Grafikqualität senken.

Die lokale Version ist **ad-hoc signiert**, ohne Apple-Notarisierung. Beim Weitergeben
kann macOS deshalb den Start blockieren. Nach einem Startversuch lässt sich die konkrete
App unter **Systemeinstellungen → Datenschutz & Sicherheit → Dennoch öffnen** freigeben,
wenn du ihrer Herkunft vertraust. Für einen öffentlich vertriebenen, notarisierten Build
werden eine Apple-Developer-ID und deren Signierzugang benötigt.

## Bedienung

- Steuern: Pfeiltasten oder WASD.
- Feuern: F, J, Enter oder linke Maustaste. Auf dem Mac sind diese Alternativen zu Ctrl
  sinnvoll, da Ctrl zusammen mit Pfeiltasten macOS-Tastenkürzel auslösen kann.
- Karte: Leertaste oder M. Waffenwechsel: Q oder Tab. Pause: Esc oder P.
- Vollbild: **Ctrl+Cmd+F** (⌃⌘F) oder F11; je nach Tastatureinstellung Fn+F11.
- Beenden: Cmd+Q oder „Beenden“ im Hauptmenü.
- Gamepad-Belegung und vollständige Spielregeln stehen in [LIESMICH.md](LIESMICH.md).

Einstellungen, Highscores und Auswertungen liegen unter:

```text
~/Library/Application Support/StarfighterDefense/
```

Eine eigene `balance.cfg` gehört in diesen Benutzerordner oder **neben** die `.app`.
Dateien innerhalb des App-Pakets sollten nicht geändert werden, da sie signiert sind.

## Selbst bauen

1. Godot **4.7.2 stable** installieren (getestete Version).
2. Die Exportvorlagen derselben Godot-Version unter **Editor → Exportvorlagen verwalten** installieren.
3. Im Projektordner ausführen:

```bash
./tools/build_macos.sh
```

Bei abweichendem Installationspfad:

```bash
GODOT_BIN="/Pfad/Godot.app/Contents/MacOS/Godot" ./tools/build_macos.sh
```

Ausgabe unter `builds/macos/`: App, ZIP, DMG, SHA-256-Prüfsummen sowie Import-/Exportprotokolle.
Das Skript prüft Exportfehler, beide CPU-Architekturen, `Info.plist` und App-Signatur.
Der Import läuft mit `--single-threaded-scene`, um einen beim ersten macOS-Import
beobachteten Absturz bei Thread-Benachrichtigungen zu umgehen.

Das Exportprofil **macOS** ist auch direkt im Godot-Editor verfügbar.

## Grafiktest

Die vorhandenen Testszenarien funktionieren auch im exportierten App-Paket, beispielsweise:

```bash
"builds/macos/Starfighter Defense.app/Contents/MacOS/Starfighter Defense" \
  -- --test=orbit --shot=/tmp/starfighter-orbit.png --wait=4
```

Weitere Szenarien: `title`, `map`, `space`, `planet`, `station`, `enemy_planet`, `options`.
Ein Szenario mit `--shot` beendet sich nach dem Screenshot automatisch.

Mit Python 3 testet `python3 tools/test_macos.py` acht Szenarien der exportierten App.
Screenshots, Protokolle und `results.json` stehen danach unter `builds/macos/qa/`.
Der Eingabetest prüft zusätzlich die echte Fensterumschaltung, Tastenwiederholung
und Vollbild aus einem pausierten Optionsmenü; gespeicherte Einstellungen werden wiederhergestellt:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . --script tools/test_macos_input.gd
```

## Validierung dieser Portierung

Am 30. November 2026 mit Godot 4.7.2 auf einem Apple M4 Max unter macOS 27.2.1 geprüft:

- Acht Szenarien der exportierten Release-App gerendert, ohne Skript- oder Laufzeitfehler.
- Menü, Cockpit, Systemkarte und Planetenoberfläche anhand der Screenshots kontrolliert.
- Ctrl+Cmd+F, F11, Tastenwiederholung und Vollbild im pausierten Optionsmenü geprüft.
- 9.000 Frames automatisierter Spielablauf mit Kämpfen und Sprüngen abgeschlossen.
- Beide CPU-Architekturen, App-Signatur und Archivintegrität geprüft.
- ZIP entpackt und die enthaltene App über macOS LaunchServices gestartet;
  `balance.cfg` neben dem App-Paket erfolgreich geladen.

Ein Intel-Mac und ältere macOS-Versionen standen für Laufzeittests nicht zur Verfügung.
Die Intel-Architektur ist im Paket enthalten; die Laufzeitvalidierung erfolgte auf Apple Silicon.
