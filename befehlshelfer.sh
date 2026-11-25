# ---------------------------------------------------------------------------
#  BEFEHLSHELFER – Schnellwahl für Terminal-Befehle (für Linux-Einsteiger)
#  Version 0.1.0  ·  Lizenz: GPL-3.0
#
#  Wird automatisch aus ~/.bashrc geladen (siehe install.sh).
#
#  Tasten:  F1 Hilfe · F2 An/Aus · F3 Suche · F4 Neuer Befehl · F5 Liste bearbeiten
#  Befehle: hilfe · suche [wort] · neu · liste · befehlshelfer an|aus|info
#  Schnellwahl: Zahl 1–10 eintippen und Enter drücken
# ---------------------------------------------------------------------------

# Nur in interaktiver Bash laden – und nur einmal
[[ $- == *i* ]] || return 0
[ -n "$BASH_VERSION" ] || return 0
[[ -n $BH_GELADEN ]] && return 0
BH_GELADEN=1

BH_VERSION="0.1.0"
BH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BH_CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/befehlshelfer"
BH_DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/befehlshelfer"
BH_BEFEHLE="$BH_DIR/befehle.txt"
BH_EIGENE="$BH_CONF_DIR/eigene-befehle.txt"
BH_STATS="$BH_DATA_DIR/statistik.txt"
BH_CONF="$BH_CONF_DIR/einstellungen.conf"

# ---- Standard-Einstellungen (werden von einstellungen.conf überschrieben) --
BH_START_AN=1          # 1 = beim Öffnen des Terminals einschalten
BH_TOP=10              # wie viele Lieblingsbefehle angezeigt werden (1–10)
BH_ANSICHT=voll        # voll = Top-Liste + Tastenleiste · leiste = nur Tastenleiste
BH_SICHERHEIT=1        # 1 = bei gefährlichen Befehlen nachfragen
BH_STARTER="ls -la|cd ~|pwd|sudo apt update|sudo apt upgrade|ip a|df -h|free -h|ping -c 4 google.de|clear"

# ---- Ersteinrichtung --------------------------------------------------------
__bh_einrichten() {
    mkdir -p "$BH_CONF_DIR" "$BH_DATA_DIR" 2>/dev/null
    if [[ ! -f $BH_CONF ]]; then
        cat > "$BH_CONF" <<'EOF'
# Einstellungen für den Befehlshelfer
# Nach einer Änderung ein neues Terminal öffnen.

# Beim Öffnen des Terminals automatisch einschalten? (1 = ja, 0 = nein)
BH_START_AN=1

# Wie viele Lieblingsbefehle sollen angezeigt werden? (1 bis 10)
BH_TOP=10

# Ansicht: voll = Top-Liste + Tastenleiste, leiste = nur Tastenleiste unten
BH_ANSICHT=voll

# Bei gefährlichen Befehlen (z. B. rm, dd) vorher nachfragen? (1 = ja, 0 = nein)
BH_SICHERHEIT=1
EOF
    fi
    if [[ ! -f $BH_EIGENE ]]; then
        cat > "$BH_EIGENE" <<'EOF'
# Deine eigenen Befehle – eine Zeile pro Befehl:
#
#   Befehl ## Was er macht ## Suchwörter (optional)
#
# Platzhalter in spitzen Klammern werden beim Ausführen abgefragt:
#   <Ordner>            -> fragt nach einem Ordner
#   <Ziel:google.de>    -> fragt nach einem Ziel, Vorschlag ist google.de
#
# Beispiel:
#   cd ~/Schreibtisch/Projekte ## Zu meinen Projekten wechseln ## projekte, arbeit
EOF
    fi
    # Statistik beim ersten Start aus dem bisherigen Bash-Verlauf füllen
    if [[ ! -f $BH_STATS ]]; then
        local hf=${HISTFILE:-$HOME/.bash_history}
        if [[ -r $hf ]]; then
            grep -v -E '^#[0-9]+$|^[[:space:]]*$|	' "$hf" 2>/dev/null \
              | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' \
              | grep -v -x -E '[0-9]+|suche( .*)?|hilfe|neu|liste|befehlshelfer.*' \
              | sort | uniq -c | sort -rn | head -n 300 \
              | awk '{ c=$1; sub(/^[ ]*[0-9]+ /, ""); print c "\t" $0 }' > "$BH_STATS"
        else
            : > "$BH_STATS"
        fi
    fi
    # shellcheck disable=SC1090
    [[ -r $BH_CONF ]] && . "$BH_CONF"
    [[ $BH_TOP =~ ^[0-9]+$ ]] || BH_TOP=10
    (( BH_TOP < 1 )) && BH_TOP=1
    (( BH_TOP > 10 )) && BH_TOP=10
}

