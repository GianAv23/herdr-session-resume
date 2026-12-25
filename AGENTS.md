# Agent guide

This repository is a Claude Code plugin and its own marketplace. It reopens Claude Code conversations in Herdr tabs after a restart. See `README.md` for behavior and limits.

## Set it up for the user

Run the steps in order. Stop and report if a check fails.

### 1. Check the requirements

```sh
uname -s
hc --version
claude --version
```

- `uname -s` must print `Darwin`. Other systems are not supported.
- `hc` must be 0.1.23 or later. If it is older, ask the user before running `hc update`.
- If `hc` is missing but `herdr` exists, the user has the Herdr terminal UI. Do not install this plugin. Point them to `herdr integration install claude`.

### 2. Look for a manual copy of the hook

```sh
grep -n 'herdr-resume.pl' ~/.claude/settings.json
```

If it matches, the hook was installed by hand and would run twice. Show the user the `SessionStart` entry and ask before removing it. Remove only that entry and keep every other setting. Do not delete `~/.claude/hooks/herdr-resume.pl` without asking.

Also run `claude plugin list`. If it shows `comeback`, that plugin does the same job. Ask the user which one to keep, and do not install both.

### 3. Run the test and install

From the repository root:

```sh
prove test/
claude plugin marketplace add .
claude plugin install herdr-session-resume@herdr-session-resume
claude plugin list
```

The list must show `herdr-session-resume` as enabled. A marketplace added from `.` depends on this folder, so tell the user not to move or delete it. To avoid that, add `GianAv23/herdr-session-resume` from GitHub instead.

### 4. Protect open sessions

The plugin applies only to sessions started or resumed after the install. Ask the user to do this in each older tab:

1. Type `/exit` when Claude is idle.
2. Run `claude --resume` and pick the same conversation.

Do not close or restart the user's sessions yourself unless they ask.

### 5. Verify

This lists each live tab and its saved command:

```sh
jq -r '.terminals[] | select(.state == "live")
  | [(.labels.where // "-"),
     ([(.resume.words // {})[] | .record // empty | .argv | join(" ")] | join("; "))]
  | @tsv' ~/.local/state/herdr-core/default/terminals.json
```

A protected tab shows `claude --resume <session-id>`. An empty second column means the tab is not protected.

This file also holds private terminal tokens. Never print it whole, copy it or edit it.

Only a real restart proves the whole flow. Tell the user this check does not replace one, and never restart the computer yourself.

## When to remove it

This plugin is a workaround until Claude Code reports OSC 7577 itself. Check [anthropics/claude-code#112408](https://github.com/anthropics/claude-code/issues/112408) and the Claude Code changelog. Once the user's version supports it, suggest uninstalling with the commands in `README.md`. Ask before you uninstall.

## Safety

- Never run `hc server stop`, `hc server restart` or `hc kill` on the user's terminals. They can end running work.
- Never print `OSC7577_TOKEN`.

## Troubleshooting

| Symptom | Check |
|---|---|
| A tab is not protected | Was its session started before the install? Repeat step 4. |
| No tab is protected | Run `claude plugin list`, then start a new session with `claude --debug` and look for a `SessionStart` hook error. |
| Tab shows `hc: could not resume the program` | Run `zsh -lic 'command -v claude'`. Herdr must find `claude` through the login shell. |
| All tabs are blank after a Herdr update | The OSC 7577 format may have changed. Compare the script with `crates/herdr-core/src/resume/protocol.rs` in `herdrdev/herdr-core`. |

## Change the code

- `hooks/herdr-resume.pl` must stay fast, use only modules bundled with macOS Perl, and print nothing on success.
- `hooks/hooks.json` must keep the exec form (`command` plus `args`). The script reads its parent process to find Claude's terminal, and a shell in between would break that.
- Do not add a `SessionEnd` hook. Herdr drops the saved command about 2 seconds after Claude exits.
- After a change, run `prove test/` and `claude plugin validate .`, then increase `version` in `.claude-plugin/plugin.json`.
