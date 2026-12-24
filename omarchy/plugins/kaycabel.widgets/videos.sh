#!/bin/bash
# Lista los fondos animados (videos y GIF) y crea una miniatura de cada uno
# la primera vez (ffmpeg, 320 px). Salida: ruta|miniatura por línea.
mini="$HOME/.cache/kaycabel-widgets/miniaturas"
mkdir -p "$mini"
find "$HOME/Videos/Fondos" "$HOME/Pictures/Fondos" -type f \
  \( -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' -o -iname '*.m4v' -o -iname '*.gif' \) \
  -not -path '*/intros/*' 2>/dev/null | head -60 | while IFS= read -r f; do
  m="$mini/$(printf '%s' "$f" | md5sum | cut -c1-16).jpg"
  if [ ! -s "$m" ]; then
    nice -n 15 ffmpeg -nostdin -loglevel error -ss 1 -i "$f" -frames:v 1 -vf "scale=320:-2" -y "$m" 2>/dev/null \
      || nice -n 15 ffmpeg -nostdin -loglevel error -i "$f" -frames:v 1 -vf "scale=320:-2" -y "$m" 2>/dev/null
  fi
  printf '%s|%s\n' "$f" "$m"
done
