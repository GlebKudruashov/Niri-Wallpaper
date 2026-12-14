#!/bin/sh
powered=$(bluetoothctl show | grep -q "Powered: yes" && echo "1" || echo "0")
echo "POWER|$powered"
[ "$powered" = "0" ] && exit 0

timeout 4s bluetoothctl --timeout 4 scan on >/dev/null 2>&1 &
sleep 1.2

bluetoothctl devices | sed -r "s/\[[0-9;]*[mK]//g" | while read -r _ mac name; do
    [ -z "$mac" ] && continue
    [ -z "$name" ] && name="$mac"
    echo "$name" | grep -Eq "^([0-9A-Fa-f]{2}-){5}[0-9A-Fa-f]{2}$" && continue
    # Скрываем умные весы из списка ноутбука
    echo "$name" | grep -Eiq "Scale|Mi_Scale" && continue

    info=$(bluetoothctl info "$mac" 2>/dev/null)
    conn=$(echo "$info" | grep -q "Connected: yes" && echo "1" || echo "0")
    paired=$(echo "$info" | grep -Eq "Paired: yes|Trusted: yes" && echo "1" || echo "0")

    bat=$(echo "$info" | awk -F"[()]" "/Battery Percentage:/ {print \$2; exit}")
    dev_icon=$(echo "$info" | awk "/Icon:/ {print \$2; exit}")

    case "$dev_icon:$name" in
        *Watch*|*watch*|*Band*|*band*) icon_char="⌚" ;;
        *headset*|*headphone*|*Ear*|*Buds*|*Pods*) icon_char="🎧" ;;
        *speaker*|*audio*) icon_char="🔊" ;;
        *mouse*) icon_char="🖱" ;;
        *keyboard*) icon_char="⌨" ;;
        *gaming*|*joypad*) icon_char="🎮" ;;
        *phone*|*Infinix*|*iPhone*|*Galaxy*|*Redmi*|*Pixel*) icon_char="📱" ;;
        *) icon_char="📶" ;;
    esac

    echo "DEV|$mac|$name|$conn|$paired|$bat|$icon_char"
done | head -n 10
