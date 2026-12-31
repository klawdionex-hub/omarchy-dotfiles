#!/bin/bash
# Consumo de una app para el mini perfil: recibe direcciones de ventanas de
# Hyprland y escribe «MB CPU% PIDS…» (memoria y procesador del programa y sus
# procesos hijos; el procesador se mide durante medio segundo).
addrs=$(printf '%s\n' "$@" | jq -R . | jq -sc .)
raiz=$(hyprctl clients -j | jq -r --argjson a "$addrs" '.[] | select(.address as $x | $a | index($x)) | .pid' | sort -u)
[ -z "$raiz" ] && { echo "0 0"; exit 0; }
todos=$(ps -e -o pid=,ppid= | awk -v r="$(echo $raiz)" '
  { hijo[$2] = hijo[$2] " " $1 }
  END { n = split(r, cola, " "); for (i = 1; i <= n; i++) { p = cola[i]; if (visto[p]++) continue; print p; m = split(hijo[p], h, " "); for (j = 1; j <= m; j++) cola[++n] = h[j] } }')
ticks() { local t=0; for p in $todos; do [ -r /proc/$p/stat ] && t=$((t + $(awk '{print $14+$15}' /proc/$p/stat 2>/dev/null || echo 0))); done; echo $t; }
a=$(ticks); sleep 0.5; b=$(ticks)
hz=$(getconf CLK_TCK); nc=$(nproc)
kb=0; for p in $todos; do v=$(awk '/^Pss:/{print $2}' /proc/$p/smaps_rollup 2>/dev/null); kb=$((kb + ${v:-0})); done
cpu=$(( (b - a) * 100 * 2 / hz / nc ))
echo "$((kb / 1024)) $cpu $(echo $raiz)"
