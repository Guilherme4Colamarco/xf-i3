-- OXWM autostart: commands run once when oxwm starts.
-- Loaded by config.lua via require().

-- Commands to run once when OXWM starts
-- Uncomment and modify these examples, or add your own

-- Monitor: 1920x1080 a 165 Hz (rode `xrandr` para ver os nomes/modos)
oxwm.autostart("xrandr --output DP-0 --mode 1920x1080 --rate 165 --primary")
-- Configurações XFCE (tema GTK, DPI, fontes)
oxwm.autostart("xfsettingsd")
-- Compositor (usa ~/.config/picom/picom.conf)
oxwm.autostart("rice-picom")
-- Reaplica o último wallpaper e o tema gerado pelo iris
oxwm.autostart("iris-wall --restore")
-- Applet de rede
oxwm.autostart("nm-applet")
-- Agente polkit (janelas de senha de administrador)
oxwm.autostart("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
-- Thunar em segundo plano (automontagem de pendrives via thunar-volman)
oxwm.autostart("thunar --daemon")
-- Histórico da área de transferência
oxwm.autostart("xfce4-clipman")
-- Cafeína ligada por padrão (impede tela de apagar/bloquear)
oxwm.autostart("caffeine on")
