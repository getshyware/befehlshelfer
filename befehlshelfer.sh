# ---------------------------------------------------------------------------
#  BEFEHLSHELFER – Schnellwahl für Terminal-Befehle (für Linux-Einsteiger)
#  Version 0.2.3  ·  Lizenz: GPL-3.0
#
#  Wird automatisch aus ~/.bashrc geladen (siehe install.sh).
#
#  Tasten:  F1 Hilfe · F2 An/Aus · F3 Suche · F4 Neu · F5 Liste · F6 Update · F7 Test
#           F8 Themen · F10 Ende
#  Befehle: hilfe · suche [wort] · neu · liste · aktualisieren · schnelltest · themen
#           beenden · befehlshelfer an|aus|info
#  Schnellwahl: Zahl 1–10 eintippen und Enter drücken
# ---------------------------------------------------------------------------

# Nur in interaktiver Bash laden – und nur einmal
[[ $- == *i* ]] || return 0
[ -n "$BASH_VERSION" ] || return 0
[[ -n $BH_GELADEN ]] && return 0
BH_GELADEN=1

BH_VERSION="0.2.3"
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
BH_TEST_INTERNET=1     # 1 = Schnelltest (F7) prüft auch die Internetverbindung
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

# Soll der Schnelltest (F7) auch die Internetverbindung prüfen? (1 = ja, 0 = nein)
# Dabei wird einmal 9.9.9.9 angepingt und debian.org nachgeschlagen – sonst nichts.
BH_TEST_INTERNET=1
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
              | grep -v -x -E '[0-9]+|suche( .*)?|hilfe|neu|liste|aktualisieren|schnelltest|themen|beenden|befehlshelfer.*' \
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
    [[ $cmd =~ ^([0-9]+|suche( .*)?|hilfe|neu|liste|aktualisieren|schnelltest|themen|beenden|befehlshelfer.*)$ ]] && return 1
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
__bh_groesse() {   # aktuelle Größe direkt vom Terminal (stimmt auch gleich nach dem Ziehen am Fenster)
    BH_L="" BH_C=""
    read -r BH_L BH_C < <(stty size 2>/dev/null </dev/tty)
    [[ $BH_L =~ ^[0-9]+$ && $BH_C =~ ^[0-9]+$ ]] || { BH_L=$LINES BH_C=$COLUMNS; }
    [[ $BH_L =~ ^[0-9]+$ && $BH_C =~ ^[0-9]+$ ]]
}

