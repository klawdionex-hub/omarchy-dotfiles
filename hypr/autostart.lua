-- Extra autostart processes.
-- o.launch_on_start("my-service")


-- Modo juego: apaga animaciones/difuminado/sombras mientras un juego tiene el foco
o.launch_on_start("modo-juego-auto")

-- WhatsApp y Discord escondidos (minimizados) para que siempre lleguen sus avisos
o.launch_on_start("apps-segundo-plano --esperar")
