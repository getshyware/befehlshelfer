#!/usr/bin/env bash
# Installiert den Befehlshelfer für den aktuellen Benutzer (ohne Admin-Rechte).
set -e
ZIEL="${XDG_DATA_HOME:-$HOME/.local/share}/befehlshelfer"
QUELLE="$(cd "$(dirname "$0")" && pwd)"
RC="$HOME/.bashrc"
MARKE="# >>> befehlshelfer >>>"

echo "Befehlshelfer wird installiert nach: $ZIEL"
mkdir -p "$ZIEL"
cp "$QUELLE/befehlshelfer.sh" "$QUELLE/befehle.txt" "$ZIEL/"
[ -f "$QUELLE/deinstallieren.sh" ] && cp "$QUELLE/deinstallieren.sh" "$ZIEL/" && chmod +x "$ZIEL/deinstallieren.sh"

if ! grep -qF "$MARKE" "$RC" 2>/dev/null; then
    cat >> "$RC" <<RCEOF

$MARKE
[ -f "$ZIEL/befehlshelfer.sh" ] && . "$ZIEL/befehlshelfer.sh"
# <<< befehlshelfer <<<
RCEOF
    echo "Eintrag in $RC hinzugefügt."
else
    echo "Eintrag in $RC ist schon vorhanden (nur Programmdateien aktualisiert)."
fi

echo
echo "Fertig! Öffne ein NEUES Terminal-Fenster."
echo "Dann:  Zahl + Enter = Befehl ausführen · F2 = an/aus · F3 = Suche · F1 = Hilfe"