# ---- Listen passend zur Fensterbreite ausgeben ------------------------------------
# Text an Wortgrenzen in Zeilen von höchstens $2 Zeichen umbrechen -> Array BH_ZEILEN
__bh_umbrechen() {
    local w=$2 zeile="" wort
    local -a woerter
    BH_ZEILEN=()
    (( w < 8 )) && w=8
    read -r -a woerter <<< "$1"
    for wort in "${woerter[@]}"; do
        while (( ${#wort} > w )); do                 # überlanges Wort hart teilen
            [[ -n $zeile ]] && { BH_ZEILEN+=("$zeile"); zeile=""; }
            BH_ZEILEN+=("${wort:0:w}"); wort=${wort:w}
        done
        if [[ -z $zeile ]]; then zeile=$wort
        elif (( ${#zeile} + 1 + ${#wort} <= w )); then zeile+=" $wort"
        else BH_ZEILEN+=("$zeile"); zeile=$wort; fi
    done
    [[ -n $zeile || ${#BH_ZEILEN[@]} -eq 0 ]] && BH_ZEILEN+=("$zeile")
}

# Text auf höchstens $2 Zeichen kürzen (mit …) -> REPLY
__bh_kuerzen() {
    if (( ${#1} > $2 )); then REPLY="${1:0:$2-1}…"; else REPLY=$1; fi
}

# Breite der Befehls-Spalte für eine Liste: $@ = Befehle -> BH_CW (setzt auch BH_BREITE)
__bh_spalte() {
    local c max=0
    __bh_groesse; BH_BREITE=${BH_C:-80}
    for c in "$@"; do (( ${#c} > max )) && max=${#c}; done
    local grenze=$(( (BH_BREITE - 8) * 45 / 100 ))
    (( grenze > 40 )) && grenze=40
    (( grenze < 12 )) && grenze=12
    if (( max > grenze )); then                   # die meisten Befehle sollen nebeneinander passen
        local -a laengen=() ; local n=0 l
        for c in "$@"; do (( ${#c} <= grenze )) && laengen+=("${#c}"); done
        max=0; for l in "${laengen[@]}"; do (( l > max )) && max=$l; done
        (( max == 0 )) && max=$grenze
    fi
    BH_CW=$(( max < grenze ? max : grenze ))
}

# Eine Listenzeile: Nummer, Befehl, Erklärung – die Erklärung bricht in ihrer Spalte um.
# $1 = Nummer, $2 = Befehl, $3 = Erklärung (Breite der Befehls-Spalte vorher mit __bh_spalte)
__bh_listenzeile() {
    local nr=$1 cmd=$2 desc=$3 i
    local spalte=$(( 6 + BH_CW + 2 )) rest=$(( BH_BREITE - 6 - BH_CW - 2 - 1 ))
    if (( rest >= 18 )); then
        __bh_umbrechen "$desc" "$rest"
        if (( ${#cmd} > BH_CW )); then             # langer Befehl: ganz zeigen, Erklärung darunter
            __bh_kuerzen "$cmd" $(( BH_BREITE - 7 ))
            printf '  %s%2d%s  %s%s%s\n' "$BH_GELB" "$nr" "$BH_RESET" "$BH_FETT" "$REPLY" "$BH_RESET"
            i=0
        else
            __bh_pad "$cmd" "$BH_CW"
            printf '  %s%2d%s  %s%s%s  %s%s%s\n' "$BH_GELB" "$nr" "$BH_RESET" "$BH_FETT" "$REPLY" "$BH_RESET" "$BH_GRAU" "${BH_ZEILEN[0]}" "$BH_RESET"
            i=1
        fi
        for (( ; i < ${#BH_ZEILEN[@]}; i++ )); do
            printf '%*s%s%s%s\n' "$spalte" '' "$BH_GRAU" "${BH_ZEILEN[i]}" "$BH_RESET"
        done
    else                                               # sehr schmal: Erklärung unter den Befehl
        __bh_kuerzen "$cmd" $(( BH_BREITE - 7 ))
        printf '  %s%2d%s  %s%s%s\n' "$BH_GELB" "$nr" "$BH_RESET" "$BH_FETT" "$REPLY" "$BH_RESET"
        __bh_umbrechen "$desc" $(( BH_BREITE - 9 ))
        for (( i = 0; i < ${#BH_ZEILEN[@]}; i++ )); do
            [[ -n ${BH_ZEILEN[i]} ]] && printf '      %s%s%s\n' "$BH_GRAU" "${BH_ZEILEN[i]}" "$BH_RESET"
        done
    fi
}

# Eingerückten Text umbrochen ausgeben: $1 = Einrückung, $2 = Text, $3 = Farbe
__bh_absatz() {
    local i
    __bh_groesse
    __bh_umbrechen "$2" $(( ${BH_C:-80} - $1 - 1 ))
    for (( i = 0; i < ${#BH_ZEILEN[@]}; i++ )); do printf '%*s%s%s%s\n' "$1" '' "$3" "${BH_ZEILEN[i]}" "$BH_RESET"; done
}

# Cursorposition abfragen -> BH_ROW, BH_COL
__bh_cursor() {
    local _r
    BH_ROW="" BH_COL=""
    IFS='[;' read -rs -t 0.3 -d R -p "${BH_E}[6n" _r BH_ROW BH_COL </dev/tty 2>/dev/tty
    [[ $BH_ROW =~ ^[0-9]+$ && $BH_COL =~ ^[0-9]+$ ]] || { BH_ROW=$BH_L; BH_COL=1; }
}

__bh_leiste_text() {   # Norton-Commander-Leiste für Breite $1
    local w=$1 i j k out=""
    local -a namen=("Hilfe" "Aus" "Suche" "Neu" "Liste" "Update" "Test" "Themen" "" "Ende")
    local -a tasten=(0 1 2 3 4 5 6 7 9)              # F9 ist frei – nur zeigen, wenn Platz ist
    (( w >= 100 )) && tasten=(0 1 2 3 4 5 6 7 8 9)
    local anz=${#tasten[@]} luecke=1 nummern=0 summe=0
    local -a lw=()
    for (( j = 0; j < anz; j++ )); do
        i=${tasten[j]}
        lw[j]=${#namen[i]}; (( lw[j] == 0 )) && lw[j]=4
        nummern=$(( nummern + ${#i} + 1 + (i == 9 ? 1 : 0) ))   # „F“ + Ziffer(n)
        summe=$(( summe + lw[j] ))
    done
    local gesamt=$(( nummern + summe + anz - 1 ))
    (( gesamt > w )) && { luecke=0; gesamt=$(( nummern + summe )); }
    if (( gesamt > w )); then                         # zu schmal: die längsten Wörter kürzen
        while (( gesamt > w )); do
            k=0; for (( j = 1; j < anz; j++ )); do (( lw[j] > lw[k] )) && k=$j; done
            (( lw[k] <= 1 )) && break
            lw[k]=$(( lw[k] - 1 )); gesamt=$(( gesamt - 1 ))
        done
    fi
    local extra=$(( w - gesamt )) frei=0
    (( extra < 0 )) && extra=0
    if (( ! luecke )); then frei=$(( extra < anz - 1 ? extra : anz - 1 )); extra=$(( extra - frei )); fi
    for (( j = 0; j < anz; j++ )); do lw[j]=$(( lw[j] + extra / anz + (j < extra % anz ? 1 : 0) )); done
    for (( j = 0; j < anz; j++ )); do
        i=${tasten[j]}
        __bh_pad "${namen[i]}" "${lw[j]}"
        out+="${BH_RESET}${BH_FETT}F$(( i + 1 ))${BH_RESET}${BH_BALKEN}${REPLY}${BH_RESET}"
        (( j < anz - 1 && (luecke || j < frei) )) && out+=" "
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

# ---- Fenstergröße geändert ---------------------------------------------------------
# Das Terminal verschiebt oder bricht die alte Leiste beim Ziehen am Fenster um. Deshalb sofort
# den unteren Bereich wegwischen und alles in der neuen Größe neu zeichnen.
__bh_winch() {
    (( BH_AKTIV )) || return 0
    [[ $BH_IN_WINCH ]] && return 0
    BH_IN_WINCH=1
    if __bh_groesse; then
        __bh_cursor
        local L=$BH_L h=${BH_H:-1} von i out
        von=$(( L - 2 * h - 2 )); (( von < 1 )) && von=1
        out="${BH_E}[r"
        for (( i = von; i <= L; i++ )); do
            (( i == BH_ROW )) && continue              # die Eingabezeile stehen lassen
            out+="${BH_E}[${i};1H${BH_E}[2K"
        done
        out+="${BH_E}[${BH_ROW};${BH_COL}H"
        printf '%s' "$out"
        BH_ALT_OBEN=""
        __bh_zeichnen
    fi
    BH_IN_WINCH=""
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
    elif [[ $c =~ mkfs|wipefs|shred|parted ]] || { [[ $c =~ fdisk ]] && [[ ! $c =~ fdisk[[:space:]]+-l ]]; }; then BH_WARNUNG="Verändert oder löscht Festplatten/Partitionen!"
    elif [[ $c =~ rsync.*--delete ]];                         then BH_WARNUNG="Löscht im Ziel alles, was in der Quelle fehlt!"
    elif [[ $c =~ (chmod|chown)[[:space:]]+-R ]];             then BH_WARNUNG="Ändert Rechte für einen ganzen Ordner samt Inhalt!"
    elif [[ $c =~ apt(-get)?[[:space:]]+(remove|purge|autoremove) ]]; then BH_WARNUNG="Entfernt Programme vom System!"
    elif [[ $c =~ [[:space:]](shutdown|reboot|poweroff|halt)[[:space:]] ]]; then BH_WARNUNG="Fährt den Rechner herunter bzw. startet ihn neu!"
    elif [[ $c =~ kill(all)?[[:space:]] ]];                   then BH_WARNUNG="Beendet laufende Programme – ungespeicherte Daten gehen verloren!"
    elif [[ $c =~ \>[[:space:]]*/dev/sd ]];                   then BH_WARNUNG="Schreibt direkt auf ein Laufwerk!"
    fi
    [[ -n $BH_WARNUNG ]]
}

# Hinweiszeile: $1 = Bezeichnung (farbig), $2 = Text (bricht eingerückt um), $3 = Farbe
__bh_hinweis() {
    local i ein=$(( 2 + ${#1} + 1 ))
    __bh_groesse
    __bh_umbrechen "$2" $(( ${BH_C:-80} - ein - 1 ))
    printf '  %s%s%s %s\n' "$3" "$1" "$BH_RESET" "${BH_ZEILEN[0]}"
    for (( i = 1; i < ${#BH_ZEILEN[@]}; i++ )); do printf '%*s%s\n' "$ein" '' "${BH_ZEILEN[i]}"; done
}

# Vor dem Ausführen erklären, welche Passwort- oder Bestätigungsabfragen gleich kommen
__bh_passwort_hinweise() {
    local c=" $1 " t="Passwort:"
    # sudo: fragt nach dem eigenen Anmelde-Passwort – außer es ist noch gemerkt
    if [[ $c =~ [[:space:]\;\&\|\(]sudo[[:space:]] ]] && (( EUID != 0 )); then
        if sudo -n true 2>/dev/null; then
            __bh_hinweis "$t" "Admin-Rechte nötig. Dein Passwort ist noch gemerkt (sudo merkt es sich einige Minuten) – darum kommt diesmal keine Abfrage." "$BH_GELB"
        else
            __bh_hinweis "$t" "Admin-Rechte nötig. Gleich fragt sudo nach DEINEM Anmelde-Passwort. Beim Tippen sieht man keine Zeichen – das ist normal. Danach Enter drücken." "$BH_GELB"
        fi
    fi
    if [[ $c =~ [[:space:]]passwd[[:space:]] ]]; then
        __bh_hinweis "$t" "Erst wird das aktuelle Passwort abgefragt, dann zweimal das neue. Beim Tippen sieht man nichts." "$BH_GELB"
    fi
    if [[ $c =~ [[:space:]](adduser|useradd)[[:space:]] ]]; then
        __bh_hinweis "$t" "Danach wird zweimal das Passwort für den NEUEN Benutzer abgefragt, dann ein paar Angaben (Name usw. – Enter überspringt)." "$BH_GELB"
    fi
    if [[ $c =~ [[:space:]](ssh|scp|ssh-copy-id|rsync)[[:space:]].*@ ]]; then
        __bh_hinweis "$t" "Beim ersten Verbinden fragt ssh, ob du dem Rechner vertraust – mit yes bestätigen. Danach kommt das Passwort des Benutzers auf dem ANDEREN Rechner (unsichtbar beim Tippen)." "$BH_GELB"
    fi
    if [[ $c =~ [[:space:]]ssh-keygen[[:space:]] ]]; then
        __bh_hinweis "$t" "Fragt nach dem Speicherort (Enter = Vorschlag übernehmen) und nach einer Passphrase zum Schützen des Schlüssels (Enter = keine)." "$BH_GELB"
    fi
    if [[ $c =~ nmcli.*--ask ]]; then
        __bh_hinweis "$t" "Gleich wird das WLAN-Passwort abgefragt." "$BH_GELB"
    fi
    if [[ $c =~ show-password ]]; then
        __bh_hinweis "Achtung:" "Das WLAN-Passwort wird gleich gut lesbar angezeigt – auf Zuschauer achten." "$BH_GELB"
    fi
    if [[ $c =~ [[:space:]](pkexec|udisksctl)[[:space:]] ]] || [[ $c =~ flatpak[[:space:]]+(update|install|uninstall) ]]; then
        __bh_hinweis "$t" "Eventuell öffnet sich ein Fenster, das nach deinem Passwort fragt." "$BH_GELB"
    fi
    if [[ $c =~ git[[:space:]]+(push|pull|clone) ]]; then
        __bh_hinweis "Anmeldung:" "Falls GitHub fragt: Benutzername eingeben und als Passwort einen Token (nicht das normale Passwort)." "$BH_GELB"
    fi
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
        __bh_hinweis "⚠ ACHTUNG:" "$BH_WARNUNG" "$BH_ROT"
        read -r -n 1 -p "  Wirklich ausführen? [j = ja / N = nein] " a; echo
        [[ $a == [jJyY] ]] || { echo "  Nicht ausgeführt."; return 1; }
    fi
    __bh_passwort_hinweise "$cmd"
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
    local treffer_art="" c d m
    while IFS=$'\037' read -r m c d; do treffer_art=$m; e_cmd+=("$c"); e_desc+=("$d"); done < <(
        BH_W="$wort" BH_F1="$BH_BEFEHLE" BH_F2="$BH_EIGENE" BH_F3="$BH_STATS" \
        awk '
        function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
        # Kleinschreibung + Umlaute vereinheitlichen: „Löschen“ = „loeschen“
        function norm(s) {
            s = tolower(s)
            gsub(/ä|Ä/, "ae", s); gsub(/ö|Ö/, "oe", s); gsub(/ü|Ü/, "ue", s); gsub(/ß/, "ss", s)
            return s
        }
        # Wortstamm: „netzwerke“ -> „netzwerk“, „ordnern“ -> „ordner“
        function stamm(s) {
            if (length(s) >= 6 && s ~ /(en|er|es|em)$/) return substr(s, 1, length(s) - 2)
            if (length(s) >= 5 && s ~ /[ens]$/)        return substr(s, 1, length(s) - 1)
            return s
        }
        function wortanfang(text, wort) { return index(" " text, " " wort) || index("," text, "," wort) || index(", " text, ", " wort) }
        function punkte(c, d, k, x,   erstes) {
            erstes = c; sub(/ .*/, "", erstes)
            if (erstes == x)            return 8      # genau der Befehl, z. B. „ls“
            if (wortanfang(c, x))       return 5
            if (wortanfang(k, x))       return 4
            if (length(x) > 3 && index(c, x)) return 3
            if (wortanfang(d, x))       return 3
            if (length(x) <= 3)         return 0      # kurze Wörter nur am Wortanfang („ls“ nicht in „als“)
            if (index(k, x))            return 2
            if (index(d, x))            return 1
            return 0
        }
        function bewerten(c, d, k,   i, t, cl, dl, kl) {
            cl = norm(c); dl = norm(d); kl = norm(k); summe = 0; anzahl = 0
            for (i = 1; i <= nw; i++) {
                t = punkte(cl, dl, kl, w[i])
                if (t == 0 && st[i] != w[i]) { t = punkte(cl, dl, kl, st[i]); if (t > 1) t-- }
                if (t > 0) { anzahl++; summe += t }
            }
        }
        BEGIN {
            FS = "\n"; nw = split(norm(ENVIRON["BH_W"]), w, /[ \t]+/)
            for (i = 1; i <= nw; i++) st[i] = stamm(w[i])
            f1 = ENVIRON["BH_F1"]; f2 = ENVIRON["BH_F2"]; f3 = ENVIRON["BH_F3"]
        }
        FILENAME == f1 || FILENAME == f2 {
            if ($0 ~ /^[ \t]*#/ || $0 ~ /^[ \t]*$/) next
            k = split($0, p, / ## /); c = trim(p[1]); d = (k >= 2) ? trim(p[2]) : ""; kw = (k >= 3) ? trim(p[3]) : ""
            if (c == "" || (c in da)) next
            da[c] = 1; bewerten(c, d, kw)
            if (anzahl > 0) print anzahl "\t" summe "\t" (++nr) "\t" c "\t" d
            next
        }
        FILENAME == f3 {
            t = index($0, "\t"); c = substr($0, t + 1)
            if (c == "" || (c in da)) next
            da[c] = 1; bewerten(c, "", "")
            if (anzahl > 0) print anzahl "\t" summe "\t" (++nr + 100000) "\t" c "\t" "(aus deinem Verlauf)"
        }' "$BH_BEFEHLE" "$BH_EIGENE" "$BH_STATS" 2>/dev/null \
        | sort -t $'\t' -k1,1nr -k2,2nr -k3,3n \
        | awk -F '\t' -v nw="$(wc -w <<< "$wort")" 'NR == 1 { beste = $1 } $1 == beste && n < 25 { n++; print (($1 < nw) ? "teil" : "voll") "\037" $4 "\037" $5 }'
    )

    if (( ${#e_cmd[@]} == 0 )); then
        echo "  Nichts gefunden für „$wort“."
        echo "  Tipp: ein anderes Wort probieren oder mit F8 die Befehle nach Themen durchblättern."
        return 1
    fi
    __bh_spalte "${e_cmd[@]}"
    printf '\n  %sSuche: %s%s  ·  %d Treffer\n\n' "$BH_FETT" "$wort" "$BH_RESET" "${#e_cmd[@]}"
    [[ $treffer_art == teil ]] && printf '  %s(Nicht alle Wörter gefunden – hier die besten Teiltreffer.)%s\n\n' "$BH_GRAU" "$BH_RESET"
    for (( i = 0; i < ${#e_cmd[@]}; i++ )); do
        __bh_listenzeile $(( i + 1 )) "${e_cmd[i]}" "${e_desc[i]}"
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
    echo "  ${BH_GRUEN}Gespeichert.${BH_RESET} Du findest ihn jetzt mit F3 (Suche) und F5 (Liste)."
    echo "  Tipp: Platzhalter wie <Ordner> oder <Ziel:google.de> werden beim Ausführen abgefragt."
}

# ---- F5: Eigene Befehle verwalten (ohne Editor) ---------------------------------------
__bh_eigene_lesen() {   # -> Arrays BH_E_NR (Zeilennummer), BH_E_CMD, BH_E_DESC, BH_E_KW
    BH_E_NR=() BH_E_CMD=() BH_E_DESC=() BH_E_KW=()
    local nr c d k
    while IFS=$'\037' read -r nr c d k; do
        BH_E_NR+=("$nr"); BH_E_CMD+=("$c"); BH_E_DESC+=("$d"); BH_E_KW+=("$k")
    done < <(awk '
        function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
        /^[ \t]*#/ || /^[ \t]*$/ { next }
        { n = split($0, p, / ## /); print NR "\037" trim(p[1]) "\037" ((n >= 2) ? trim(p[2]) : "") "\037" ((n >= 3) ? trim(p[3]) : "") }
    ' "$BH_EIGENE" 2>/dev/null)
}

__bh_zeile_ersetzen() {   # $1 = Zeilennummer, $2 = neuer Inhalt (leer = Zeile löschen)
    local tmp="$BH_EIGENE.tmp.$$"
    BH_Z="$1" BH_NEU="$2" awk 'BEGIN { z = ENVIRON["BH_Z"] + 0; neu = ENVIRON["BH_NEU"] }
        NR == z { if (neu != "") print neu; next } { print }' "$BH_EIGENE" > "$tmp" && mv -f "$tmp" "$BH_EIGENE"
}

liste() {
    local wahl i cw taste c d k
    while :; do
        __bh_eigene_lesen
        printf '\n  %sMEINE EIGENEN BEFEHLE%s\n\n' "$BH_FETT" "$BH_RESET"
        if (( ${#BH_E_CMD[@]} == 0 )); then
            echo "  Du hast noch keine eigenen Befehle."
            echo
            read -r -n 1 -p "  n = jetzt einen hinzufügen · Enter = zurück  " taste; echo
            [[ $taste == [nN] ]] && neu
            return 0
        fi
        __bh_spalte "${BH_E_CMD[@]}"
        for (( i = 0; i < ${#BH_E_CMD[@]}; i++ )); do
            __bh_listenzeile $(( i + 1 )) "${BH_E_CMD[i]}" "${BH_E_DESC[i]}"
        done
        echo
        printf '  %sZahl%s = ausführen · %sb%s+Zahl = bearbeiten (z. B. b2) · %sl%s+Zahl = löschen (z. B. l2)\n' \
            "$BH_GELB" "$BH_RESET" "$BH_GELB" "$BH_RESET" "$BH_GELB" "$BH_RESET"
        printf '  %sn%s = neuer Befehl · %se%s = im Editor öffnen · %sEnter%s = zurück\n' \
            "$BH_GELB" "$BH_RESET" "$BH_GELB" "$BH_RESET" "$BH_GELB" "$BH_RESET"
        read -r -p "  › " wahl
        wahl=${wahl// /}
        local aktion=a
        case $wahl in
            "")    return 0 ;;
            n|N)   neu; continue ;;
            e|E)   __bh_editor; continue ;;
            [bB][0-9]*) aktion=b; wahl=${wahl:1} ;;
            [lL][0-9]*) aktion=l; wahl=${wahl:1} ;;
        esac
        if [[ ! $wahl =~ ^[0-9]+$ ]] || (( wahl < 1 || wahl > ${#BH_E_CMD[@]} )); then
            echo "  Ungültige Eingabe."; continue
        fi
        i=$(( wahl - 1 ))
        case $aktion in
            a)
                __bh_ausfuehren "${BH_E_CMD[i]}"; return ;;
            b)
                printf '\n  %sBearbeiten:%s Text ändern und Enter drücken (Pfeiltasten zum Bewegen)\n' "$BH_FETT" "$BH_RESET"
                read -e -r -p "  Befehl: "        -i "${BH_E_CMD[i]}"  c || continue
                [[ -z $c ]] && { echo "  Leer gelassen – nichts geändert."; continue; }
                read -e -r -p "  Was macht er? "  -i "${BH_E_DESC[i]}" d
                read -e -r -p "  Suchwörter: "    -i "${BH_E_KW[i]}"   k
                __bh_zeile_ersetzen "${BH_E_NR[i]}" "$c ## $d ## $k"
                echo "  ${BH_GRUEN}Geändert.${BH_RESET}" ;;
            l)
                read -r -n 1 -p "  „${BH_E_CMD[i]}“ wirklich aus deiner Liste löschen? [j/N] " taste; echo
                if [[ $taste == [jJyY] ]]; then
                    __bh_zeile_ersetzen "${BH_E_NR[i]}" ""
                    echo "  ${BH_GRUEN}Gelöscht.${BH_RESET}"
                fi ;;
        esac
    done
}

__bh_editor() {   # Für Profis: Datei direkt im Editor öffnen
    local ed=${VISUAL:-${EDITOR:-nano}}
    command -v "${ed%% *}" >/dev/null 2>&1 || ed=nano
    if [[ ${ed%% *} == nano ]]; then
        printf '\n  %snano:%s  Speichern = %sStrg+O%s, dann Enter  ·  Beenden = %sStrg+X%s\n' \
            "$BH_FETT" "$BH_RESET" "$BH_GELB" "$BH_RESET" "$BH_GELB" "$BH_RESET"
        read -r -n 1 -s -p "  Weiter mit einer beliebigen Taste …"; echo
    fi
    $ed "$BH_EIGENE"
}

# ---- Paketverwaltung erkennen ---------------------------------------------------
__bh_paketverwaltung() {
    if   command -v apt-get >/dev/null 2>&1; then REPLY=apt
    elif command -v dnf     >/dev/null 2>&1; then REPLY=dnf
    elif command -v pacman  >/dev/null 2>&1; then REPLY=pacman
    elif command -v zypper  >/dev/null 2>&1; then REPLY=zypper
    else REPLY=""; fi
}

# Auswahlliste anzeigen: Arrays BH_M_TXT (Text) und BH_M_CMD (Befehl), Titel $1
# Gibt die gewählte Nummer in REPLY zurück (leer = abgebrochen)
__bh_menue() {   # $1 = Titel, $2 = kompakt (Befehl + Erklärung in einer Zeile)
    local titel=$1 i j nr
    printf '\n  %s%s%s\n\n' "$BH_FETT" "$titel" "$BH_RESET"
    [[ $2 == kompakt ]] && __bh_spalte "${BH_M_CMD[@]}"
    __bh_groesse
    for (( i = 0; i < ${#BH_M_TXT[@]}; i++ )); do
        if [[ $2 == kompakt ]]; then
            __bh_listenzeile $(( i + 1 )) "${BH_M_CMD[i]}" "${BH_M_TXT[i]}"
        else
            if [[ ${BH_M_TXT[i]} == *$'\e'* ]]; then      # farbiger Text: nicht umbrechen
                printf '  %s%2d%s  %s\n' "$BH_GELB" $(( i + 1 )) "$BH_RESET" "${BH_M_TXT[i]}"
            else
                __bh_umbrechen "${BH_M_TXT[i]}" $(( ${BH_C:-80} - 7 ))
                printf '  %s%2d%s  %s\n' "$BH_GELB" $(( i + 1 )) "$BH_RESET" "${BH_ZEILEN[0]}"
                for (( j = 1; j < ${#BH_ZEILEN[@]}; j++ )); do printf '      %s\n' "${BH_ZEILEN[j]}"; done
            fi
            [[ -n ${BH_M_CMD[i]} ]] && __bh_absatz 6 "${BH_M_CMD[i]}" "$BH_GRAU"
        fi
    done
    echo
    read -r -p "  Nummer wählen (Enter = abbrechen): " nr
    REPLY=""
    [[ -z $nr ]] && return 1
    if [[ ! $nr =~ ^[0-9]+$ ]] || (( nr < 1 || nr > ${#BH_M_TXT[@]} )); then
        echo "  Ungültige Nummer."; return 1
    fi
    REPLY=$nr
}

# ---- F6: Update-Menü -------------------------------------------------------------
aktualisieren() {
    local pm extra=""
    __bh_paketverwaltung; pm=$REPLY
    command -v flatpak >/dev/null 2>&1 && extra+=" && flatpak update -y"
    command -v snap    >/dev/null 2>&1 && extra+=" && sudo snap refresh"
    BH_M_TXT=() BH_M_CMD=()
    case $pm in
        apt)
            BH_M_TXT+=("Nur nachsehen: Paketliste aktualisieren");               BH_M_CMD+=("sudo apt update")
            BH_M_TXT+=("Verfügbare Updates anzeigen");                            BH_M_CMD+=("apt list --upgradable")
            BH_M_TXT+=("Alles aktualisieren – mit Nachfrage");                    BH_M_CMD+=("sudo apt update && sudo apt upgrade")
            BH_M_TXT+=("Alles aktualisieren – ohne Nachfrage (-y)");              BH_M_CMD+=("sudo apt update && sudo apt upgrade -y")
            [[ -n $extra ]] && { BH_M_TXT+=("Komplett inkl. Flatpak/Snap – ohne Nachfrage"); BH_M_CMD+=("sudo apt update && sudo apt upgrade -y$extra"); }
            BH_M_TXT+=("Großes System-Upgrade (full-upgrade) – mit Nachfrage");   BH_M_CMD+=("sudo apt update && sudo apt full-upgrade")
            BH_M_TXT+=("Aufräumen: nicht mehr benötigte Pakete & Downloads");     BH_M_CMD+=("sudo apt autoremove && sudo apt autoclean")
            BH_M_TXT+=("Reparieren: abgebrochene Installation fortsetzen");       BH_M_CMD+=("sudo dpkg --configure -a && sudo apt --fix-broken install")
            ;;
        dnf)
            BH_M_TXT+=("Verfügbare Updates anzeigen");                            BH_M_CMD+=("dnf check-update")
            BH_M_TXT+=("Alles aktualisieren – mit Nachfrage");                    BH_M_CMD+=("sudo dnf upgrade")
            BH_M_TXT+=("Alles aktualisieren – ohne Nachfrage (-y)");              BH_M_CMD+=("sudo dnf upgrade -y")
            [[ -n $extra ]] && { BH_M_TXT+=("Komplett inkl. Flatpak/Snap – ohne Nachfrage"); BH_M_CMD+=("sudo dnf upgrade -y$extra"); }
            BH_M_TXT+=("Aufräumen: nicht mehr benötigte Pakete");                 BH_M_CMD+=("sudo dnf autoremove")
            ;;
        pacman)
            BH_M_TXT+=("Alles aktualisieren – mit Nachfrage");                    BH_M_CMD+=("sudo pacman -Syu")
            BH_M_TXT+=("Alles aktualisieren – ohne Nachfrage (--noconfirm)");     BH_M_CMD+=("sudo pacman -Syu --noconfirm")
            [[ -n $extra ]] && { BH_M_TXT+=("Komplett inkl. Flatpak/Snap – ohne Nachfrage"); BH_M_CMD+=("sudo pacman -Syu --noconfirm$extra"); }
            BH_M_TXT+=("Verwaiste Pakete anzeigen");                              BH_M_CMD+=("pacman -Qdt")
            ;;
        zypper)
            BH_M_TXT+=("Verfügbare Updates anzeigen");                            BH_M_CMD+=("sudo zypper refresh && zypper list-updates")
            BH_M_TXT+=("Alles aktualisieren – mit Nachfrage");                    BH_M_CMD+=("sudo zypper update")
            BH_M_TXT+=("Alles aktualisieren – ohne Nachfrage (-n)");              BH_M_CMD+=("sudo zypper -n update")
            [[ -n $extra ]] && { BH_M_TXT+=("Komplett inkl. Flatpak/Snap – ohne Nachfrage"); BH_M_CMD+=("sudo zypper -n update$extra"); }
            ;;
        *)
            [[ -n $extra ]] || { echo "  Keine bekannte Paketverwaltung gefunden (apt, dnf, pacman, zypper)."; return 1; }
            BH_M_TXT+=("Flatpak/Snap aktualisieren");                             BH_M_CMD+=("${extra# && }")
            ;;
    esac
    __bh_menue "UPDATES  ·  Programme und System aktualisieren" || return 0
    __bh_ausfuehren "${BH_M_CMD[REPLY - 1]}"
}

# ---- F7: Schnelltest -------------------------------------------------------------
__bh_testzeile() {   # $1 = Zeichen, $2 = Farbe, $3 = Bereich, $4 = Text (bricht in seiner Spalte um)
    local i
    __bh_groesse
    __bh_pad "$3" 16
    __bh_umbrechen "$4" $(( ${BH_C:-80} - 22 - 1 ))
    printf '  %s%s%s  %s %s\n' "$2" "$1" "$BH_RESET" "$REPLY" "${BH_ZEILEN[0]}"
    for (( i = 1; i < ${#BH_ZEILEN[@]}; i++ )); do printf '%22s%s\n' '' "${BH_ZEILEN[i]}"; done
}
__bh_ok()      { __bh_testzeile "✔" "$BH_GRUEN" "$1" "$2"; }
__bh_warn()    { __bh_testzeile "⚠" "$BH_GELB"  "$1" "$2"; BH_HINWEISE=$(( BH_HINWEISE + 1 )); }
__bh_info()    { __bh_testzeile "·" "$BH_GRAU"  "$1" "$2"; }

schnelltest() {
    BH_HINWEISE=0
    printf '\n  %sSCHNELLTEST%s  ·  Wie geht es dem Rechner?\n\n' "$BH_FETT" "$BH_RESET"

    # Festplatte (Systempartition)
    local belegt frei
    local frei_einheit
    read -r belegt frei frei_einheit < <(df -hP / 2>/dev/null | awk 'NR == 2 { gsub("%", "", $5); sub(/[KMGT]$/, " &B", $4); print $5, $4 }')
    frei="$frei${frei_einheit:+ $frei_einheit}"
    if [[ $belegt =~ ^[0-9]+$ ]]; then
        if   (( belegt >= 95 )); then __bh_warn "Festplatte" "fast voll: ${belegt} % belegt, nur noch ${frei} frei – F6 → Aufräumen"
        elif (( belegt >= 85 )); then __bh_warn "Festplatte" "${belegt} % belegt, noch ${frei} frei – bald aufräumen"
        else __bh_ok "Festplatte" "${belegt} % belegt, noch ${frei} frei"; fi
    fi

    # Arbeitsspeicher
    local gesamt verfuegbar
    read -r gesamt verfuegbar < <(awk '/^MemTotal:/ { t = $2 } /^MemAvailable:/ { a = $2 } END { print t + 0, a + 0 }' /proc/meminfo 2>/dev/null)
    if (( gesamt > 0 )); then
        local proz=$(( verfuegbar * 100 / gesamt )) frei_gb
        frei_gb=$(awk -v a="$verfuegbar" 'BEGIN { printf "%.1f", a / 1048576 }')
        if (( proz < 10 )); then __bh_warn "Arbeitsspeicher" "knapp: nur ${frei_gb} GB frei (${proz} %)"
        else __bh_ok "Arbeitsspeicher" "${frei_gb} GB frei (${proz} %)"; fi
    fi

    # Prozessor-Last
    local last kerne
    last=$(cut -d' ' -f1 /proc/loadavg 2>/dev/null); kerne=$(nproc 2>/dev/null || echo 1)
    if [[ -n $last ]]; then
        if awk -v l="$last" -v k="$kerne" 'BEGIN { exit !(l > k * 1.5) }'; then
            __bh_warn "Prozessor" "stark ausgelastet (Last ${last} bei ${kerne} Kernen) – F3 → „prozesse“"
        else __bh_ok "Prozessor" "Last ${last} bei ${kerne} Kernen"; fi
    fi

    # Temperatur
    local t maxt=0 z
    for z in /sys/class/thermal/thermal_zone*/temp; do
        [[ -r $z ]] || continue
        read -r t < "$z" 2>/dev/null || continue
        [[ $t =~ ^[0-9]+$ ]] && (( t > maxt )) && maxt=$t
    done
    if (( maxt > 0 )); then
        maxt=$(( maxt / 1000 ))
        if   (( maxt >= 90 )); then __bh_warn "Temperatur" "${maxt} °C – sehr heiß! Lüfter und Staub prüfen"
        elif (( maxt >= 75 )); then __bh_warn "Temperatur" "${maxt} °C – recht warm"
        else __bh_ok "Temperatur" "${maxt} °C"; fi
    fi

    # Akku
    local akku
    for z in /sys/class/power_supply/BAT*/capacity; do
        [[ -r $z ]] || continue
        read -r akku < "$z"
        if (( akku < 15 )); then __bh_warn "Akku" "${akku} % – bitte aufladen"; else __bh_ok "Akku" "${akku} %"; fi
        break
    done

    # Internet (nur in diesem Test, nur wenn eingeschaltet)
    if (( BH_TEST_INTERNET )); then
        if ping -c 1 -W 2 9.9.9.9 >/dev/null 2>&1; then
            if getent hosts debian.org >/dev/null 2>&1; then __bh_ok "Internet" "verbunden, Namensauflösung (DNS) klappt"
            else __bh_warn "Internet" "verbunden, aber Namensauflösung (DNS) klappt nicht"; fi
        else
            __bh_warn "Internet" "keine Verbindung – WLAN/Kabel prüfen, F3 → „wlan“"
        fi
    fi

    # Updates (nur lokale Liste, kein Download)
    __bh_paketverwaltung
    if [[ $REPLY == apt ]]; then
        local anzahl alter=""
        anzahl=$(apt list --upgradable 2>/dev/null | grep -c 'upgradable\|aktualisierbar')
        if [[ -f /var/cache/apt/pkgcache.bin ]]; then
            alter=$(( ( $(date +%s) - $(stat -c %Y /var/cache/apt/pkgcache.bin) ) / 86400 ))
        fi
        if (( anzahl > 0 )); then __bh_warn "Updates" "${anzahl} Updates verfügbar – F6 drücken"
        elif [[ -n $alter ]] && (( alter > 7 )); then __bh_warn "Updates" "Paketliste ist ${alter} Tage alt – F6 → Nur nachsehen"
        else __bh_ok "Updates" "alles aktuell"; fi
    fi

    # Neustart nötig?
    [[ -f /var/run/reboot-required ]] && __bh_warn "Neustart" "nach Updates nötig – bei Gelegenheit neu starten"

    # Fehlgeschlagene Dienste
    if command -v systemctl >/dev/null 2>&1; then
        local fehler
        fehler=$(systemctl --failed --no-legend --plain 2>/dev/null | grep -c .)
        if (( fehler > 0 )); then __bh_warn "Dienste" "${fehler} Dienst(e) mit Fehler – F3 → „dienste fehler“"
        else __bh_ok "Dienste" "keine Fehler"; fi
    fi

    # Laufzeit
    local lz
    lz=$(uptime -p 2>/dev/null | sed -e 's/^up //' -e 's/weeks\?/Wo./; s/days\?/Tg./; s/hours\?/Std./; s/minutes\?/Min./g')
    [[ -n $lz ]] && __bh_info "Läuft seit" "$lz"

    echo
    if (( BH_HINWEISE == 0 )); then
        printf '  %sAlles in Ordnung.%s\n\n' "$BH_GRUEN" "$BH_RESET"
    else
        printf '  %s%d Hinweis(e)%s – siehe oben.\n\n' "$BH_GELB" "$BH_HINWEISE" "$BH_RESET"
    fi
}

# ---- F8: Befehle nach Themen ------------------------------------------------------
themen() {
    local -a t_name=() t_anz=()
    local n a
    while IFS=$'\037' read -r n a; do t_name+=("$n"); t_anz+=("$a"); done < <(
        BH_F1="$BH_BEFEHLE" BH_F2="$BH_EIGENE" awk '
        BEGIN { f1 = ENVIRON["BH_F1"]; f2 = ENVIRON["BH_F2"] }
        FILENAME == f1 && /^# --- / { s = $0; sub(/^# --- /, "", s); sub(/ -+[ \t]*$/, "", s); nt++; name[nt] = s; next }
        /^[ \t]*#/ || /^[ \t]*$/ { next }
        FILENAME == f1 && nt > 0 { anz[nt]++ ; next }
        FILENAME == f2 { eig++ }
        END {
            if (eig > 0) print "Meine eigenen Befehle\037" eig
            for (i = 1; i <= nt; i++) if (anz[i] > 0) print name[i] "\037" anz[i]
        }' "$BH_BEFEHLE" "$BH_EIGENE" 2>/dev/null
    )
    (( ${#t_name[@]} == 0 )) && { echo "  Keine Themen gefunden."; return 1; }

    BH_M_TXT=() BH_M_CMD=()
    local i
    for (( i = 0; i < ${#t_name[@]}; i++ )); do BH_M_TXT+=("${t_name[i]}  ${BH_GRAU}(${t_anz[i]})${BH_RESET}"); BH_M_CMD+=(""); done
    __bh_menue "THEMEN  ·  Befehle nach Bereichen" || return 0
    local thema=${t_name[REPLY - 1]}

    BH_M_TXT=() BH_M_CMD=()
    local c d
    while IFS=$'\037' read -r c d; do BH_M_CMD+=("$c"); BH_M_TXT+=("$d"); done < <(
        BH_T="$thema" BH_F1="$BH_BEFEHLE" BH_F2="$BH_EIGENE" awk '
        function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
        BEGIN { t = ENVIRON["BH_T"]; f1 = ENVIRON["BH_F1"]; f2 = ENVIRON["BH_F2"]; eigen = (t == "Meine eigenen Befehle") }
        FILENAME == f1 && /^# --- / { s = $0; sub(/^# --- /, "", s); sub(/ -+[ \t]*$/, "", s); aktiv = (s == t); next }
        /^[ \t]*#/ || /^[ \t]*$/ { next }
        (FILENAME == f1 && aktiv && !eigen) || (FILENAME == f2 && eigen) {
            k = split($0, p, / ## /); print trim(p[1]) "\037" ((k >= 2) ? trim(p[2]) : "")
        }' "$BH_BEFEHLE" "$BH_EIGENE" 2>/dev/null
    )
    __bh_menue "$thema" kompakt || return 0
    __bh_ausfuehren "${BH_M_CMD[REPLY - 1]}"
}

# ---- F10: Terminal beenden -----------------------------------------------------------
beenden() {
    local a
    read -r -n 1 -p "  Terminal wirklich schließen? [j = ja / N = nein] " a; echo
    [[ $a == [jJyY] ]] && builtin exit
    return 0
}

hilfe() {
    cat <<EOF

  ${BH_FETT}BEFEHLSHELFER ${BH_VERSION}${BH_RESET} – Schnellwahl für Terminal-Befehle

  ${BH_GELB}Zahl + Enter${BH_RESET}   Befehl aus der Top-Liste ausführen (z. B. 3 und Enter)
  ${BH_GELB}F1${BH_RESET}  hilfe          Diese Hilfe anzeigen
  ${BH_GELB}F2${BH_RESET}                 Befehlshelfer ein- und ausschalten
  ${BH_GELB}F3${BH_RESET}  suche          Befehle suchen (z. B. „wlan“, „festplatte“, „ls“)
  ${BH_GELB}F4${BH_RESET}  neu            Eigenen Befehl hinzufügen
  ${BH_GELB}F5${BH_RESET}  liste          Eigene Befehle ansehen, ausführen, ändern, löschen
  ${BH_GELB}F6${BH_RESET}  aktualisieren  Updates – mit oder ohne Nachfrage, Aufräumen
  ${BH_GELB}F7${BH_RESET}  schnelltest    Kurzer Check: Festplatte, Speicher, Internet, Updates …
  ${BH_GELB}F8${BH_RESET}  themen         Befehle nach Bereichen durchblättern
  ${BH_GELB}F10${BH_RESET} beenden        Terminal schließen

  Die Top-Liste lernt mit: Was du oft benutzt, rutscht nach oben.
  Gefährliche Befehle (z. B. rm, dd) werden vorher nachgefragt.

  Einstellungen:     ${BH_GRAU}$BH_CONF${BH_RESET}
  Eigene Befehle:    ${BH_GRAU}$BH_EIGENE${BH_RESET}

  Reagiert eine F-Taste nicht, benutzt sie das Terminal selbst
  (F1 = Terminal-Hilfe, F10 = Terminal-Menü). Dann das Wort eintippen
  oder das Kürzel in den Einstellungen des Terminals abschalten.
  Ein-/Ausschalten geht auch mit:  befehlshelfer an / befehlshelfer aus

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
    for k in '\e[17~';                do bind "\"$k\": \"\\C-a\\C-kaktualisieren\\C-m\"" 2>/dev/null; done
    for k in '\e[18~';                do bind "\"$k\": \"\\C-a\\C-kschnelltest\\C-m\"" 2>/dev/null; done
    for k in '\e[19~';                do bind "\"$k\": \"\\C-a\\C-kthemen\\C-m\"" 2>/dev/null; done
    for k in '\e[21~';                do bind "\"$k\": \"\\C-a\\C-kbeenden\\C-m\"" 2>/dev/null; done
}

# ---- Start --------------------------------------------------------------------
__bh_einrichten
__bh_tasten

# Interne Eingaben nicht im Verlauf speichern
HISTIGNORE="${HISTIGNORE:+$HISTIGNORE:}[1-9]:10:suche:suche *:hilfe:neu:liste:aktualisieren:schnelltest:themen:beenden:befehlshelfer*"

# In PROMPT_COMMAND einhängen (als letztes, damit die Leiste zuletzt gezeichnet wird)
__bh_pc=${PROMPT_COMMAND}
while [[ $__bh_pc == *[\;[:space:]] ]]; do __bh_pc=${__bh_pc%?}; done
PROMPT_COMMAND="${__bh_pc:+$__bh_pc; }__bh_prompt"
unset __bh_pc

trap '__bh_winch' WINCH

BH_AKTIV=0
(( BH_START_AN )) && BH_AKTIV=1
