#!/bin/bash

# Runs install.sh, omarchy-vibe and uninstall.sh against a throwaway $HOME,
# with stand-ins for Vibe and for the Omarchy commands that open windows or
# redraw icons. Needs an Omarchy machine for omarchy-agent-make and the rest.
#
#   bash test/test.sh

set -uo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

export HOME="$work/home"
mkdir -p "$HOME/Work" "$work/shims"
unset VIBE_HOME

# Stand-ins: each prints what it was asked to run.
for cmd in vibe omarchy-launch-tui omarchy-launch-floating-terminal-with-presentation; do
  printf '#!/bin/bash\nprintf "%%s\\n" "%s" "$@"\n' "$cmd" >"$work/shims/$cmd"
done
printf '#!/bin/bash\ntouch "$HOME/.icons-redrawn"\n' >"$work/shims/omarchy-theme-set-icons"
# Asked with SHOW_PWD, Vibe's stand-in says where it was started instead.
sed -i '2i [[ -n ${SHOW_PWD:-} ]] \&\& { pwd; exit; }' "$work/shims/vibe"
# The panel's clone and removal, done in the throwaway home without the shell.
cat >"$work/shims/omarchy-plugin-clone" <<'EOF'
#!/bin/bash
dir="$HOME/.config/omarchy/plugins/$USER.${1#omarchy.}"
mkdir -p "$(dirname "$dir")" && cp -a "${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/agents" "$dir"
EOF
cat >"$work/shims/omarchy-plugin-remove" <<'EOF'
#!/bin/bash
mv "$HOME/.config/omarchy/plugins/$1" "$HOME/.config/omarchy/plugins/.$1.bak.$(date +%s%N)"
EOF
cat >"$work/shims/omarchy-hook-install" <<'EOF'
#!/bin/bash
mkdir -p "$HOME/.config/omarchy/hooks/$1.d" && cp "$2" "$HOME/.config/omarchy/hooks/$1.d/"
EOF
chmod +x "$work/shims"/*
export PATH="$work/shims:$PATH"

failures=0
check() {
  local name=$1
  shift
  if "$@"; then
    printf '  ok    %s\n' "$name"
  else
    printf '  FAIL  %s\n' "$name"
    ((failures++))
  fi
}

# Reads a menu file the way the shell does (MenuModel.js's stripJsonc).
menu_parses() {
  python3 -I -c '
import json, re, sys
raw = open(sys.argv[1]).read()
raw = re.sub(r"^\s*//[^\n]*(\n|$)", "", raw, flags=re.M)
raw = re.sub(r",(\s*[}\]])", r"\1", raw)
items = json.loads(raw) if raw.strip() else {}
want = sys.argv[2:]
sys.exit(0 if all(k in items for k in want) and (want or "install.ai.cli.vibe" not in items) else 1)
' "$@"
}

bin="$HOME/.local/bin/omarchy-vibe"
menu="$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"

echo "install"
mkdir -p "$(dirname "$menu")"
# A user's own entry, its comma left off, must survive and still parse.
printf '{\n  // mine\n  "personal.notes": {"label":"Notes","action":"true"}\n}\n' >"$menu"
bash "$repo/install.sh" >"$work/install.log" 2>&1
check "install.sh succeeds" test $? -eq 0
bash "$repo/install.sh" >>"$work/install.log" 2>&1
check "install.sh runs twice" test $? -eq 0
check "command installed" test -x "$bin"
desktop="$HOME/.local/share/applications/omarchy-agent-vibe.desktop"
check "launcher points at the command" grep -qx "Exec=$bin --app-id=org.omarchy.vibe" "$desktop"
check "launcher validates" bash -c "! command -v desktop-file-validate >/dev/null || desktop-file-validate '$desktop'"
for set in papercraft arcade; do
  check "$set icon templates" test -f "$HOME/.config/omarchy/icons/$set/omarchy-agent-vibe.svg.tpl" -a \
    -f "$HOME/.config/omarchy/icons/$set/omarchy-agent-vibe-logo.svg.tpl"
done
check "original icon from Omarchy's mark" test -f "$HOME/.config/omarchy/icons/original/omarchy-agent-vibe.svg"
check "icons redrawn" test -f "$HOME/.icons-redrawn"
check "menu entries added once" test "$(grep -c 'omarchy-vibe:start' "$menu")" -eq 1
check "menu parses with user's entry and ours" menu_parses "$menu" personal.notes install.ai.cli.vibe remove.ai.cli.vibe

