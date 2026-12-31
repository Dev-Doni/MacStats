#!/bin/zsh
# Baut MacStats und legt die fertige App in „Fertig“ ab. Woanders hin geht es mit: zsh bauen.sh <Ordner>
set -e
cd "${0:A:h}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
ziel="${1:-Fertig}"
# Zwischendateien liegen außerhalb vom Projekt. Sonst lädt iCloud sie hoch, wenn das Projekt in „Dokumente“ liegt.
bau="${TMPDIR:-/tmp}/MacStats-Bau"
xcodebuild -project MacStats.xcodeproj -target MacStats -configuration Release -quiet SYMROOT="$bau" OBJROOT="$bau/obj" build
mkdir -p "$ziel"
rm -rf "$ziel/MacStats.app"
# Ohne Finder-Zusatzdaten kopieren, sonst gilt die Signatur als beschädigt.
ditto --norsrc --noextattr "$bau/Release/MacStats.app" "$ziel/MacStats.app"
xattr -cr "$ziel/MacStats.app"
codesign --verify --deep --strict "$ziel/MacStats.app"
echo "Fertig: ${ziel:A}/MacStats.app"
