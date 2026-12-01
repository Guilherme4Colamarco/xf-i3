#!/usr/bin/env bash
# hm-setup.sh: manage the rice with Home Manager on a non-NixOS distro.
#
#   bash hm-setup.sh                 build and activate the Home Manager generation
#   bash hm-setup.sh --install-nix   install Nix with the distro's package manager first
#   bash hm-setup.sh --packages      install the distro's native session/GUI packages
#   bash hm-setup.sh --migrate       drop the symlinks that instalar.sh made (HM recreates them)
#   bash hm-setup.sh --all           --install-nix --packages --migrate, then activate
#   bash hm-setup.sh --dry-run       only print what would change
#
# Supported: arch (CachyOS, Manjaro, ...), debian (Ubuntu, Mint, ...), fedora, void, alpine.
# Needs bash (on Alpine: apk add bash). Only Arch/CachyOS is tested; see nix/README.md.
set -euo pipefail
R="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
ME="${USER:-$(id -un)}"
NIXFLAGS=(--extra-experimental-features "nix-command flakes")

do_nix=0 do_pkgs=0 do_migrate=0 dry=0
for a in "$@"; do
    case "$a" in
        --install-nix) do_nix=1 ;;
        --packages) do_pkgs=1 ;;
        --migrate) do_migrate=1 ;;
        --all) do_nix=1 do_pkgs=1 do_migrate=1 ;;
        --dry-run) dry=1 ;;
        -h|--help) sed -n 2,13p "$0"; exit 0 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

run() { if [ "$dry" = 1 ]; then echo "  [dry-run] $*"; else "$@"; fi; }

# ---- distro detection: ID first, then the ID_LIKE family ----
distro() {
    local id="" like=""
    # shellcheck disable=SC1091
    [ -r /etc/os-release ] && . /etc/os-release && id="${ID:-}" like="${ID_LIKE:-}"
    for w in $id $like; do
        case "$w" in
            arch) echo arch; return ;;
            debian|ubuntu) echo debian; return ;;
            fedora|rhel) echo fedora; return ;;
            void) echo void; return ;;
            alpine) echo alpine; return ;;
        esac
    done
    echo unknown
}
D="$(distro)"
echo "==> distro: $D"
[ "$D" != unknown ] || { echo "  !! unsupported distro; install Nix yourself and re-run without flags" >&2; exit 1; }

install_nix() {
    if command -v nix >/dev/null; then echo "==> nix already installed ($(nix --version))"; return; fi
    echo "==> installing nix"
    case "$D" in
        arch)
            run sudo pacman -S --needed nix
            run sudo systemctl enable --now nix-daemon.service ;;
        debian)
            # nix-setup-systemd creates the daemon unit and the build users (Debian 13+, Ubuntu 24.04+)
            run sudo apt-get install -y nix-bin nix-setup-systemd ;;
        void)
            run sudo xbps-install -Sy nix
            run sudo ln -sf /etc/sv/nix-daemon /var/service/ ;;
        alpine)
            run sudo apk add nix
            run sudo rc-update add nix-daemon default
            run sudo rc-service nix-daemon start
            run sudo addgroup "$ME" nix-users ;;
        fedora)
            # no maintained distro package; the upstream installer is the supported route.
            # Not run from here on purpose (curl | sh): read it, then run it yourself.
            cat <<'EOF'
  Fedora has no nix package. Install it with the multi-user installer, then re-run this script:
      sh <(curl -L https://nixos.org/nix/install) --daemon
  (SELinux enforcing may need extra steps; Determinate's installer handles it: https://docs.determinate.systems)
EOF
            exit 1 ;;
    esac
    echo "  Open a new login shell (or re-login) so nix is on PATH and your group membership applies, then re-run."
    [ "$dry" = 1 ] || exit 0
}

install_packages() {
    local list="$R/distros/$D.txt"
    echo "==> native packages for $D"
    if [ "$D" = arch ]; then
        run sudo pacman -S --needed $(grep -vE '^\s*(#|$)' "$R/pacotes.txt")
        command -v yay >/dev/null && run yay -S --needed $(grep -vE '^\s*(#|$)' "$R/pacotes-aur.txt") \
            || echo "  (yay not found: skipping AUR; iris-colors/skippy-xd also come from Nix via rice.generic.nixPackages)"
        return
    fi
    [ -f "$list" ] || { echo "  !! no $list" >&2; return 1; }
    local pk; pk=$(grep -vE '^\s*(#|$)' "$list" | tr '\n' ' ')
    echo "  (names are best-effort; a missing one aborts only that install, adjust distros/$D.txt)"
    case "$D" in
        debian) run sudo apt-get install -y $pk ;;
        fedora) run sudo dnf install -y $pk ;;
        void)   run sudo xbps-install -Sy $pk ;;
        alpine) run sudo apk add $pk ;;
    esac
}

# Home Manager refuses to overwrite files it does not own, and instalar.sh's links count as such.
migrate() {
    echo "==> removing instalar.sh symlinks that point into $R"
    local src dst t n=0
    while read -r src dst; do
        t="$HOME/$dst"
        if [ -L "$t" ] && [ "$(readlink "$t")" = "$R/$src" ]; then run rm "$t"; n=$((n + 1)); fi
    done < <(grep -vE '^\s*(#|$)' "$R/links.txt")
    echo "  removed $n link(s). Real files in the way are NOT touched (HM will stop and tell you)."
}

[ "$do_nix" = 1 ] && install_nix
[ "$do_pkgs" = 1 ] && install_packages
command -v nix >/dev/null || { echo "  !! nix not found: run with --install-nix" >&2; exit 1; }
[ "$do_migrate" = 1 ] && migrate

# path: (not git+file:) so uncommitted and untracked files are part of the flake
FLAKE="path:$R#homeConfigurations.$ME.activationPackage"
echo "==> building $FLAKE"
if [ "$dry" = 1 ]; then echo "  [dry-run] nix build + activate"; exit 0; fi
OUT="$(nix "${NIXFLAGS[@]}" build --no-link --print-out-paths "$FLAKE")" \
    || { echo "  !! build failed. No homeConfigurations.$ME? Add one with self.lib.mkHome in flake.nix." >&2; exit 1; }
echo "==> activating $OUT"
"$OUT/activate"
echo "Done. From now on: home-manager switch --flake path:$R#$ME"
