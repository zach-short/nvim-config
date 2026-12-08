# Scope: a Neovim plugin for Claude Code sessions

Written 2026-12-06. This document proposes and decides nothing. The questions at the end are for Zach, and each answer is recorded here with its date.

## What exists, verified 2026-12-06

| Claim | Verified state | Citation |
|---|---|---|
| The feature is one Lua module | `lua/core/claude_status.lua`, 146 lines, loaded by `init.lua:51` | `wc -l`; `init.lua:51` |
| The module was never committed | `git status` shows it as untracked (`??`). The repo also has eight other uncommitted changes, which are Zach's | `git status --short` in `~/.config/nvim` |
| Two shell hooks feed it | `~/.claude/hooks/nvim-claude-status.sh` (25 lines) and `nvim-claude-topic.sh` (57 lines) | `wc -l` |
| Hook events and states | `UserPromptSubmit` and `PostToolUse` (matcher `*`) set busy, `Notification` sets waiting, `Stop` sets done, `SessionEnd` clears | `~/.claude/settings.json` hooks |
| Transport | Each event calls `nvim --server "$NVIM" --remote-expr "v:lua.ClaudeStatusUpdate(...)"` | `nvim-claude-status.sh:23` |
| Session to buffer match | The hook walks up to 10 parent PIDs with `ps`, and the module matches them against `b:terminal_job_pid` | `nvim-claude-status.sh:12-20`; `claude_status.lua:33-46` |
| Cost per event | Up to 10 `ps` processes and one `nvim` process, on every tool call because of `PostToolUse *` | same |
| Topic tags | On every prompt, the topic hook starts `claude -p --model haiku` in the background and asks for a 2 to 3 word tag, cached in `~/.cache/claude-topic/<session>` | `nvim-claude-topic.sh:29-56` |
| Display | The module replaces `vim.o.tabline`. Each tab shows the highest state of its windows (waiting, then busy, then done) | `claude_status.lua:83-93, 128` |
| Colours and icons | Hard-coded rose-pine hex values and emoji | `claude_status.lua:9-20` |
| Done is cleared | Entering the terminal clears a done state | `claude_status.lua:136-144` |
| No other agent features | No picker, no jump to a waiting session, no notification, no statusline part. Only `init.lua:51` names Claude outside the module | `grep -rni claude init.lua lua/core` |
| How sessions start | A plain terminal tab (`<cmd>tabnew | term<cr>`) through toggleterm. Nothing starts `claude` itself | `lua/plugins/termial.lua:150-153` |
| Sessions outside Neovim | Both hooks exit when `$NVIM` is empty, so tmux, Kessik and desktop-app sessions are invisible | `nvim-claude-status.sh:7` |
| Environment | Neovim 0.12.6, lazy.nvim, telescope, nvim-notify, lualine | `nvim --version`; `lazy-lock.json` |
| Repo | `github.com/zachmshort/nvim-config`, 18 commits, last 2026-07-11. Note the account: wk and Kessik are under `zach-short` | `git remote -v`; `git log` |
| Other plugins | `coder/claudecode.nvim` is an editor integration for Claude Code. Several forks and plugins add more than one session. Tools that show working and waiting states (cove-cli, claude-manager, ccmanager) run outside Neovim. This comes from search results, not from their READMEs | web search 2026-12-06 |

The gap in other plugins is narrow but real: none of the results showed a Neovim view of the state of every running session. That view is what this module already does.

## What this is

- A plugin that a person installs with lazy.nvim. It shows the state of each Claude Code session (busy, waiting, done) and helps the person move between sessions.
- Version 1: the state in the tabline and as a statusline part, a picker of all sessions with their states, a key that goes to the next waiting session, and a notification when a session starts to wait.
- One documented way to install the Claude Code hooks.
- A README with one screenshot and a short demo recording.

## What this is not

- A chat window or a replacement for `claudecode.nvim`. That plugin connects Claude Code to the editor; this one watches sessions. The two can run together.
- A way to start sessions in tmux or on another machine.
- Dependent on wk. A wk worktree launcher is a later item.
- A change to Zach's live config before the plugin works on its own. The uncommitted changes in `~/.config/nvim` stay his.
- A portfolio page. That is a separate decision after version 1.
- A diff view or a "send selection to session" command in version 1. Both are later items.

## Options

### Where the code lives

**A. Its own repository, which the config installs like any other plugin.** For: it can have a version, a README and issues, and other people can install it. The config only gets one lazy.nvim spec. Against: two repositories to keep in step while the plugin is young, and changes take an extra step to test.

**B. Keep it in the config and publish the config.** For: no new repository. Against: nobody installs a whole config to get one feature, and the audit of 2026-12-06 found that full configs are not distinct enough to be a portfolio piece.

**C. Contribute it to an existing plugin.** For: it would reach more users at once. Against: it would follow another project's design and pace, and it would not be Zach's work to show.

### How the hooks talk to Neovim

**T1. Keep the RPC call (`--remote-expr`).** For: it works today and needs no new code. Against: one or more new processes on every tool call, it can only see sessions inside a Neovim terminal, and a stopped Neovim loses all state.

