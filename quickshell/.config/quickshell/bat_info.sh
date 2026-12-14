#!/bin/sh
upower -i $(upower -e | grep -i bat | head -n1) 2>/dev/null | awk -F: '/percentage/{gsub(/[% ]/,"",$2); p=$2} /state/{gsub(/^[ ]+/,"",$2); s=$2} /time to empty|time to full/{gsub(/^[ ]+/,"",$2); t=$2} /energy-rate/{gsub(/^[ ]+/,"",$2); w=$2} END{print p"|"s"|"t"|"w}'
