# rice: XFCE + i3

CachyOS with **i3** handling window management and **XFCE** handling the rest: panel, tray, notifications, volume, power, screen lock, settings, and Thunar.
**iris** extracts colors from the wallpaper and themes everything.
Monitor DP-0 at 1920x1080 / 165 Hz, 1.3x scaling via DPI (125), Bibata 32 cursor.

Set up on 2026-11-18/19, after removing Ryoku and pleamar-wm.

## How this folder works

The actual files live here. In the usual locations (`~/.config/...`, `~/.local/bin/...`) there are **symlinks** pointing here. Editing `~/.config/i3/config` or `~/rice/config/i3/config` is the same thing.

XFCE configs are the exception: XFCE itself rewrites those files, so `xfce/` is a **copy**. After changing the panel, shortcuts, or settings through XFCE's GUI, run `bash ~/rice/salvar-xfce.sh`.

| Folder / file | What it does |
|---|---|
| `config/i3/config` | i3: vim keybindings, floating rules, dynamic workspaces, overview |
| `config/picom/picom.conf`, `picom-xfwm4.conf` | compositor: animations, blur, shadows, and rounded corners (separate rules for i3 and xfwm4) |
| `config/xfwm4/sxhkdrc` | app shortcuts used only in the `xfwm4` session (without touching i3) |
| `config/iris/templates/` | colors generated from the wallpaper: GTK 3/4, panel, notifications, i3, rofi, fish, btop, overview |
| `config/rofi/`, `config/kitty/`, `config/fish/`, `config/starship.toml`, `config/btop/`, `config/fastfetch/`, `config/nvim/`, `config/yazi/`, `config/cava/`, `config/qt6ct/` | daily-use apps |
| `config/environment.d/`, `config/wireplumber/`, `config/nix/` | session/locale variables, Bluetooth codecs (WirePlumber), and `nix.conf` |
| `config/gtk-3.0/gtk.css` | intentionally empty (any color here would lock the iris theme) |
| `config/autostart/` | what XFCE launches at login: picom, wallpaper, overview, dynamic workspaces, pager names, caffeine on by default |
| `bin/iris-wall` | changes the wallpaper and repaints everything live |
| `bin/rice-config` | edits shared appearance, Rofi matching, and native panel preferences |
| `bin/i3-ws`, `bin/i3-dynamic-ws` | GNOME/niri-style dynamic workspaces (always 1..9 in sequence) |
| `bin/brilho` | real monitor brightness via DDC/CI, with OSD and panel indicator |
| `bin/i3-desktop-mode` | toggles the current workspace between tiling and all-floating |
| `bin/i3-xfce-wsnames` | makes the panel pager display i3 workspace names |
| `bin/rice-wm`, `rice-session`, `rice-wm-switch`, `rice-picom` | switch between `i3` and `xfwm4` in the XFCE session (via LightDM or terminal) |
| `applications/` | "Wallpaper" in Settings opens the iris-wall picker |
| `xfce/` | copy of XFCE configs: panel, DPI/theme, monitor, i3 session, shortcuts, notifications, Thunar, default apps |
| `pacotes.txt`, `pacotes-aur.txt` | packages required by the rice |
| `instalar.sh`, `salvar-xfce.sh` | install the rice in place / update the XFCE copy |
| `links.txt` | source→destination table shared by `instalar.sh` and Home Manager |
| `hm-setup.sh`, `distros/` | Home Manager setup for Arch/Debian/Fedora/Void/Alpine (see `nix/README.md`) |
| `flake.nix`, `nix/` | NixOS port (flake with NixOS + Home Manager modules, packages, and example) |

## Keybindings (Super = Windows key)

