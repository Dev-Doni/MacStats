#!/bin/zsh
# Baut MacStats und legt die fertige App in „Fertig“ ab.
set -e
cd "${0:A:h}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
xcodebuild -project MacStats.xcodeproj -target MacStats -configuration Release -quiet SYMROOT="$PWD/build" OBJROOT="$PWD/build/obj" build
mkdir -p Fertig
rm -rf Fertig/MacStats.app
# Ohne Finder-Zusatzdaten kopieren, sonst gilt die Signatur als beschädigt.
ditto --norsrc --noextattr build/Release/MacStats.app Fertig/MacStats.app
xattr -cr Fertig/MacStats.app
codesign --verify --deep --strict Fertig/MacStats.app
echo "Fertig: $PWD/Fertig/MacStats.app"