**T2. The hook writes one small state file for each session, and the plugin watches the folder.** The file holds the session id, the working directory, the PID chain, the state, the topic and the time. For: the hook only writes a file, which is cheap. The plugin can list every session on the machine, including ones in tmux. Kessik or wk could read the same files later. Against: a crashed session leaves a file behind, so the plugin must check that the PID is alive. File watching on macOS can merge or drop events, so the plugin also needs a slow poll as a backup.

**T3. The plugin runs a small socket server.** For: no files and no polling. Against: more code, a port or socket path to manage, and the hook needs a client. It solves no problem that T2 leaves open.

### How the hooks get installed

**H1. Ship a Claude Code plugin that contains the hooks.** For: one install command, and the hooks update with the plugin. Against: it is a second package to publish. That Claude Code plugins can carry hooks must be checked against the current Claude Code docs before the build; this scope did not check it.

**H2. A Neovim command that adds the hooks to `~/.claude/settings.json`.** For: one step inside the editor. Against: a plugin that edits another program's settings file is easy to get wrong, and it must merge with the hooks the person already has (Zach has hooks from wk and others in that file).

**H3. A JSON block in the README to paste.** For: no code and no surprises. Against: the person must edit the file by hand, and the hooks do not update.

### Topic tags

**Keep the Haiku call.** For: the tags are useful labels. Against: one model call for each prompt, which costs tokens and starts a full `claude` process each time.

**Use a free label.** The repository name and the branch or worktree name, for example `usdeed-admin · wk/112`. For: no cost, and with wk the branch already names the task. Against: it says less than a tag about what the session is doing.

## Dials

| Dial | Recommended default | Why |
|---|---|---|
| Colours | Link to `DiagnosticWarn`, `DiagnosticError`, `DiagnosticHint` | Works with every colour scheme; no hex values |
| Icons | Plain text (`*`, `!`, `ok`), with an option for Nerd Font icons | Emoji widths differ between terminals |
| Replace the tabline | Off; offer a tabline function and a statusline part to use | Many users have their own tabline |
| Clear done on focus | On | Same as today |
| Notify when a session waits | On, through `vim.notify` | Works with nvim-notify and without it |
| Notify again after | 120 seconds | One reminder for a forgotten session |
| Busy event | `UserPromptSubmit` and `PreToolUse` | Same as today, but busy shows before the tool runs |
| Stale session time | 30 minutes with no change and no live PID | Removes files from crashed sessions |
| State folder | `~/.cache/claude-sessions/` | Under the cache folder, not in the config |
| Picker | `vim.ui.select`, which telescope or snacks take over when present | No hard dependency |
| Topic tags | Off; the free label is the default | No cost unless the person asks for it |
| PID chain depth | 10 | Same as today |

## Hazards

- **Hook events can change.** Claude Code is still changing its hook events and their input. The plugin must ignore input it does not know, and the README must state which Claude Code version was tested.
- **`Notification` does not only mean a permission request.** It also fires when a session is idle and waiting for input. Both mean "waiting", but the notification text should not say "permission".
- **Editing `~/.claude/settings.json`** (option H2) can break the person's other hooks. Zach's file already has wk hooks that route commands through slots.
- **PID matching does not work** for a session started in tmux inside a Neovim terminal, because the tmux server is not a child of Neovim. Under T2 the session still shows in the picker, but it is not linked to a buffer.
- **The name.** A name that starts with "Claude" can look like an official Anthropic plugin. Many existing plugins do this, but a neutral name is safer.
- **Two GitHub accounts.** The config is under `zachmshort`, and wk and Kessik are under `zach-short`.
- **The demo recording** must not show private repository content or prompts.
- **Zach's uncommitted changes** in `~/.config/nvim` include this module. The build must not commit, move or delete them.

## Open questions

1. Where should the code live: option A, B or C? Recommended: A.
2. Which GitHub account? Recommended: `zach-short`, next to wk and Kessik.
3. How should the hooks talk to Neovim: T1, T2 or T3? Recommended: T2.
4. How should the hooks get installed: H1, H2 or H3? Recommended: H1 if the docs check passes, with H3 as the fallback.
5. Is the version 1 feature list correct (tabline and statusline state, picker, jump to waiting, notification)? Recommended: yes.
6. Topic tags: free label by default with Haiku tags as an option, or Haiku tags by default? Recommended: free label by default.
7. Name. Three choices in different registers:
   - Plain: `agent-status.nvim`
   - Short: `tally.nvim`
   - Descriptive: `claude-sessions.nvim` (see the name hazard)
   Recommended: the plain one.
8. Should the plugin get a page on zacharyshort.com after version 1? Recommended: yes, next to wk and Kessik, once there is a demo recording.

## Answers

Given by Zach on 2026-12-06: all eight recommendations accepted.

1. Where the code lives: A, its own repository, installed by the config with a lazy.nvim spec.
2. GitHub account: `zach-short`.
3. Transport: T2, one state file for each session in a watched folder, with a PID check and a slow poll as backup.
4. Hook install: H1, a Claude Code plugin that carries the hooks, if the current Claude Code docs confirm that plugins can carry hooks. H3, a README block to paste, is the fallback.
5. Version 1: state in the tabline and as a statusline part, a picker, a key to the next waiting session, and a notification.
6. Labels: repository and branch by default; Haiku topic tags as an option that is off by default.
7. Name: `agent-status.nvim`.
8. A page on zacharyshort.com after version 1, once there is a demo recording.
