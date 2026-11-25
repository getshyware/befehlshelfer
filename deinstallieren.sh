#!/usr/bin/env bash
# Entfernt den Befehlshelfer wieder.
ZIEL="${XDG_DATA_HOME:-$HOME/.local/share}/befehlshelfer"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/befehlshelfer"
RC="$HOME/.bashrc"

if grep -q '# >>> befehlshelfer >>>' "$RC" 2>/dev/null; then
    cp "$RC" "$RC.vor-befehlshelfer-entfernen"
    sed -i '/# >>> befehlshelfer >>>/,/# <<< befehlshelfer <<</d' "$RC"
    echo "Eintrag aus $RC entfernt (Sicherung: $RC.vor-befehlshelfer-entfernen)."
fi
rm -f "$ZIEL/befehlshelfer.sh" "$ZIEL/befehle.txt" "$ZIEL/deinstallieren.sh"

read -r -n 1 -p "Auch deine eigenen Befehle, Einstellungen und Statistik löschen? [j/N] " a; echo
if [[ $a == [jJ] ]]; then
    rm -rf "$ZIEL" "$CONF"
    echo "Alles gelöscht."
else
    echo "Eigene Befehle und Einstellungen bleiben erhalten in: $CONF"
fi
echo "Befehlshelfer entfernt. Bitte ein neues Terminal öffnen."
