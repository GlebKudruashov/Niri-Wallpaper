#!/bin/sh
nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan auto 2>/dev/null | awk -F: '$2 != "" && !seen[$2]++ {print $1"|"$2"|"$3"|"$4}' | head -n 8