| Key | Action |
|---|---|
| `Super+h j k l` | focus (arrow keys also work) |
| `Super+Shift+h j k l` | move window |
| `Super+Ctrl+h j k l` | resize; `Super+r` enters resize mode (hjkl, Shift = larger step) |
| `Super+v` / `Super+s` | next window to the right (`:vsplit`) / below (`:split`) |
| `Super+Shift+v` | toggle split direction |
| `Super+t` / `Super+g` | tabbed / stacked |
| `Super+f` | fullscreen |
| `Super+x` | toggle floating / tiling |
| `Super+space` | toggle focus between tiled and floating |
| `Super+a` / `Super+Shift+a` | focus parent / child |
| `Super+q` | close |
| `Super+Shift+w` / `Super+w` | "minimize" (scratchpad) / show |
| `Super+Alt+h j k l` (or arrows) | previous (h/k) / next (j/l) workspace; same as `Super+,` / `Super+.` |
| `Super+Shift+t` | desktop mode: entire workspace floats or returns to tiling |
| `Super+1..9` | workspace N (if it doesn't exist, opens a new one at the end) |
| `Super+Shift+1..9` | send window to workspace N |
| `Super+0` | "free" workspace 10, where everything floats |
| `Super+n` / `Super+Shift+n` | new empty workspace / move window to a new one |
| `Super+.` / `Super+,` | next / previous (on the last one, `Super+.` creates a new one) |
| `Super+Shift+.` / `Super+Shift+,` | move window to next / previous |
| `Super+Tab` / `Super+Shift+Tab` | workspaces overview / current workspace windows (hjkl, Enter, Esc) |
| `Super+Return` | terminal (kitty) |
| `Super+e` | Thunar |
| `Super+d` | Rofi application launcher (fuzzy by default) |
| `Super+Shift+d` | rofi command launcher |
| `Alt+Tab` | window list |
| `Ctrl+Esc` / `Alt+F1` | applications menu |
| `Super+Shift+b` | pick wallpaper (theme updates along with it) |
| `Super+Shift+v` | clipboard history (Clipman) |
| `Super+p` | displays |
| `Super+Ctrl+-` / `Super+Ctrl+=` | monitor brightness −10% / +10% (with Shift: 2% step); clicking ☀ on the panel picks a level |
| `Super+Escape` | lock screen |
| `Super+Shift+e` | log out / shut down |
| `Super+Shift+c` / `Super+Shift+r` | reload / restart i3 |
| `Print`, `Shift+Print`, `Alt+Print` | screenshot of screen / area / window |

## Daily usage

- **i3bar:** the compact bar follows Iris colors. Click brightness for presets, volume for the mixer, caffeine (☕/🚫) to toggle screen-lock inhibition, or the date and time for a calendar. Scroll over brightness or volume to adjust by 5%, and middle- or right-click volume to toggle mute.
- **Change wallpaper:** `Super+Shift+b`, right-click an image in Thunar ("Set as wallpaper"), or `iris-wall path/to/image`. Wallpapers live in `~/Imagens/Wallpapers`. Use `rice-config` to save Auto, Light, or Dark across restores. The Iris flags `--auto`, `-d`, and `-l` override it for one run.
- **Change a color or style:** edit the template in `config/iris/templates/` and run `iris-wall --restore`. Do not edit the generated files in `~/.cache/iris`.
- **Animations, blur, and transparency:** `config/picom/picom.conf`, then `pkill -USR1 -x picom`. "Glass" apps are in the rule with `opacity = 0.92`; remove an app from the list or raise the value to make it more opaque.
- **GTK 4 apps** pick up new colors when reopened; everything else updates immediately.

## Reinstall from scratch

```sh
bash ~/rice/instalar.sh --pacotes --xfce
```

After that, log out and log back in (choose "Xfce Session" in LightDM) and run `iris-wall --pick` to choose a wallpaper.

## NixOS

There is also a full **NixOS** port via Flake + Home Manager (`nixosModules.default` and `homeManagerModules.default`), packaging `iris-colors` and `skippy-xd` and keeping this repository's dotfiles as the single source of truth.

See instructions, module options, and a ready-to-use example in [`nix/README.md`](nix/README.md) and [`nix/example/flake.nix`](nix/example/flake.nix).

## Alternative session: XFCE + xfwm4

In addition to **XFCE + i3** (default), the rice also supports **XFCE + xfwm4** (traditional floating windows) without conflicting with i3:

- **Via LightDM (login):** choose **Xfce + xfwm4** on the login screen (`xsessions/xfce-xfwm4.desktop`).
- **Via terminal:** `rice-wm-switch xfwm4` (or `rice-wm-switch i3` / `rice-wm-switch status`) sets which WM the default **Xfce Session** launches on the next login.
- Under `xfwm4`: `picom` uses `config/picom/picom-xfwm4.conf`, `sxhkd` loads `config/xfwm4/sxhkdrc` with the same app shortcuts (`Super+Return`, `Super+e`, `Super+d`, `Super+Shift+b`, `Super+Tab`, brightness, etc.), `xfdesktop` manages the desktop, and `iris-wall` updates both the wallpaper and a flat theme for the `xfwm4` titlebar.
- Window and workspace keys in `xfwm4` live in the xfconf `xfwm4/custom` shortcuts (snapshot in `xfce/xfconf/xfce4-keyboard-shortcuts.xml`), mirroring i3 where `xfwm4` can:

  | Key | Action |
  |---|---|
  | `Super+h j k l` | tile window left / bottom / top / right |
  | `Super+Shift+h j k l` | move window |
  | `Super+q` | close window |
  | `Super+f` / `Super+m` | fullscreen / maximize |
  | `Super+r` | resize with the keyboard |
  | `Super+Shift+w` | minimize (Alt+Tab brings it back) |
  | `Super+1..9`, `Super+0` | workspace 1..9 / 10 ("livre"); `rice-wm` sets 10 workspaces |
  | `Super+Shift+1..9`, `Super+Shift+0` | send window to workspace N |
  | `Super+,` / `Super+.` | previous / next workspace |
  | `Super+Shift+,` / `Super+Shift+.` | send window to previous / next workspace |
  | `Super+Shift+r` | restart xfwm4 (`sxhkd`) |
  | `Print`, `Shift+Print`, `Alt+Print` | screenshot of screen / region / window, straight to the clipboard |

  **xfwm4 keeps only one key per action**: if two keys point to the same action (say `Super+1` and `Ctrl+F1` for `workspace_1_key`), one of them silently stops working. Keep a single key per action. There is no floating toggle, tabbed/stacking layouts, or incremental resize in `xfwm4`.

## Desktop preferences

Run `rice-config` from a terminal under i3, AwesomeWM, OXWM, or XFCE. It uses Python 3.9 or newer and `xprop` to detect the active X11 window manager. Use the arrow keys or `j`/`k` to move, Enter to select, and Esc to go back. Review and confirm to apply wallpaper, theme, launcher, and panel changes. The thumbnail picker and path entry both stage the wallpaper until confirmation.

- **Rofi** — fuzzy (default) or normal matching. The application launcher uses Super+d in i3 and OXWM, and Super+Shift+d in AwesomeWM and XFCE.
- **i3 and OXWM** — top or bottom bar. Toggle brightness, volume, clock, and tray individually.
- **AwesomeWM** — left or right sidebar with the same four optional items.
- **XFCE** — top or bottom and autohide on the first configured panel. Its plugins and their order stay intact.

Preferences are saved to `${XDG_CONFIG_HOME:-~/.config}/rice/settings.json`. After applying OXWM changes, press Super+Shift+R in the OXWM session to reload. Iris generates OXWM's `colors.lua` in the user configuration directory.

On a first migration with existing local OXWM files, the installer saves originals under `~/rice/.antes/`. With Home Manager, use `home-manager -b rice-backup-$(date +%Y%m%d-%H%M%S) switch --flake path:$HOME/rice#$USER` to preserve conflicting local files next to the new links.

## AwesomeWM (standalone X11 session)

The installer also links `config/awesome/` to `~/.config/awesome`; it does
not change the default XFCE session. Install AwesomeWM separately with your
distribution's package manager, then choose **Awesome** at login. The current
config includes the per-monitor sidebar (toggle with `Super+b`), Iris colors,
and the vendored scrolling, tree, Bling, and Lain layouts. The existing
`rice-picom`, `iris-wall`, and `brilho` helpers are linked by the same installer.

The optional 165 Hz startup setting targets `DP-0` in
`config/awesome/autostart.lua`; adjust it for different hardware. The
`--packages` flag is Arch-specific, and the Nix/Home Manager modules still
enable the XFCE + i3 session. AwesomeWM is a separate session.

## mango (Wayland session)

`config/mango/` and `config/mangobar/` are linked to `~/.config/`. Choose
**Mango** at login. Packages are in `pacotes.txt` (`mangowm`, `awww`, `grim`,
`slurp`, `wl-clipboard`, `cliphist`, `mako`, `swaylock`,
`xdg-desktop-portal-wlr`) and `pacotes-aur.txt` (`mangobar-git`).

- Keys mirror the awesome session (dwm style). `Super+F1` lists all of them.
  ABNT2 note: mango matches keys by keycode, so `slash` (AltGr+q) would collide
  with `q`, which is why help is on `Super+F1`.
- Look follows awesome + picom: 3 px borders (`dim`/`accent`), 7 px smart
  gaps, shadows only on floating windows, blur behind translucent windows and
  layers, 0.92 "glass" GTK apps, picom-like zoom animations.
- Colors: iris templates `mango-colors.conf` (sourced by `config.conf`),
  `mangobar.css`, `mako` and `swaylock`. `iris-wall` detects mango and
  sets the wallpaper with `awww`, reloads mango, restarts mangobar and
  reloads mako.
- mangobar layout: left = tags, layout, window title; center = date and time
  (click the date for the long form); right = media (only while a player
  runs), minimized count, tray, network, volume (click mutes, right click opens
  pavucontrol), brightness, power. Colors follow one rule: neutral surface
  pills, accent gradient for the primary items (active tag, time), red for
  alerts. In mangobar CSS an 8-digit hex is `#RRGGBBAA` (alpha last),
  whatever its docs say.
- `mango-layouts` (Super+Shift+n or left click on the bar's layout) is a rofi
  gallery with a thumbnail per layout, drawn with the iris palette into
  `~/.cache/iris/layouts/` and regenerated when `colors.json` changes. Theme:
  `config/rofi/mango-layouts.rasi`.
- Text scale: X11 uses Xft.dpi 125 but Wayland stays at scale 1, so the
  session sets `QT_FONT_DPI=125`, merges `Xft.dpi: 125` for XWayland, kitty
  opens with `-o font_size=14.5`, rofi with `-dpi 125`, and GTK uses
  `gsettings ... text-scaling-factor 1.3` (ignored on X11, where xsettings wins).
- Validate with `mango -p -c ~/.config/mango/config.conf`; reload with
  `Super+Shift+r` or `mmsg dispatch reload_config`.

| Keys | Action |
|---|---|
| `Super+Return` / `Super+d` / `Super+r` / `Super+e` | kitty / apps / run / Thunar |
| `Super+j/k`, `Super+Shift+j/k` | focus / swap in stack |
| `Super+h/l`, `Super+i/p` | master width / master count |
| `Super+Ctrl+h/j/k/l` | resize window |
| `Super+Tab` / `Super+Shift+Tab` / `Alt+Tab` | overview / previous window / overcircle |
| `Super+1..9`, `+Shift`, `+Ctrl`, `+Ctrl+Shift` | view / send / toggle view / pin tag |
| `Super+n`, `Super+c/o/y/z/g`, `Super+Shift+space` | next layout, tile/scroller/dwindle/center/deck, monocle |
| `Super+Shift+n` | layout menu (rofi, all mango layouts; also left click on the bar layout, right click cycles) |
| `Super+space`, `Super+f`, `Super+Shift+f`, `Super+m` | float, all floating, fullscreen, maximize |
| `Super+q`, `Super+w`, `Super+Shift+w` | close, minimize, restore |
| `Super+s`, `Super+Shift+s`, `Print` | region → clipboard, region → file + clipboard, full screen → clipboard |
| `Super+v`, `Super+Shift+b`, `Super+b` | clipboard history, `iris-wall --pick`, toggle mangobar |
| `Super+Escape`, `Super+Shift+e`, `Super+Shift+q` | lock, power menu, quit mango |

## Backups

All backups were placed in `~/Documentos/Backups/`:

- `2026-11-18 xfce antes do i3/`: XFCE and GTK configs from before i3.
- `2026-11-18 remoção ryoku-pleamar/`: system backups from removing Ryoku, Ryoku data, and `pleamar-arquivo/`. The latter has your Marea and Vitreus commits that never went to GitHub; see `LEIA-ME.txt` inside it.
- `dotfiles/`: old `.bashrc`.
