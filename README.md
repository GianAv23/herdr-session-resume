# herdr-session-resume

Reopens your Claude Code conversations in their Herdr tabs after a Mac restart or crash.

Without it, Herdr restores each tab as a blank shell and you must run `claude --resume` yourself.

## Requirements

- macOS
- The Herdr desktop app with Herdr Core 0.1.23 or later (`hc --version`)
- Claude Code (tested with 2.1.358)

## Do you need this?

| You use | What to do |
|---|---|
| Herdr desktop app on macOS | Install this plugin. |
| Herdr terminal UI (TUI, the `herdr` command) | Do not install it. Run `herdr integration install claude` instead. |
| Herdr desktop app on Linux | This plugin does not support Linux. See [Comeback](https://github.com/subils/Comeback). |

The desktop app can already reopen a program after a restart, but only if the program reports its resume command (OSC 7577). Claude Code does not report it yet, so this plugin does.

[Comeback](https://github.com/subils/Comeback) is another community plugin with the same purpose. We have not tested it. Do not run both.

This is an unofficial workaround, not made by Herdr or Anthropic. Uninstall it once Claude Code reports OSC 7577 itself. Track that in [anthropics/claude-code#112408](https://github.com/anthropics/claude-code/issues/112408). Background: [herdrdev/herdr-app#974](https://github.com/herdrdev/herdr-app/issues/974).

## Install

```sh
claude plugin marketplace add GianAv23/herdr-session-resume
claude plugin install herdr-session-resume@herdr-session-resume
```

From a local clone, run `claude plugin marketplace add .` in the repository instead of the first command.

To let an agent do it, open this repository in Claude Code and ask: "Set this up by following AGENTS.md."

### Protect tabs that are already open

New sessions are protected automatically. Sessions started before the install are not. In each of those tabs:

1. Type `/exit`.
2. Run `claude --resume` and pick the same conversation.

## How it works

1. Claude starts, resumes, forks or clears a conversation. Claude Code runs `hooks/herdr-resume.pl`.
2. The script sends Herdr a signed message (OSC 7577) containing `claude --resume <session-id>`, then exits.
3. Herdr saves that command with the tab.
4. After a restart, open Herdr. It runs the saved command in each protected tab.

The script takes about 10 ms when run alone. While Claude is starting up, one run took about 180 ms in total. It leaves no background process and uses no Claude tokens.

## Limits

- Herdr must be opened after the restart. This plugin does not start it at login.
- Interrupted work does not continue. The conversation returns and waits for you.
- Launch flags such as `--model` are not saved. Check the permission mode after a restart, because it may differ.
- Tabs closed with `/exit` do not reopen.
- A conversation with no messages has nothing to resume, so its tab may open a shell.
- All protected tabs reopen together. Close the ones you no longer need before you shut down.
- Herdr does not document the OSC 7577 format. A Herdr update could change it; tabs would then open as blank shells.

## Security

Herdr gives each terminal its own token in `OSC7577_TOKEN`. The script uses it to sign the message and never prints or stores it.

## Test

```sh
prove test/
```

## Uninstall

```sh
claude plugin uninstall herdr-session-resume@herdr-session-resume
claude plugin marketplace remove herdr-session-resume
```

Open tabs stay protected until you exit Claude in them.

## License

[MIT](LICENSE)
