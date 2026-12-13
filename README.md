# Mistral Vibe for Omarchy

[Omarchy](https://omarchy.org) treats Claude Code, Codex and twenty-odd other
coding agents as its own: each gets a launcher with an icon drawn in your theme,
a dock entry, Install and Remove menu entries, and the shared
`~/.agents/AGENTS.md` rules. [Mistral Vibe](https://github.com/mistralai/mistral-vibe)
isn't on that list yet. This adds the same things for Vibe, all under your home
folder.

| | What you get |
|---|---|
| App launcher | **Mistral Vibe**, opening Vibe in its own terminal, auto-approving, started in `~/Work` as Omarchy starts every agent |
| Dock | Vibe's windows (`org.omarchy.vibe`) grouped under its launcher, a click opening a new one |
| Icons | A Vibe icon and titlebar logo in each of Omarchy's icon sets: Papercraft and Arcade drawn in your theme's colors, Original with Mistral's own colors |
| Agents panel | The Vibe section's terminal button and Make icons, as Claude's and Codex's sections have |
| Menu | Install > AI > CLI > Mistral Vibe, and Remove > AI > CLI > Mistral Vibe |
| Rules | `~/.vibe/AGENTS.md` linked to the shared `~/.agents/AGENTS.md` (Vibe already reads the shared `~/.agents/skills`) |
| Command | `omarchy-vibe`, with `omarchy agent`'s flags: `--inline`, `--continue`, `--session <id>`, `--prompt`, plus `prompt` and `make <theme\|plugin\|app\|game>` |

## Install

```bash
git clone https://github.com/jeesondk/omarchy-vibe.git
cd omarchy-vibe
./install.sh
```

Run `./install.sh` again after a `git pull`. `./install.sh --no-panel` leaves
the Agents panel as Omarchy ships it. Vibe itself doesn't have to be
installed first: the launcher and the menu entry install it with Mistral's own
route, `uv tool install mistral-vibe`, then sign in when it first starts.

To take everything away (Vibe, its sign-in and sessions stay):

```bash
./uninstall.sh
```

## Using it

```bash
omarchy-vibe                     # a new session in its own terminal
omarchy-vibe --inline            # in this terminal
omarchy-vibe --continue          # pick up the last session here
omarchy-vibe --session <id>      # resume one
omarchy-vibe prompt "Review this project"
omarchy-vibe make theme          # Omarchy's own Make a theme/plugin/app/game task
omarchy-vibe instructions        # link ~/.vibe/AGENTS.md to the shared rules
```

For a keybinding, add one to `~/.config/hypr/bindings.lua`, for example:

```lua
o.bind("SUPER + SHIFT + V", "Mistral Vibe", "omarchy-vibe")
```

### Your existing Vibe rules

If `~/.vibe/AGENTS.md` already holds rules of its own, the installer leaves it
alone and says so, rather than making them every agent's rules or setting them
aside. Move what should apply to all agents into `~/.agents/AGENTS.md`, then:

```bash
omarchy-vibe instructions --force   # keeps the old file as AGENTS.md.bak
```

## The Agents panel

The panel gives a terminal button and Make icons only to the agents in a list
of its own, and starts them through `omarchy agent`, which doesn't know Vibe.
So the installer clones the built-in panel with `omarchy plugin clone
omarchy.agents` (Omarchy's supported way to change one; the clone is
`<you>.agents`), adds Vibe to that list, started through `omarchy-vibe`, and
points the clone's two imports of neighboring panels back at Omarchy's tree.

A clone is a copy, so it would miss Omarchy's later fixes to the panel. A
`post-update` hook runs `omarchy-vibe panel refresh` after each
`omarchy update`, which clones it again whenever the built-in panel changed.
If the panel ever changes so the edits no longer fit, it says so and goes back
to Omarchy's own panel rather than leaving a broken one.

```bash
omarchy-vibe panel on        # what install.sh does
omarchy-vibe panel off       # Omarchy's own panel again
omarchy restart shell        # after either, so the shell loads the new code
```

A clone of your own you already had is patched in place instead, and
`panel off` takes just Vibe's lines out of it again.

## What it can't do

- **Default agent.** `omarchy default agent vibe`, the Agent keybinding and the
  menu's Agent entry only know Omarchy's own list, inside its scripts, so the
  Vibe section has no star. Only a change to Omarchy can add that.
- **Game Vibes Studio** streams only the agents it knows; `omarchy-vibe make
  game` opens Vibe with Omarchy's game prompt instead.

## Goes well with

[omarchy-mistral-plan](https://github.com/jeesondk/omarchy-mistral-plan), an
Omarchy shell plugin that adds your Mistral plan, Vibe budget and API budget to
the Vibe section of the Agents panel, which on its own shows only local usage.
Install it with:

```bash
omarchy plugin add https://github.com/jeesondk/omarchy-mistral-plan.git --enable
```

The two work alone or together: the panel copy this installer makes keeps
the plugin's figures.

## Files it writes

- `~/.local/bin/omarchy-vibe`
- `~/.local/share/applications/omarchy-agent-vibe.desktop`
- `~/.config/omarchy/icons/{papercraft,arcade,original}/omarchy-agent-vibe*.svg[.tpl]`,
  drawn by Omarchy into `~/.local/state/omarchy/current/icons`
- Two entries between `// omarchy-vibe:start` and `// omarchy-vibe:end` in
  `~/.config/omarchy/extensions/omarchy-menu.jsonc` (the file before the last
  install is kept as `omarchy-menu.jsonc.bak.omarchy-vibe`)
- `~/.config/omarchy/plugins/<you>.agents/`, the Agents panel clone, and
  `~/.config/omarchy/hooks/post-update.d/omarchy-vibe-panel`
- `~/.vibe/AGENTS.md`, as a link, only as described above

## Tests

```bash
bash test/test.sh
```

They run against a throwaway home folder, with stand-ins for Vibe and for the
commands that open windows.

Mistral, Mistral Vibe and the Mistral logo are trademarks of Mistral AI, used
here only to name and show the app. The Original icon is copied at install time
from the one Omarchy ships. Not affiliated with Mistral AI or Omarchy.
