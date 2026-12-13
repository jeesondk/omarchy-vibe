#!/bin/bash

# Installs Mistral Vibe's Omarchy integration for this user: the omarchy-vibe
# command, an app launcher entry with themed icons, and Install/Remove menu
# entries. Run again after pulling to update. ./uninstall.sh takes it all away.
#
# Everything goes under $HOME; nothing in /usr/share/omarchy is touched.
#
#   ./install.sh              everything, the Agents panel's Vibe buttons included
#   ./install.sh --no-panel   leaves the Agents panel as Omarchy ships it

set -euo pipefail

with_panel=true
case "${1:-}" in
"") ;;
--no-panel) with_panel=false ;;
*) echo "Usage: ./install.sh [--no-panel]" >&2; exit 1 ;;
esac

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}

bin_dir="$HOME/.local/bin"
bin="$bin_dir/omarchy-vibe"
applications="$HOME/.local/share/applications"
entry="omarchy-agent-vibe.desktop"
icon_sets="$HOME/.config/omarchy/icons"
menu="$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"

if [[ ! -d $OMARCHY_PATH ]] || ! command -v omarchy >/dev/null; then
  echo "This is for Omarchy (https://omarchy.org); no Omarchy found here." >&2
  exit 1
fi

step() { printf '\e[1m%s\e[0m\n' "$*"; }

step "Command"
install -D -m 755 "$repo/bin/omarchy-vibe" "$bin"
echo "  ${bin/#$HOME/\~}"

step "App launcher"
mkdir -p "$applications"
sed "s|@BIN@|$bin|g" "$repo/applications/$entry" >"$applications/$entry.tmp"
mv "$applications/$entry.tmp" "$applications/$entry"
update-desktop-database "$applications" 2>/dev/null || true
echo "  ${applications/#$HOME/\~}/$entry"

# The icon sets Omarchy draws in the theme's colors take a user's icon by name
# over their own (see omarchy-theme-set-icons), so Vibe gets an icon in each of
# them. The `original` set shows each app's own icon: there, Omarchy's own
# Mistral Vibe mark from its Agents panel, copied from this machine rather
# than shipped here.
step "Icons"
for set_dir in "$repo"/icons/*/; do
  set=$(basename "$set_dir")
  mkdir -p "$icon_sets/$set"
  install -m 644 "$set_dir"/omarchy-agent-vibe*.svg.tpl "$icon_sets/$set/"
  echo "  $set"
done
mark="$OMARCHY_PATH/shell/plugins/agents/assets/vibe.svg"
if [[ -f $mark ]]; then
  mkdir -p "$icon_sets/original"
  install -m 644 "$mark" "$icon_sets/original/omarchy-agent-vibe.svg"
  install -m 644 "$mark" "$icon_sets/original/omarchy-agent-vibe-logo.svg"
  echo "  original"
fi
omarchy-theme-set-icons >/dev/null 2>&1 || echo "  (icons are drawn at the next theme or icon set change)"

step "Menu"
mkdir -p "$(dirname "$menu")"
[[ -f $menu ]] || printf '{\n}\n' >"$menu"
cp "$menu" "$menu.bak.omarchy-vibe"
python3 -I - "$menu" "$repo/menu/omarchy-menu.jsonc" "$bin" <<'PY'
import re, sys
path, block_path, bin_path = sys.argv[1:4]
start, end = "  // omarchy-vibe:start", "  // omarchy-vibe:end"
lines = open(path).read().split("\n")

# Take out an earlier install's block.
out, skipping = [], False
for line in lines:
    if line.strip() == start.strip():
        skipping = True
    elif line.strip() == end.strip():
        skipping = False
    elif not skipping:
        out.append(line)

close = max((i for i, l in enumerate(out) if l.strip() == "}"), default=None)
if close is None:
    sys.exit(f"{path}: no closing brace on a line of its own; add the entries by hand")

# The entry before ours needs a comma; the menu reads trailing commas fine.
for i in range(close - 1, -1, -1):
    s = out[i].strip()
    if not s or s.startswith("//"):
        continue
    if s != "{" and not s.endswith(","):
        out[i] = out[i].rstrip() + ","
    break

block = open(block_path).read().replace("@BIN@", bin_path).rstrip("\n").split("\n")
out[close:close] = [start, *block, end]
open(path, "w").write("\n".join(out))
PY
echo "  Install > AI > CLI > Mistral Vibe, Remove > AI > CLI > Mistral Vibe"

# The Agents panel's terminal button and Make icons for Vibe: a clone of the
# built-in panel with Vibe added (see `omarchy-vibe panel`), cloned again by a
# post-update hook whenever an Omarchy update changes the built-in one.
step "Agents panel"
if [[ $with_panel == "true" ]]; then
  if "$bin" panel on 2>&1 | sed 's/^/  /'; then
    omarchy-hook-install post-update "$repo/hooks/omarchy-vibe-panel" >/dev/null
    echo "  Refreshed after each omarchy update by ~/.config/omarchy/hooks/post-update.d/omarchy-vibe-panel"
  else
    echo "  Left as Omarchy ships it"
  fi
else
  echo "  Left as Omarchy ships it (--no-panel)"
fi

step "Instructions"
"$bin" instructions 2>&1 | sed 's/^/  /' || true

echo
if command -v vibe >/dev/null || [[ -x $HOME/.local/bin/vibe ]]; then
  echo "Done. Start Vibe from the app launcher (Mistral Vibe) or with: omarchy-vibe"
else
  echo "Done. Vibe itself isn't installed yet: Install > AI > CLI > Mistral Vibe, or: omarchy-vibe install"
fi
