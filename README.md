# Glowing Apple

Eine kleine Menüleisten-App, die das leuchtende Apple-Logo auf dem MacBook Pro mit PROLED-XDR-Display ein- und ausschaltet, manuell oder nach Zeitplan.

Sie verwendet die Befehle aus Apples Support-Artikel <https://support.apple.com/en-us/149248>:

| Aktion | Befehl |
|---|---|
| Aus | `sudo defaults write com.apple.CoreBrightness LEBacklightMode -int 0` |
| Ein | `sudo defaults delete com.apple.CoreBrightness LEBacklightMode` |
| Status | `sudo defaults read com.apple.CoreBrightness LEBacklightMode` (`0` = aus, Schlüssel fehlt = an) |

## Einrichtung

1. **Einmalig die Berechtigung einrichten.** Dein Passwort wird nur hier einmal abgefragt:
   ```bash
   ./install-helper.sh
   ```
   Das legt `/etc/sudoers.d/glowing-apple` an. Dein Benutzer darf damit **genau diese drei Befehle** ohne Passwort ausführen, sonst nichts. Wieder entfernen: `./install-helper.sh uninstall`.

2. **App bauen und installieren:**
   ```bash
   ./build.sh install
   ```
   (`./build.sh` allein baut nur nach `build/Glowing Apple.app`.)

## Bedienung

- **Klick** auf das Laptop-Symbol in der Menüleiste: Logo umschalten.
- **Rechtsklick** (oder ⌃/⌥-Klick): Menü mit Status, Zeitplan an/aus, „Zeitplan bearbeiten…“ und Beenden.
- Symbol: Laptop mit gefülltem Punkt = leuchtet · blasser Laptop mit leerem Kreis = aus · „?“ = Status unbekannt / Einrichtung fehlt.

## Zeitplan

Unter „Zeitplan bearbeiten…“ legst du Zeitfenster fest (Wochentage, von–bis, „Apfel leuchtet“ oder „Apfel aus“), z. B. *Arbeit, Mo–Fr 08:00–17:30, aus*. Ausserhalb aller Fenster gilt der Standard (einstellbar, voreingestellt „leuchtet“).

- Überschneiden sich Fenster, gilt das weiter unten stehende.
- Liegt „Bis“ vor „Von“, läuft das Fenster über Mitternacht.
- Ein manueller Klick übersteuert den Zeitplan bis zum nächsten Wechsel des Zeitplans. Danach übernimmt der Zeitplan wieder. „Zurück zum Zeitplan“ im Menü hebt die Übersteuerung sofort auf.
- Der Zeitplan wird alle 30 s, nach dem Aufwachen und bei Zeit- oder Zeitzonenwechsel geprüft. Er wirkt nur, solange die App läuft. Darum gibt es in den Einstellungen „Beim Anmelden starten“.

## Lizenz und Haftung

Frei verfügbar unter der [MIT-Lizenz](LICENSE): Du darfst den Code kostenlos verwenden, ändern und weitergeben.

**Benutzung auf eigenes Risiko.** Das ist ein privates Hobbyprojekt. Es gibt keine Garantie, keinen Support und keine Wartung oder Updates. Das Skript `install-helper.sh` ändert die sudo-Konfiguration deines Macs. Lies es, bevor du es ausführst.

*Apple, Mac und MacBook Pro sind Marken von Apple Inc. Dieses Projekt ist nicht mit Apple verbunden und wird nicht von Apple unterstützt.*