# ---- Hilfsfunktionen ---------------------------------------------------------
BH_E=$'\e'
BH_RESET="${BH_E}[0m"
BH_FETT="${BH_E}[1m"
BH_CYAN="${BH_E}[36m"
BH_GELB="${BH_E}[1;33m"
BH_GRAU="${BH_E}[90m"
BH_ROT="${BH_E}[1;31m"
BH_GRUEN="${BH_E}[1;32m"
BH_BALKEN="${BH_E}[30;46m"     # schwarz auf türkis (Norton-Commander-Stil)

# Text auf genau $2 Zeichen bringen (abschneiden oder mit Leerzeichen auffüllen)
__bh_pad() {
    local s=$1 w=$2
    (( w <= 0 )) && { REPLY=""; return; }
    if (( ${#s} > w )); then
        (( w > 1 )) && s="${s:0:w-1}…" || s="${s:0:w}"
    fi
    printf -v REPLY '%s%*s' "$s" $(( w - ${#s} )) ''
}

__bh_wiederholen() {   # Zeichen $1, Anzahl $2
    local s="" i
    for (( i = 0; i < $2; i++ )); do s+=$1; done
    REPLY=$s
}

# ---- Top-Liste berechnen -----------------------------------------------------
# Ergebnis: Arrays BH_T_CMD, BH_T_DESC, BH_T_SUDO
__bh_top_berechnen() {
    BH_T_CMD=() BH_T_DESC=() BH_T_SUDO=()
    local zeile
    while IFS=$'\037' read -r c d s; do
        [[ -z $c ]] && continue
        BH_T_CMD+=("$c"); BH_T_DESC+=("$d"); BH_T_SUDO+=("$s")
    done < <(
        BH_STARTER_LISTE="$BH_STARTER" BH_N="$BH_TOP" \
        BH_F1="$BH_BEFEHLE" BH_F2="$BH_EIGENE" BH_F3="$BH_STATS" \
        awk '
        function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
        function mkre(s,   r, i, ch, rest, p) {
            r = ""
            while (length(s) > 0) {
                ch = substr(s, 1, 1)
                if (ch == "<" && (p = index(s, ">")) > 0) { r = r ".+"; s = substr(s, p + 1); continue }
                if (ch ~ /[A-Za-z0-9 _=,-]/) r = r ch
                else if (ch == "^") r = r "\\^"
                else if (ch == "\\") r = r "\\\\"
                else r = r "[" ch "]"
                s = substr(s, 2)
            }
            return "^" r "$"
        }
        function beschreibung(c,   i) {
            if (c in exakt) return exakt[c]
            for (i = 1; i <= nt; i++) if (c ~ tre[i]) return tdesc[i]
            return ""
        }
        BEGIN { FS = "\n"; f1 = ENVIRON["BH_F1"]; f2 = ENVIRON["BH_F2"]; f3 = ENVIRON["BH_F3"]; n = ENVIRON["BH_N"] + 0 }
        FILENAME == f1 || FILENAME == f2 {
            if ($0 ~ /^[ \t]*#/ || $0 ~ /^[ \t]*$/) next
            k = split($0, p, / ## /)
            c = trim(p[1]); d = (k >= 2) ? trim(p[2]) : ""
            if (c == "") next
            if (!(c in exakt)) { exakt[c] = d; if (index(c, "<")) { nt++; tre[nt] = mkre(c); tdesc[nt] = d } }
            next
        }
        FILENAME == f3 {
            t = index($0, "\t"); if (t == 0) next
            c = substr($0, t + 1); if (c == "" || (c in zahl)) next
            z = substr($0, 1, t - 1) + 0; if (z < 2) next      # erst ab 2x Benutzung in die Top-Liste
            zahl[c] = z; ns++; sc[ns] = c
            next
        }
        END {
            # die n häufigsten Befehle auswählen
            for (j = 1; j <= n; j++) {
                best = 0
                for (i = 1; i <= ns; i++) if (!(sc[i] in gewaehlt) && (best == 0 || zahl[sc[i]] > zahl[sc[best]])) best = i
                if (best == 0) break
                gewaehlt[sc[best]] = 1; liste[++m] = sc[best]
            }
            # mit Starter-Befehlen auffüllen, falls noch zu wenige
            k = split(ENVIRON["BH_STARTER_LISTE"], st, "|")
            for (i = 1; i <= k && m < n; i++) if (!(st[i] in gewaehlt)) { gewaehlt[st[i]] = 1; liste[++m] = st[i] }
            for (i = 1; i <= m; i++) {
                c = liste[i]
                print c "\037" beschreibung(c) "\037" ((c ~ /(^|[;&|] *)sudo /) ? 1 : 0)
            }
        }' "$BH_BEFEHLE" "$BH_EIGENE" "$BH_STATS" 2>/dev/null
    )
}

# ---- Statistik: zuletzt ausgeführten Befehl zählen ---------------------------
__bh_zaehlen() {
    local h nr cmd
    h=$(HISTTIMEFORMAT= builtin history 1 2>/dev/null)
    [[ $h =~ ^[[:space:]]*([0-9]+)\*?[[:space:]]+(.*)$ ]] || return 1
    nr=${BASH_REMATCH[1]}; cmd=${BASH_REMATCH[2]}
    if [[ -z $BH_LETZTE_NR ]]; then BH_LETZTE_NR=$nr; return 1; fi   # erster Prompt
    [[ $nr == "$BH_LETZTE_NR" ]] && return 1
    BH_LETZTE_NR=$nr
    cmd=${cmd%"${cmd##*[![:space:]]}"}
    [[ -z $cmd || $cmd == *$'\t'* ]] && return 1
    [[ $cmd =~ ^([0-9]+|suche( .*)?|hilfe|neu|liste|befehlshelfer.*)$ ]] && return 1
    local tmp="$BH_STATS.tmp.$$"
    BH_C="$cmd" awk 'BEGIN { FS = OFS = "\t"; c = ENVIRON["BH_C"] }
        $2 == c { $1 = $1 + 1; f = 1 } { print }
        END { if (!f) print 1, c }' "$BH_STATS" > "$tmp" 2>/dev/null && mv -f "$tmp" "$BH_STATS"
    return 0
}

# ---- Schnellwahl-Aliase 1 … 10 ------------------------------------------------
__bh_aliase_setzen() {
    local i
    for (( i = 1; i <= 10; i++ )); do unalias "$i" 2>/dev/null; done
    (( BH_AKTIV )) || return
    for (( i = 1; i <= ${#BH_T_CMD[@]}; i++ )); do
        alias "$i"="__bh_nr $i"
    done
}

# ---- Zeichnen ----------------------------------------------------------------
__bh_groesse() {
    BH_L=$LINES BH_C=$COLUMNS
    if [[ -z $BH_L || -z $BH_C ]]; then
        read -r BH_L BH_C < <(stty size 2>/dev/null)
    fi
    [[ $BH_L =~ ^[0-9]+$ && $BH_C =~ ^[0-9]+$ ]]
}

# Cursorposition abfragen -> BH_ROW, BH_COL
__bh_cursor() {
    local _r
    BH_ROW="" BH_COL=""
    IFS='[;' read -rs -t 0.3 -d R -p "${BH_E}[6n" _r BH_ROW BH_COL </dev/tty 2>/dev/tty
    [[ $BH_ROW =~ ^[0-9]+$ && $BH_COL =~ ^[0-9]+$ ]] || { BH_ROW=$BH_L; BH_COL=1; }
}

__bh_leiste_text() {   # Norton-Commander-Leiste für Breite $1
    local w=$1 i c0 c1 nummer label breite out=""
    local -a namen=("Hilfe" "Aus" "Suche" "Neu" "Liste" "" "" "" "" "")
    local anz=10
    (( w < 95 )) && anz=5          # schmales Fenster: nur die belegten Tasten F1–F5
    for (( i = 0; i < anz; i++ )); do
        c0=$(( i * w / anz )); c1=$(( (i + 1) * w / anz ))
        nummer="F$(( i + 1 ))"
        breite=$(( c1 - c0 - ${#nummer} ))
        local luecke=""
        if (( i < anz - 1 && breite - 1 >= ${#namen[i]} )); then breite=$(( breite - 1 )); luecke=" "; fi
        __bh_pad "${namen[i]}" "$breite"
        out+="${BH_RESET}${BH_FETT}${nummer}${BH_RESET}${BH_BALKEN}${REPLY}${BH_RESET}${luecke}"
    done
    REPLY=$out
}

__bh_zeichnen() {
    (( BH_AKTIV )) || return
    __bh_groesse || return
    local L=$BH_L C=$(( BH_C - 1 ))   # letzte Spalte frei lassen (kein Zeilenumbruch)
    (( L < 6 || C < 30 )) && return

    local n=${#BH_T_CMD[@]} H
    [[ $BH_ANSICHT == leiste ]] && n=0
    (( n > 0 )) && H=$(( n + 3 )) || H=1
    if (( L - H < 8 )); then             # kleines Fenster: Liste kürzen
        n=$(( L - 8 - 3 )); (( n < 3 )) && n=0
        (( n > 0 )) && H=$(( n + 3 )) || H=1
    fi
    local oben=$(( L - H ))
    BH_H=$H

    __bh_cursor
    local row=$BH_ROW col=$BH_COL out="" i

    if (( row > oben )); then          # Platz schaffen: Inhalt nach oben schieben
        out+="${BH_E}[r${BH_E}[${L};1H"
        for (( i = 0; i < row - oben; i++ )); do out+=$'\n'; done
        row=$oben
    fi
    # Fenstergröße geändert? Reste der alten Leiste wegwischen
    if [[ -n $BH_ALT_OBEN ]] && (( BH_ALT_OBEN != oben )); then
        for (( i = BH_ALT_OBEN + 1; i <= BH_ALT_L && i <= L; i++ )); do
            (( i == row )) && continue
            out+="${BH_E}[${i};1H${BH_E}[2K"
        done
    fi
    BH_ALT_OBEN=$oben BH_ALT_L=$L
    out+="${BH_E}[1;${oben}r"                  # Scrollbereich oberhalb der Leiste
    for (( i = oben + 1; i <= L; i++ )); do out+="${BH_E}[${i};1H${BH_E}[2K"; done

    local z=$(( oben + 1 ))
    if (( n > 0 )); then
        local innen=$(( C - 2 )) titel=" BEFEHLSHELFER · Deine Top $n " cw=0 dw
        for (( i = 0; i < n; i++ )); do (( ${#BH_T_CMD[i]} > cw )) && cw=${#BH_T_CMD[i]}; done
        (( cw > innen * 2 / 5 )) && cw=$(( innen * 2 / 5 ))
        dw=$(( innen - 5 - cw - 2 - 8 ))

        __bh_wiederholen "─" $(( C - 3 - ${#titel} ))
        out+="${BH_E}[${z};1H${BH_CYAN}┌─${BH_BALKEN}${titel}${BH_RESET}${BH_CYAN}${REPLY}┐${BH_RESET}"
        (( z++ ))
        for (( i = 0; i < n; i++ )); do
            local nrtxt cmdtxt desctxt tag="        "
            printf -v nrtxt ' %2d  ' $(( i + 1 ))
            __bh_pad "${BH_T_CMD[i]}" "$cw"; cmdtxt=$REPLY
            __bh_pad "${BH_T_DESC[i]}" "$dw"; desctxt=$REPLY
            [[ ${BH_T_SUDO[i]} == 1 ]] && tag=" ${BH_ROT}[sudo]${BH_RESET} "
            out+="${BH_E}[${z};1H${BH_CYAN}│${BH_RESET}${BH_GELB}${nrtxt}${BH_RESET}${BH_FETT}${cmdtxt}${BH_RESET}  ${BH_GRAU}${desctxt}${BH_RESET}${tag}${BH_CYAN}│${BH_RESET}"
            (( z++ ))
        done
        local links="─ Zahl eintippen + Enter = ausführen " rechts=" F3 = Suche ─"
        __bh_wiederholen "─" $(( C - 2 - ${#links} - ${#rechts} ))
        out+="${BH_E}[${z};1H${BH_CYAN}└${links}${REPLY}${rechts}┘${BH_RESET}"
        (( z++ ))
    fi
    __bh_leiste_text "$C"
    out+="${BH_E}[${z};1H${REPLY}"
    out+="${BH_E}[${row};${col}H"
    printf '%s' "$out"
}

__bh_entfernen() {
    __bh_groesse || return
    __bh_cursor
    local L=$BH_L H=${BH_H:-1} out="${BH_E}[r" i
    for (( i = L - H + 1; i <= L; i++ )); do out+="${BH_E}[${i};1H${BH_E}[2K"; done
    out+="${BH_E}[${BH_ROW};${BH_COL}H"
    printf '%s' "$out"
}

# ---- Läuft vor jedem Prompt ---------------------------------------------------
__bh_prompt() {
    local rc=$?
    if __bh_zaehlen || [[ -z $BH_TOP_FERTIG ]]; then
        __bh_top_berechnen; BH_TOP_FERTIG=1
        __bh_aliase_setzen
    fi
    __bh_zeichnen
    return $rc
}

# ---- Befehl ausführen (mit Platzhaltern & Sicherheitsabfrage) ----------------
__bh_gefaehrlich() {
    local c=" $1 "
    BH_WARNUNG=""
    if   [[ $c =~ [[:space:]\;\&\|]rm[[:space:]] ]];        then BH_WARNUNG="Löscht Dateien endgültig – ohne Papierkorb!"
    elif [[ $c =~ [[:space:]]dd[[:space:]] ]];                then BH_WARNUNG="Schreibt direkt auf Laufwerke – ein Tippfehler kann alles löschen!"
    elif [[ $c =~ mkfs|wipefs|shred|fdisk|parted ]];          then BH_WARNUNG="Verändert oder löscht Laufwerke/Partitionen!"
    elif [[ $c =~ (chmod|chown)[[:space:]]+-R ]];             then BH_WARNUNG="Ändert Rechte für einen ganzen Ordner samt Inhalt!"
    elif [[ $c =~ apt(-get)?[[:space:]]+(remove|purge|autoremove) ]]; then BH_WARNUNG="Entfernt Programme vom System!"
    elif [[ $c =~ [[:space:]](shutdown|reboot|poweroff|halt)[[:space:]] ]]; then BH_WARNUNG="Fährt den Rechner herunter bzw. startet ihn neu!"
    elif [[ $c =~ kill(all)?[[:space:]] ]];                   then BH_WARNUNG="Beendet laufende Programme – ungespeicherte Daten gehen verloren!"
    elif [[ $c =~ \>[[:space:]]*/dev/sd ]];                   then BH_WARNUNG="Schreibt direkt auf ein Laufwerk!"
    fi
    [[ -n $BH_WARNUNG ]]
}

__bh_ausfuehren() {
    local cmd=$1 inhalt name vorschlag wert q
    # Platzhalter <Name> oder <Name:Vorschlag> abfragen
    while [[ $cmd =~ \<([^\<\>]+)\> ]]; do
        inhalt=${BASH_REMATCH[1]}
        name=${inhalt%%:*}; vorschlag=""
        [[ $inhalt == *:* ]] && vorschlag=${inhalt#*:}
        read -e -r -p "  ${BH_CYAN}${name}${BH_RESET}: " -i "$vorschlag" wert || { echo; return 1; }
        if [[ -z $wert ]]; then echo "  Abgebrochen."; return 1; fi
        if [[ $wert == "~" ]]; then q="~"
        elif [[ $wert == "~/"* ]]; then printf -v q '%q' "${wert#\~/}"; q="~/$q"
        else printf -v q '%q' "$wert"; fi
        cmd=${cmd/"<$inhalt>"/$q}
    done

    printf '  %s➜%s %s%s%s\n' "$BH_GRUEN" "$BH_RESET" "$BH_FETT" "$cmd" "$BH_RESET"

    if (( BH_SICHERHEIT )) && __bh_gefaehrlich "$cmd"; then
        local a
        printf '  %s⚠ ACHTUNG:%s %s\n' "$BH_ROT" "$BH_RESET" "$BH_WARNUNG"
        read -r -n 1 -p "  Wirklich ausführen? [j = ja / N = nein] " a; echo
        [[ $a == [jJyY] ]] || { echo "  Nicht ausgeführt."; return 1; }
    fi
    if [[ $cmd =~ (^|[\;\&\|][[:space:]]*)sudo[[:space:]] ]]; then
        printf '  %sHinweis:%s Admin-Rechte nötig. Beim Passwort-Tippen sieht man keine Zeichen – das ist normal.\n' "$BH_GELB" "$BH_RESET"
    fi
    builtin history -s "$cmd"
    eval "$cmd"
}

__bh_nr() {
    local cmd=${BH_T_CMD[$1 - 1]}
    if [[ -z $cmd ]]; then echo "  Die Nummer $1 ist nicht belegt."; return 1; fi
    __bh_ausfuehren "$cmd"
}

# ---- Benutzer-Befehle ---------------------------------------------------------
suche() {
    local wort="$*" nr i
    if [[ -z $wort ]]; then
        read -e -r -p "  ${BH_CYAN}Suchwort${BH_RESET} (z. B. netz, wlan, speicher): " wort || { echo; return 1; }
    fi
    [[ -z ${wort// /} ]] && return 0

    local -a e_cmd=() e_desc=()
    while IFS=$'\037' read -r c d; do e_cmd+=("$c"); e_desc+=("$d"); done < <(
        BH_W="$wort" BH_F1="$BH_BEFEHLE" BH_F2="$BH_EIGENE" BH_F3="$BH_STATS" \
        awk '
        function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
        function treffer(c, d, k,   i, s, t, cl, kl, dl) {
            cl = tolower(c); kl = tolower(k); dl = tolower(d); s = 0
            for (i = 1; i <= nw; i++) {
                t = 0
                if (index(cl, w[i])) t = 3; else if (index(kl, w[i])) t = 2; else if (index(dl, w[i])) t = 1
                if (t == 0) return 0
                s += t
            }
            return s
        }
        BEGIN { FS = "\n"; nw = split(tolower(ENVIRON["BH_W"]), w, /[ \t]+/)
                f1 = ENVIRON["BH_F1"]; f2 = ENVIRON["BH_F2"]; f3 = ENVIRON["BH_F3"] }
        FILENAME == f1 || FILENAME == f2 {
            if ($0 ~ /^[ \t]*#/ || $0 ~ /^[ \t]*$/) next
            k = split($0, p, / ## /); c = trim(p[1]); d = (k >= 2) ? trim(p[2]) : ""; kw = (k >= 3) ? trim(p[3]) : ""
            if (c == "" || (c in da)) next
            da[c] = 1; s = treffer(c, d, kw)
            if (s > 0) print s "\t" (++nr) "\t" c "\t" d
            next
        }
        FILENAME == f3 {
            t = index($0, "\t"); c = substr($0, t + 1)
            if (c == "" || (c in da)) next
            da[c] = 1; s = treffer(c, "", "")
            if (s > 0) print s "\t" (++nr + 100000) "\t" c "\t" "(aus deinem Verlauf)"
        }' "$BH_BEFEHLE" "$BH_EIGENE" "$BH_STATS" 2>/dev/null \
        | sort -t $'\t' -k1,1nr -k2,2n | head -n 20 | cut -f3,4 | tr '\t' '\037'
    )

    if (( ${#e_cmd[@]} == 0 )); then
        echo "  Nichts gefunden für „$wort“. Tipp: kürzeres Wort probieren, z. B. „netz“ statt „netzwerk“."
        return 1
    fi
    local cw=0
    for (( i = 0; i < ${#e_cmd[@]}; i++ )); do (( ${#e_cmd[i]} > cw )) && cw=${#e_cmd[i]}; done
    (( cw > 40 )) && cw=40
    printf '\n  %sSuche: %s%s  ·  %d Treffer\n\n' "$BH_FETT" "$wort" "$BH_RESET" "${#e_cmd[@]}"
    for (( i = 0; i < ${#e_cmd[@]}; i++ )); do
        __bh_pad "${e_cmd[i]}" "$cw"
        printf '  %s%2d%s  %s%s%s  %s%s%s\n' "$BH_GELB" $(( i + 1 )) "$BH_RESET" "$BH_FETT" "$REPLY" "$BH_RESET" "$BH_GRAU" "${e_desc[i]}" "$BH_RESET"
    done
    echo
    read -r -p "  Nummer wählen (Enter = abbrechen): " nr
    [[ -z $nr ]] && return 0
    if [[ ! $nr =~ ^[0-9]+$ ]] || (( nr < 1 || nr > ${#e_cmd[@]} )); then
        echo "  Ungültige Nummer."; return 1
    fi
    __bh_ausfuehren "${e_cmd[nr - 1]}"
}

neu() {
    local c d k
    printf '\n  %sNeuen Befehl zu deiner Liste hinzufügen%s  (Enter ohne Eingabe = abbrechen)\n\n' "$BH_FETT" "$BH_RESET"
    read -e -r -p "  Befehl: " c || { echo; return 1; }
    [[ -z $c ]] && { echo "  Abgebrochen."; return 0; }
    read -e -r -p "  Was macht er? (kurz): " d
    read -e -r -p "  Suchwörter (optional, mit Komma): " k
    printf '%s ## %s ## %s\n' "$c" "$d" "$k" >> "$BH_EIGENE"
    echo "  ${BH_GRUEN}Gespeichert.${BH_RESET} Du findest ihn jetzt mit F3 (Suche)."
    echo "  Tipp: Platzhalter wie <Ordner> oder <Ziel:google.de> werden beim Ausführen abgefragt."
}

liste() {
    local ed=${VISUAL:-${EDITOR:-nano}}
    command -v "${ed%% *}" >/dev/null 2>&1 || ed=nano
    $ed "$BH_EIGENE"
}

hilfe() {
    cat <<EOF

  ${BH_FETT}BEFEHLSHELFER ${BH_VERSION}${BH_RESET} – Schnellwahl für Terminal-Befehle

  ${BH_GELB}Zahl + Enter${BH_RESET}   Befehl aus der Top-Liste ausführen (z. B. 3 und Enter)
  ${BH_GELB}F1${BH_RESET}  hilfe       Diese Hilfe anzeigen
  ${BH_GELB}F2${BH_RESET}             Befehlshelfer ein- und ausschalten
  ${BH_GELB}F3${BH_RESET}  suche       Befehle nach Stichwort suchen (z. B. „wlan“, „speicher“)
  ${BH_GELB}F4${BH_RESET}  neu         Eigenen Befehl hinzufügen
  ${BH_GELB}F5${BH_RESET}  liste       Eigene Befehle bearbeiten

  Die Top-Liste lernt mit: Was du oft benutzt, rutscht nach oben.
  Gefährliche Befehle (z. B. rm, dd) werden vorher nachgefragt.

  Einstellungen:     ${BH_GRAU}$BH_CONF${BH_RESET}
  Eigene Befehle:    ${BH_GRAU}$BH_EIGENE${BH_RESET}

  Reagiert eine F-Taste nicht, benutzt sie evtl. das Terminal selbst
  (z. B. F1 = Terminal-Hilfe). Dann einfach das Wort eintippen:
  hilfe, suche, neu, liste  –  oder:  befehlshelfer an / befehlshelfer aus

EOF
}

__bh_umschalten() {
    if (( BH_AKTIV )); then
        __bh_entfernen; BH_AKTIV=0; BH_ALT_OBEN=""
    else
        BH_AKTIV=1; __bh_top_berechnen; BH_TOP_FERTIG=1; __bh_zeichnen
    fi
    __bh_aliase_setzen
}

befehlshelfer() {
    case "$1" in
        an|ein|on)   (( BH_AKTIV )) || __bh_umschalten ;;
        aus|off)     (( BH_AKTIV )) && __bh_umschalten ;;
        info|version) echo "Befehlshelfer $BH_VERSION – Programm: $BH_DIR" ;;
        *)           hilfe ;;
    esac
    return 0
}

# ---- Tastenbelegung ------------------------------------------------------------
__bh_tasten() {
    local k
    # F2: direkt umschalten (ohne Text in der Eingabezeile)
    for k in '\eOQ' '\e[12~' '\e[[B'; do bind -x "\"$k\": __bh_umschalten" 2>/dev/null; done
    # F1/F3/F4/F5: Wort eintippen und Enter (Zeile vorher leeren)
    for k in '\eOP' '\e[11~' '\e[[A'; do bind "\"$k\": \"\\C-a\\C-khilfe\\C-m\"" 2>/dev/null; done
    for k in '\eOR' '\e[13~' '\e[[C'; do bind "\"$k\": \"\\C-a\\C-ksuche\\C-m\"" 2>/dev/null; done
    for k in '\eOS' '\e[14~' '\e[[D'; do bind "\"$k\": \"\\C-a\\C-kneu\\C-m\"" 2>/dev/null; done
    for k in '\e[15~' '\e[[E';        do bind "\"$k\": \"\\C-a\\C-kliste\\C-m\"" 2>/dev/null; done
}

# ---- Start --------------------------------------------------------------------
__bh_einrichten
__bh_tasten

# Interne Eingaben nicht im Verlauf speichern
HISTIGNORE="${HISTIGNORE:+$HISTIGNORE:}[1-9]:10:suche:suche *:hilfe:neu:liste:befehlshelfer*"

# In PROMPT_COMMAND einhängen (als letztes, damit die Leiste zuletzt gezeichnet wird)
__bh_pc=${PROMPT_COMMAND}
while [[ $__bh_pc == *[\;[:space:]] ]]; do __bh_pc=${__bh_pc%?}; done
PROMPT_COMMAND="${__bh_pc:+$__bh_pc; }__bh_prompt"
unset __bh_pc

BH_AKTIV=0
(( BH_START_AN )) && BH_AKTIV=1
