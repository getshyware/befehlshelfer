#!/usr/bin/env bash
# Baut befehlshelfer_<version>_all.deb und befehlshelfer-<version>.tar.gz in dist/
set -euo pipefail
cd "$(dirname "$0")/.."
V=$(grep -m1 '^BH_VERSION=' befehlshelfer.sh | cut -d'"' -f2)
OUT=dist; rm -rf "$OUT"; mkdir -p "$OUT"

# tar.gz
T=$(mktemp -d); mkdir "$T/befehlshelfer"
cp befehlshelfer.sh befehle.txt install.sh deinstallieren.sh README.md LICENSE "$T/befehlshelfer/"
chmod 755 "$T/befehlshelfer/"{install.sh,deinstallieren.sh}
tar -C "$T" --owner=0 --group=0 -czf "$OUT/befehlshelfer-$V.tar.gz" befehlshelfer

# .deb
B="$T/deb"; mkdir -p "$B/DEBIAN" "$B/usr/share/befehlshelfer" "$B/usr/share/doc/befehlshelfer"
cp befehlshelfer.sh befehle.txt "$B/usr/share/befehlshelfer/"
cp README.md packaging/debian/copyright "$B/usr/share/doc/befehlshelfer/"
printf 'befehlshelfer (%s) stable; urgency=low\n\n  * Version %s.\n\n -- Dirk Jarosch <noreply@getshyware.com>  %s\n' "$V" "$V" "$(date -R)" \
  | gzip -9n > "$B/usr/share/doc/befehlshelfer/changelog.gz"
cp packaging/debian/postinst packaging/debian/postrm "$B/DEBIAN/"
cat > "$B/DEBIAN/control" <<CTRL
Package: befehlshelfer
Version: $V
Section: utils
Priority: optional
Architecture: all
Depends: bash (>= 4.3)
Installed-Size: $(du -sk "$B/usr" | cut -f1)
Maintainer: Dirk Jarosch (Shyware) <noreply@getshyware.com>
Homepage: https://getshyware.com/befehlshelfer/
Description: Schnellwahl für Terminal-Befehle – für Linux-Einsteiger
 Der Befehlshelfer zeigt unten im Terminal eine feste F-Tasten-Leiste im
 Stil des Norton Commander und die 10 meistgenutzten Befehle. Zahl tippen
 und Enter drücken führt den Befehl aus. Mit F3 lassen sich über 100
 Befehle auf Deutsch durchsuchen. Gefährliche Befehle werden vorher
 nachgefragt.
CTRL
find "$B" -type d -exec chmod 755 {} +; find "$B/usr" -type f -exec chmod 644 {} +
chmod 755 "$B/DEBIAN/postinst" "$B/DEBIAN/postrm"
dpkg-deb --root-owner-group -Zxz --build "$B" "$OUT/befehlshelfer_${V}_all.deb" >/dev/null
rm -rf "$T"
( cd "$OUT" && sha256sum * > SHA256SUMS )
ls -l "$OUT"
