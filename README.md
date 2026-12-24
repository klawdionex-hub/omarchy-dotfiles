# Mi escritorio Omarchy

Respaldo de mi escritorio [Omarchy](https://omarchy.org) (Hyprland + shell en Quickshell/QML), personalizado con ideas de [caelestia-dots/shell](https://github.com/caelestia-dots/shell): paneles de vidrio difuminado, sin bordes negros, en blanco y gris.

Se actualiza solo con `bin/respaldo-omarchy` cada vez que cambio algo.

## Qué hay

| Carpeta | Qué es | Va en |
|---|---|---|
| `hypr/` | Configuración de Hyprland: atajos, animaciones (cambio de escritorio tipo páginas), vidrio para las capas propias | `~/.config/hypr/` |
| `omarchy/shell.json` | Distribución de la barra y del dock, apps fijadas | `~/.config/omarchy/` |
| `omarchy/shell.toml` | Tarjetas de la barra de vidrio sin borde | `~/.config/omarchy/` |
| `omarchy/plugins/` | Plugins propios (abajo) | `~/.config/omarchy/plugins/` |
| `bin/` | Scripts del escritorio | `~/.local/bin/` |

### Plugins

- **kaycabel.bar**: la barra de arriba (clon de `omarchy.bar`):
  - Transparente; se vuelve de vidrio con el mouse encima.
  - Las tarjetas de Wi-Fi, audio, etc. salen unidas a la barra con curvas cóncavas (`Puente.qml`).
  - **Tablero** (`Tablero.qml`): iconitos invisibles junto a la fecha que abren un panel de vidrio con 4 pestañas (Tablero, Música, Rendimiento, Escritorios).
  - **Barra lateral** (`Lateral.qml`): invisible en la orilla izquierda; con el mouse aparece con la canción en vertical, las apps abiertas y los iconos de estado (bandeja, Bluetooth, volumen, Wi-Fi, batería…). Sus tarjetas salen pegadas a ella con curvas.
- **kaycabel.dock**: el dock de abajo, solo con apps fijadas.
- **kaycabel.indicators**: indicadores ocultos junto al reloj, aparecen en gris con el mouse.
- **kaycabel.sesion**: panel de sesión con el botón de encendido (cerrar sesión, apagar, suspender, reiniciar).
- **kaycabel.deslizadores**: volumen y brillo desde la orilla derecha.
- **kaycabel.marco**: marco negro con esquinas redondeadas (desactivado).

## Restaurar en otra máquina con Omarchy

```bash
git clone https://github.com/klawdionex-hub/omarchy-dotfiles.git
cd omarchy-dotfiles
cp -r hypr/* ~/.config/hypr/
cp omarchy/shell.json omarchy/shell.toml ~/.config/omarchy/
cp -r omarchy/plugins/* ~/.config/omarchy/plugins/
cp bin/* ~/.local/bin/
hyprctl reload && omarchy restart shell
```

Respalda tu configuración antes de copiar encima.

## Créditos

- Los widgets del escritorio, el menú de personalización, la DropShelf y el fondo animado (`omarchy/plugins/kaycabel.widgets`) toman ideas de [end4-pC](https://github.com/pctrade/end4-pC) de pctrade (GPL-3.0), basado en [illogical-impulse](https://github.com/end-4/dots-hyprland) de end-4. El visualizador sigue el estilo de [Caelestia](https://github.com/caelestia-dots/shell).
