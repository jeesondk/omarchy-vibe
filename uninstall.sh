#!/bin/bash

# Takes away what install.sh added. Vibe itself, its sign-in and its sessions
# stay; remove Vibe with `omarchy-vibe remove` first if you want it gone too.

set -euo pipefail

applications="$HOME/.local/share/applications"
icon_sets="$HOME/.config/omarchy/icons"
menu="$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"

# Back to Omarchy's own Agents panel, while the command that knows how is here.
if [[ -x $HOME/.local/bin/omarchy-vibe ]]; then
  "$HOME/.local/bin/omarchy-vibe" panel off || true
fi
rm -f "$HOME/.config/omarchy/hooks/post-update.d/omarchy-vibe-panel"

rm -f "$HOME/.local/bin/omarchy-vibe" "$applications/omarchy-agent-vibe.desktop"
update-desktop-database "$applications" 2>/dev/null || true

for set_dir in "$icon_sets"/*/; do
  [[ -d $set_dir ]] || continue
  rm -f "$set_dir"omarchy-agent-vibe.svg "$set_dir"omarchy-agent-vibe-logo.svg \
    "$set_dir"omarchy-agent-vibe.svg.tpl "$set_dir"omarchy-agent-vibe-logo.svg.tpl
  # A set folder install.sh made only for these goes with them.
  rmdir "$set_dir" 2>/dev/null || true
done
rmdir "$icon_sets" 2>/dev/null || true
command -v omarchy-theme-set-icons >/dev/null && omarchy-theme-set-icons >/dev/null 2>&1 || true

if [[ -f $menu ]]; then
  sed -i '/^  \/\/ omarchy-vibe:start$/,/^  \/\/ omarchy-vibe:end$/d' "$menu"
fi
rm -f "$menu.bak.omarchy-vibe"

echo "Removed Mistral Vibe's Omarchy launcher, icons and menu entries."
vibe_rules="${VIBE_HOME:-$HOME/.vibe}/AGENTS.md"
if [[ -L $vibe_rules ]]; then
  echo "${vibe_rules/#$HOME/\~} still links to the shared ~/.agents/AGENTS.md, as Omarchy links every agent's."
fi
