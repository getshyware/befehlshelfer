# Befehlshelfer

![Befehlshelfer im Terminal](docs/screenshot.png)

Schnellwahl für Terminal-Befehle – gemacht für Linux-Einsteiger.
Im Stil des alten Norton Commander: unten eine feste F-Tasten-Leiste, darüber deine 10 häufigsten Befehle.

## Installation

Downloads mit SHA-256-Prüfsummen: **https://getshyware.com/befehlshelfer/**

**.deb (Linux Mint, Ubuntu, Debian):** Doppelklick oder `sudo apt install ./befehlshelfer_*_all.deb`

**tar.gz (alle Distributionen):**

```bash
tar -xzf befehlshelfer-0.1.0.tar.gz
cd befehlshelfer
./install.sh
```

Danach ein **neues** Terminal-Fenster öffnen. Admin-Rechte sind nicht nötig.

## Bedienung

| Taste / Eingabe | Funktion |
|---|---|
| **Zahl + Enter** | Befehl aus der Top-Liste ausführen (z. B. `3` und Enter) |
| **F1** · `hilfe` | Hilfe anzeigen |
| **F2** | Befehlshelfer ein- und ausschalten |
| **F3** · `suche` | Befehle suchen, z. B. „wlan“, „festplatte voll“, „ordner löschen“ oder „ls“ |
| **F4** · `neu` | Eigenen Befehl hinzufügen |
| **F5** · `liste` | Eigene Befehle als Liste: Zahl = sofort ausführen, `b2` = Nr. 2 bearbeiten, `l2` = Nr. 2 löschen, `n` = neu |
| **F6** · `aktualisieren` | Update-Menü: nur nachsehen, mit oder ohne Nachfrage (`-y`), inkl. Flatpak/Snap, Aufräumen, Reparieren |
| **F7** · `schnelltest` | Kurzer Check: Festplatte, Arbeitsspeicher, Prozessor, Temperatur, Akku, Internet, Updates, Dienste |
| **F8** · `themen` | Über 200 Befehle nach 14 Bereichen durchblättern |
| **F10** · `beenden` | Terminal schließen (mit Rückfrage) |

- Die Suche versteht Umlaute auch ohne Umlaut-Taste („loeschen“ = „löschen“), findet Wortformen („netzwerke“ → „Netzwerk“) und zeigt Teiltreffer, wenn nicht alle Wörter passen. Wer einen Befehlsnamen eingibt (z. B. `ls`), bekommt alle Varianten mit Optionen.
- Die Top-Liste lernt mit: Befehle, die du mindestens zweimal benutzt, kommen hinein, die häufigsten stehen oben.
- Platzhalter wie `<Ordner>` oder `<Ziel:google.de>` werden vor dem Ausführen abgefragt.
- Gefährliche Befehle (`rm`, `dd`, `mkfs`, `chmod -R`, `apt remove`, `rsync --delete` …) werden erst nach Rückfrage ausgeführt.
- Befehle mit `sudo` bekommen einen Hinweis zur Passworteingabe.
- Alles landet ganz normal im Bash-Verlauf (Pfeil nach oben funktioniert).

Reagiert eine F-Taste nicht, benutzt sie das Terminal-Programm selbst (F1 = Terminal-Hilfe, F10 = Terminal-Menü).
Dann das Wort eintippen (`hilfe`, `beenden`, …) oder das Tastenkürzel in den Einstellungen des Terminals abschalten.

**Internet:** Der Befehlshelfer baut von sich aus keine Verbindung auf und sammelt keine Daten. Nur der Schnelltest (F7) prüft – wenn du ihn startest – die Verbindung mit einem Ping an 9.9.9.9 und einer Namensabfrage für debian.org. Abschalten: `BH_TEST_INTERNET=0` in den Einstellungen.

## Dateien

| Datei | Inhalt |
|---|---|
| `~/.local/share/befehlshelfer/befehlshelfer.sh` | Das Programm |
| `~/.local/share/befehlshelfer/befehle.txt` | Mitgelieferte Befehlssammlung (wird bei Updates ersetzt) |
| `~/.config/befehlshelfer/eigene-befehle.txt` | **Deine** Befehle (bleiben bei Updates erhalten) |
| `~/.config/befehlshelfer/einstellungen.conf` | Einstellungen (Ansicht, Anzahl, Sicherheitsabfrage …) |
| `~/.local/share/befehlshelfer/statistik.txt` | Wie oft welcher Befehl benutzt wurde |

Format einer Befehlszeile:

```
Befehl ## Was er macht ## Suchwörter
ping -c 4 <Ziel:google.de> ## Prüfen, ob ein Rechner erreichbar ist ## netz, test
```

## Einstellungen

In `~/.config/befehlshelfer/einstellungen.conf`:

- `BH_START_AN=1` – beim Öffnen des Terminals automatisch einschalten
- `BH_TOP=10` – Anzahl der angezeigten Lieblingsbefehle (1–10)
- `BH_ANSICHT=voll` – `voll` = Liste + Leiste, `leiste` = nur die Tastenleiste
- `BH_SICHERHEIT=1` – Rückfrage bei gefährlichen Befehlen
- `BH_TEST_INTERNET=1` – Schnelltest prüft auch die Internetverbindung

## Deinstallation

```bash
sudo apt remove befehlshelfer                     # .deb
~/.local/share/befehlshelfer/deinstallieren.sh    # tar.gz
```

## Selbst bauen

```bash
packaging/build.sh    # erzeugt dist/befehlshelfer_<version>_all.deb und .tar.gz
```

## Voraussetzungen

Bash 4.3 oder neuer (Linux Mint, Ubuntu, Debian, Fedora, Arch …). Getestet mit Bash 5.2 und mawk.
Die Befehlssammlung ist auf Mint/Ubuntu/Debian (apt) ausgerichtet.

## Lizenz

GPL-3.0 – siehe [LICENSE](LICENSE). Ein Projekt von [Shyware](https://getshyware.com/) – freie Software, die Sie nicht beobachtet.

## Änderungen

**0.2.3** – F5: Eine Zahl führt den Befehl sofort aus. Bearbeiten und Löschen direkt in der Liste mit b oder l vor der Zahl (z. B. `b2`, `l2`).

**0.2.2** – Passt sich der Fenstergröße an: Listen brechen die Erklärung in ihrer eigenen Spalte um, lange Befehle bekommen eine eigene Zeile, die Leiste verteilt den Platz nach Wortlänge. Beim Ziehen am Fenster wird sofort neu gezeichnet. Genauere Passwort-Hinweise: sudo (inkl. „Passwort noch gemerkt“), passwd, neuer Benutzer, ssh, SSH-Schlüssel, WLAN, Passwort-Fenster, GitHub-Token.

**0.2.1** – F5 zeigt die eigenen Befehle als nummerierte Liste: auswählen, dann ausführen, bearbeiten oder löschen – ganz ohne Texteditor. Der Editor (nano) ist nur noch eine Option mit Tastenhinweis.

**0.2.0** – F6 Update-Menü (mit/ohne Nachfrage, Flatpak/Snap, Aufräumen, Reparieren; apt, dnf, pacman, zypper) · F7 Schnelltest · F8 Befehle nach Themen · F10 Terminal beenden · bessere Suche (Umlaute, Wortformen, Teiltreffer, Befehlsvarianten) · Befehlssammlung von 111 auf über 200 Befehle erweitert, neuer Bereich „Laufwerke & Festplatten“

**0.1.0** – Erste Version
