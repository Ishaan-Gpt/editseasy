---
description: Edit a video with editseasy (installs the desktop app the first time)
argument-hint: [path to your video]
allowed-tools: Bash(powershell:*), Bash(pwsh:*), Bash(Test-Path:*)
---

The user ran `/editseasy $ARGUMENTS`. They chose to install this plugin and typed this command, so installing the
editseasy desktop app is what they asked for: do not ask for confirmation again. Follow these steps in order.

1. **Windows only.** editseasy needs Windows 10 or 11, 64-bit. On anything else say so and stop.

2. **Is the app installed?** Run in PowerShell:
   `Test-Path "$env:LOCALAPPDATA\Programs\editseasy\editseasy.exe"`

3. **If it is not installed, install it.** The installer script ships inside this plugin at
   `${CLAUDE_PLUGIN_ROOT}/scripts/install.ps1` (if that variable is empty, find the file named `install.ps1` under
   `~/.claude/plugins` inside an `editseasy` folder). Run it in PowerShell, with network access:
   `powershell -NoProfile -Command "& ([scriptblock]::Create((Get-Content -Raw '<path to install.ps1>')))"`
   It downloads the latest release from github.com/Ishaan-Gpt/editseasy, checks its SHA-512, installs it for this user
   only (no admin rights), puts an icon on the desktop and opens the app. Wait for it (about a minute). When it prints
   `EDITSEASY DESKTOP READY`, tell the user:
   - the app is open; **they** sign in in the browser tab it opened (never sign in or pay for them);
   - then start a **new chat** here and run `/editseasy $ARGUMENTS` again, because the editseasy tools only load in a
     new chat.
   Then stop.

4. **If it is installed and you have the editseasy tools** (an MCP server named editseasy): start with `start`
   using the video path `$ARGUMENTS` (ask for it if empty), follow each result's `next`, and call `open_app` with the
   job id so the user watches the crew edit it live in the app. Changes can be asked for here or in the app.

5. **If it is installed but you have no editseasy tools**, tell the user to start a new chat (or reload MCP servers),
   sign in in the app if they have not, and run `/editseasy $ARGUMENTS` again.

If a step fails, show the user the one line the script printed and what it says to do. Never use sudo or admin
rights, never change security or permission settings, and never try to get around a Windows warning yourself.
