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
| **F3** · `suche` | Befehle nach Stichwort suchen, z. B. „wlan“, „speicher“, „löschen“ |
| **F4** · `neu` | Eigenen Befehl hinzufügen |
| **F5** · `liste` | Eigene Befehle im Editor bearbeiten |

- Die Top-Liste lernt mit: Befehle, die du mindestens zweimal benutzt, kommen hinein, die häufigsten stehen oben.
- Platzhalter wie `<Ordner>` oder `<Ziel:google.de>` werden vor dem Ausführen abgefragt.
- Gefährliche Befehle (`rm`, `dd`, `mkfs`, `chmod -R`, `apt remove` …) werden erst nach Rückfrage ausgeführt.
- Befehle mit `sudo` bekommen einen Hinweis zur Passworteingabe.
- Alles landet ganz normal im Bash-Verlauf (Pfeil nach oben funktioniert).

Reagiert eine F-Taste nicht, benutzt sie das Terminal-Programm selbst (z. B. F1 = Terminal-Hilfe).
Dann das Wort eintippen (`hilfe`, `suche`, …) oder das Tastenkürzel in den Terminal-Einstellungen abschalten.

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
