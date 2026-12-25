-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable only the preinstalled app/webapp bindings, set this in the same
-- place in ~/.config/hypr/hyprland.lua:
--   omarchy_preinstalled_bindings = false

-- Add a new binding. xdg-terminal-exec opens the default terminal.
-- o.bind("SUPER + SHIFT + R", "SSH", "xdg-terminal-exec -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- Dictado: al soltar Alt derecho se transcribe y se pulsa Enter solo
-- (~/.local/bin/dictado-enviar). Alt + Espacio sigue igual, sin envío automático.
-- Para volver al comportamiento original, borra este bloque.
if o.dictation_installed and o.dictation_installed() then
  local hold = { ignore_mods = true }
  local keys = { "ALT + Alt_R" }
  if require("default.hypr.keyboard").altgr() then
    hold.long_press, hold.non_consuming = true, true
    table.insert(keys, "ISO_Level3_Shift")
  end
  local send = os.getenv("HOME") .. "/.local/bin/dictado-enviar"
  for _, key in ipairs(keys) do
    hl.unbind(key)
    o.bind_hold(key, "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation and send (push-to-talk)", send, hold)
  end
end

-- F12: abre Claude Code o, si ya hay una ventana abierta, la trae al frente.
o.bind("F12", "Claude", "omarchy-launch-or-focus 'org\\.omarchy\\.claude' 'uwsm-app -- omarchy-agent --agent claude --app-id=org.omarchy.claude'")

-- Voz de Claude (Piper, ~/.local/bin/claude-voz)
o.bind("SUPER + ALT + M", "Callar a Claude", os.getenv("HOME") .. "/.local/bin/claude-voz callar")
o.bind("SUPER + ALT + V", "Activar o desactivar la voz de Claude", os.getenv("HOME") .. "/.local/bin/claude-voz alternar")

-- Super + Control + flechas: escritorio anterior/siguiente (con la transición de páginas).
-- Reemplaza "Move grouped window focus left/right" de Omarchy. Para volver, borra este bloque.
o.rebind("SUPER + CTRL + LEFT", "Escritorio anterior", hl.dsp.focus({ workspace = "r-1" }))
o.rebind("SUPER + CTRL + RIGHT", "Escritorio siguiente", hl.dsp.focus({ workspace = "r+1" }))

-- Botón físico de encendido: panel de sesión estilo Caelestia (kaycabel.sesion).
-- Reemplaza el "Power menu" de Omarchy. Para volver, borra este bloque.
o.rebind("XF86PowerOff", "Panel de sesión", { panel = "kaycabel.sesion" })

-- Buscar en internet o calcular (caja del menú de Omarchy)
o.bind("SUPER + B", "Buscar o calcular", os.getenv("HOME") .. "/.local/bin/buscar-rapido")
