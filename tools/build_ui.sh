#!/bin/sh
# ui/index.html -> gzip -> fan_controller/ui_asset.h
# Erzeugt mit GNU-gzip (wie die CI); -n laesst Name und Zeitstempel weg, damit die Datei
# bei jedem Lauf byte-gleich entsteht.
set -e
cd "$(dirname "$0")/.."
GZ="$(mktemp)"
trap 'rm -f "$GZ"' EXIT
gzip -9 -n -c ui/index.html > "$GZ"
{
  echo "// GENERIERT von tools/build_ui.sh - nicht von Hand editieren"
  echo "#pragma once"
  echo "#include <pgmspace.h>"
  echo "static const uint8_t UI_ASSET[] PROGMEM = {"
  xxd -i < "$GZ"
  echo "};"
  echo "static const unsigned int UI_ASSET_LEN = sizeof(UI_ASSET);"
} > fan_controller/ui_asset.h
echo "ui_asset.h erzeugt: $(wc -c < "$GZ") Bytes gzip"