echo "agents panel"
clone="$HOME/.config/omarchy/plugins/$USER.agents"
check "panel cloned" test -f "$clone/Panel.qml"
check "Vibe added to the panel's agents" grep -q 'vibe: "vibe" // omarchy-vibe' "$clone/Panel.qml"
check "panel starts Vibe with omarchy-vibe" grep -q "\"$bin\", \"make\", kind" "$clone/Panel.qml"
imports_resolve() {
  local target
  target=$(sed -n 's|^import "\(.*panels/tailscale\)".*|\1|p' "$1/Panel.qml")
  [[ $target == ../* ]] && (cd "$1" && test -d "$target")
}
check "panel's imports lead to Omarchy's tree" imports_resolve "$clone"
check "post-update hook installed" test -x "$HOME/.config/omarchy/hooks/post-update.d/omarchy-vibe-panel"
mkdir -p "$HOME/.config/omarchy/plugins/.$USER.agents.bak.0"   # an older backup, not ours
touch -d '2000-01-01' "$clone/Panel.qml"
"$bin" panel refresh
check "refresh leaves an up-to-date clone alone" test "$(stat -c %Y "$clone/Panel.qml")" -lt 1000000000
echo stale >"$clone/.omarchy-vibe"
"$bin" panel refresh >/dev/null
check "refresh clones again after Omarchy changed the panel" test "$(<"$clone/.omarchy-vibe")" != stale -a \
  "$(stat -c %Y "$clone/Panel.qml")" -gt 1000000000
check "refreshed clone has Vibe" grep -q 'vibe: "vibe"' "$clone/Panel.qml"
check "only its own backup removed" test "$(compgen -G "$HOME/.config/omarchy/plugins/.$USER.agents.bak.*" | wc -l)" -eq 1
"$bin" panel off >/dev/null
check "panel off goes back to Omarchy's" test ! -e "$clone"
# A clone of the user's own is patched in place and given back as it was.
cp -a "${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/agents" "$clone"
"$bin" panel on >/dev/null
check "own clone patched in place" grep -q 'vibe: "vibe"' "$clone/Panel.qml"
"$bin" panel off >/dev/null
check "own clone given back unchanged" cmp -s "$clone/Panel.qml" "${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/agents/Panel.qml"
check "own clone kept" test -d "$clone"
rm -rf "$clone"
"$bin" panel on >/dev/null

echo "templates"
for tpl in "$repo"/icons/*/*.svg.tpl; do
  name=${tpl#"$repo"/icons/}
  rendered=$(sed -E 's/\{\{ *icon_[a-z_]+ *\}\}/#808080/g' "$tpl")
  check "$name renders" bash -c 'rsvg-convert -w 64 -h 64 >/dev/null 2>&1 <<<"$1"' _ "$rendered"
done

echo "launch"
cd "$HOME"
out=$("$bin")
check "opens a terminal with its own app id, auto-approving" \
  test "$out" == "$(printf '%s\n' omarchy-launch-tui --app-id=org.omarchy.vibe vibe --auto-approve)"
out=$("$bin" --inline --prompt "-n do it")
check "a prompt starting with a dash stays a prompt" \
  test "$out" == "$(printf '%s\n' vibe --auto-approve -- "-n do it")"
out=$("$bin" --inline --session abc)
check "--session resumes" test "$out" == "$(printf '%s\n' vibe --auto-approve --resume abc)"
out=$("$bin" --inline --continue)
check "--continue continues" test "$out" == "$(printf '%s\n' vibe --auto-approve --continue)"
"$bin" --session a --continue >/dev/null 2>&1
check "--session and --continue refused together" test $? -eq 2
out=$("$bin" prompt --inline review this)
check "prompt subcommand" test "$out" == "$(printf '%s\n' vibe --auto-approve -- "review this")"
out=$("$bin" make theme)
check "make uses Omarchy's own task prompt" grep -q "omarchy-make-theme" <<<"$out"
out=$(cd "$HOME" && SHOW_PWD=1 "$bin" --inline)
check "starts in ~/Work, not \$HOME" test "$out" == "$HOME/Work"
"$bin" --check
check "--check with Vibe present" test $? -eq 0

echo "instructions"
# install.sh already linked it; start over from rules only Vibe has.
mkdir -p "$HOME/.vibe"
rm -f "$HOME/.vibe/AGENTS.md" "$HOME/.agents/AGENTS.md"
printf 'Vibe only rules\n' >"$HOME/.vibe/AGENTS.md"
"$bin" instructions >/dev/null 2>&1
check "rules only Vibe has are left alone" test $? -eq 3 -a ! -L "$HOME/.vibe/AGENTS.md"
"$bin" instructions --force >/dev/null 2>&1
check "--force keeps them as .bak and links" test -L "$HOME/.vibe/AGENTS.md" -a -f "$HOME/.vibe/AGENTS.md.bak"
check "the link is the shared file" test "$HOME/.vibe/AGENTS.md" -ef "$HOME/.agents/AGENTS.md"
rm -f "$HOME/.vibe/AGENTS.md"
: >"$HOME/.vibe/AGENTS.md"
"$bin" instructions >/dev/null 2>&1
check "an empty file is linked without asking" test -L "$HOME/.vibe/AGENTS.md"

echo "uninstall"
bash "$repo/uninstall.sh" >/dev/null 2>&1
check "uninstall.sh succeeds" test $? -eq 0
check "command and launcher gone" test ! -e "$bin" -a ! -e "$desktop"
check "icons gone" bash -c '! find "$HOME/.config/omarchy/icons" -name "omarchy-agent-vibe*" 2>/dev/null | grep -q .'
check "menu keeps the user's entry, loses ours" menu_parses "$menu" personal.notes
check "no menu block left" bash -c "! grep -q omarchy-vibe '$menu'"
check "panel clone and hook gone" test ! -e "$clone" -a ! -e "$HOME/.config/omarchy/hooks/post-update.d/omarchy-vibe-panel"

echo
if ((failures)); then
  echo "$failures failed; install log: $work/install.log"
  cat "$work/install.log"
  exit 1
fi
echo "All passed."
