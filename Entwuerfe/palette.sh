#!/bin/zsh
# Zeichnet die Entwurfs-Palette, ohne die App zu verändern.
set -e
cd "${0:A:h}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
T=$(mktemp -d)
xcrun swiftc -parse-as-library -swift-version 5 -target arm64-apple-macosx26.0 -o "$T/palette" Entwuerfe.swift ../MacStats/Icons/Figure.swift ../MacStats/Icons/MetricFigures.swift ../MacStats/Messwerte/Metric.swift
"$T/palette" "$PWD/Icon-Palette.png"
rm -r "$T"
