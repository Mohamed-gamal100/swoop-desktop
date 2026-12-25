# Swoop

A desktop assistant that **sees your whole screen — every window, not one browser tab — and does what you tell it by voice.**

Say "scroll down", "switch to the invoice window", "open Chrome", "type hello", and it happens straight away. No confirmation dialogs. Nothing is sent anywhere: there is no account, no API key and no card.

![Swoop running: live view of the whole desktop, the voice command in the log, and the always-on-top "Swoop is watching" indicator](swoop-verification.png)

The screenshot above is a real run on Linux: the panel on the left is Swoop, the window on the right is a separate app, and Swoop scrolled it after a spoken command.

---

## Run it

**Windows: double-click `fix-swoop.bat`. That is the whole instruction.**

(`fix-swoop.bat` and `start-swoop.bat` are the same file under two names; either one works.)

No Node.js, no npm, no commands to type, no admin rights, nothing installed system-wide. The first time, it downloads Swoop's engine (Electron, about 130 MB, needs internet) into your own user folder and starts the app; after that it starts straight away, offline. The window stays open and prints what it is doing, and if something fails it prints one sentence saying what.

Where the engine goes: if the folder already has `node_modules\electron`, it goes into `node_modules\electron\dist` with a `path.txt` beside it, which is exactly where the app expects it. If there is no `node_modules` at all, it goes into `%LOCALAPPDATA%\Swoop\electron` instead. Deleting whichever folder it used just means the next double-click downloads it again.

Why it works this way: current npm versions refuse to run the install scripts a package needs to fetch Electron's binary, so `npm install` finishes without it and the app dies with *"Electron failed to install correctly"*. `fix-swoop.bat` downloads the same official Electron build straight from the Electron project and unpacks it where the app expects it, so npm is not in the path at all.

Already have the v0.2.2 folder? Drop `fix-swoop.bat` into it and double-click that. It repairs that copy in place.

`run-windows.bat` still exists and now just runs the same launcher, so old instructions keep working. `fix-swoop.txt` is the same repair as a plain text page you can open in Notepad.

**Linux** (X11), or for development:

```
npm install
npm start
```

### If it does not start on Windows

- **"Swoop could not reach the internet to download its engine."** No connection, a proxy, or a firewall blocked the download. Fix the connection and double-click `start-swoop.bat` again. It also tries a second mirror if GitHub is blocked.
- **The window flashes and closes.** The launcher now stays open and prints `swoop-startup.log`, the last thing the app wrote before it died. Send that text. If it says *another Swoop is already running*, a leftover copy is holding the app: end the `electron` task in Task Manager and start again.
- **"The engine download did not finish."** Double-click again. A half-finished download is thrown away and fetched cleanly. If it fails twice, send a photo of the window.
- **A window opens but nothing happens when you press Start.** The log line in the panel says why: no screens returned, or an empty screen picture. That is usually a locked or disconnected session.
- Windows 10 or newer is required (Electron 38 does not run on Windows 7/8).
- `npm install` and `npm start` still work for development, but they are not needed to run Swoop on Windows.

## Using it

1. Press **Start seeing my screen**. A red **REC** badge appears in the panel and a small "Swoop is watching" bar floats on top of every window. Press **Stop** and both go away.
2. Hold **Ctrl+Alt+Space** (or the big *Hold to talk* button), say the command, and let go. On Windows the built-in engine listens continuously while it is on; on the whisper path it listens for about 12 seconds at most and stops when you go quiet.
3. **Ctrl+Alt+X** stops everything at once: capture off, listening off, nothing pending.

If another app already owns **Ctrl+Alt+Space** (Zoom, Discord and PowerToys all grab it), Swoop does not give up: it tries **Ctrl+Shift+Space**, then **Ctrl+Alt+M**, then **Ctrl+Alt+V**, takes the first key that is actually free, and says which one in the log and in the chip above the button. If every one of them is taken, the *Hold to talk* button turns amber and reads *Hold to talk (no hotkey, use this button)*, because the button needs no hotkey at all.

To choose your own keys, put them in `%USERPROFILE%\.swoop\config.json` (`~/.swoop/config.json` on Linux) and start Swoop again:

```json
{
  "talkHotkey": "Ctrl+Alt+J",
  "stopHotkey": "Ctrl+Alt+X"
}
```

Any Electron accelerator works (`Ctrl`, `Alt`, `Shift`, `F1`-`F24`). A key that is already taken is skipped and the next free one is used, so a bad value can never leave you without a way to talk.

You can also type a command in the box at the bottom and press Enter. Typing and the text box are always available, even when no microphone engine is set up.

### What it understands

| You say (English) | You say (Arabic) | It does |
|---|---|---|
| scroll down 5 | انزل تحت ٥ | scrolls the window under the mouse |
| scroll up | اطلع فوق | scrolls up |
| switch to Chrome | روح لنافذة كروم | brings that window to the front |
| open calculator | افتح الحاسبة | opens the app (on Windows: `calc`) |
| type hello world | اكتب hello world | types into whatever has focus |
| press ctrl+t | دوس ctrl+t | presses the key combo |
| click at 640 300 | دوس عند ٦٤٠ ٣٠٠ | clicks that point on screen |
| delete C:\Users\me\old.txt | امسح C:\Users\me\old.txt | deletes it — but see the undo bin below |
| undo | رجّع | puts the last deleted/overwritten thing back |
| stop | قف | stops everything |

Anything it does not recognise is refused and shown as *blocked* in the log. It does not guess.

Two details worth knowing:

- **Typing keeps your words exactly.** What follows "type" / "اكتب" is sent as-is, including Arabic letters, capitals and punctuation. The command words themselves are still read loosely, so Arabic spelling variants of the command are recognised.
- **Click coordinates are physical screen pixels.** On a Windows display scaled above 100% (Settings → Display → Scale), multiply what you measure on screen by the scale factor. The log prints the factor at start-up when it is not 100%.

### Safety, without asking you every time

You said no confirmation dialogs, so there are none. Because of that:

- **A spoken command can act in another app.** There is no confirm step, so a phrase it understands can send a message, submit a form, or pay for something in whatever window is in front. The allowlist limits *how* it acts, not what that does inside another program.
- **The undo bin only covers files.** Deletes and overwrites are reversible for 30 seconds. Nothing else is: a click, a typed message or a submitted form cannot be undone by Swoop.

What it does have:

- **Always-visible Stop**, plus the **Ctrl+Alt+X** global hotkey that kills capture and listening even when Swoop is behind another window.
- **Live action log** — every action appears in the panel as it runs, with the exact words it heard.
- **30-second undo bin** — deletes and file overwrites are kept for 30 seconds with an **Undo** button on the log line. After 30 seconds the copy is purged.
- **Capture is opt-in** and can be switched off at any moment. Nothing is recorded to disk and no screenshot is ever uploaded.
- **Fixed allowlist** — the program can only scroll, click, type, press keys, switch windows, open apps, and delete/overwrite files (through the undo bin). It cannot run shell commands, install anything, or reach the network. This is enforced where the action runs, not only in the interface.

## Voice setup

Swoop checks what your machine can actually do at start-up and says so in the log. It picks the best engine it can find:

| Machine | Engine | Notes |
|---|---|---|
| Windows 10/11 | Built into Windows | Free, offline, nothing to install. Uses the Windows speech recogniser, which only exists for a fixed set of languages: English (US/UK), German, Spanish, French, Japanese, and Chinese. **Arabic is not one of them.** If Windows has no speech language installed, Swoop says so and falls back to typed commands. |
| Linux, or Arabic on any system | `whisper.cpp` | Free and offline, and the only route that understands Arabic well. See below. |
| Neither | the text box | Still fully usable, just typed instead of spoken. |

Windows speech is reported, not assumed: at start-up Swoop asks the Windows engine which languages it has, whether it can open a microphone, and logs the answer. If the microphone is blocked by Windows privacy settings, that appears in the log as a sentence instead of a button that silently does nothing.

### Arabic voice on Windows: one click

Double-click **`setup-arabic-voice.bat`** in the Swoop folder. It:

- downloads whisper.cpp (release v1.9.2, the 64-bit Windows build) and a speech model that understands Arabic,
- puts both in `%USERPROFILE%\.swoop\whisper` (about 490 MB with the default model),
- writes `%USERPROFILE%\.swoop\config.json` for you, keeping whatever else is already in that file,
- checks that the program really starts and transcribes, and prints the whisper.cpp version it found.

It needs internet once, takes a few minutes, asks for no admin rights, and writes nothing outside your own user folder. Then start Swoop again with `run-windows.bat`. The first lines of the log should say `Microphone: whisper.cpp`.

| Command | Model | Download | Notes |
|---|---|---|---|
| `setup-arabic-voice.bat` | `ggml-small.bin` | 465 MB | the default, and the accuracy to use for Arabic |
| `setup-arabic-voice.bat small-q5_1` | `ggml-small-q5_1.bin` | 181 MB | smaller download, slightly less accurate |
| `setup-arabic-voice.bat base` | `ggml-base.bin` | 141 MB | fastest, noticeably rougher on Egyptian Arabic |

If Windows is missing the Microsoft Visual C++ runtime that whisper.cpp needs, the script stops before the big download and gives you the one Microsoft link to install it. Everything else it needs, it brings with it.

### Adding whisper.cpp by hand (free, offline, understands Egyptian Arabic well)

1. Download a release from <https://github.com/ggerganov/whisper.cpp/releases> and a model file, for example `ggml-base.bin` or `ggml-small.bin` (smaller = faster, bigger = more accurate).
2. Create `~/.swoop/config.json` (`C:\Users\<you>\.swoop\config.json` on Windows):

```json
{
  "whisperBin": "C:/Users/me/whisper/whisper-cli.exe",
  "whisperModel": "C:/Users/me/whisper/ggml-small.bin"
}
```

On Windows use `whisper-cli.exe` and either forward slashes or double backslashes. Restart Swoop; the log line at start-up names the engine it picked.

### Optional local model

If you ever install [Ollama](https://ollama.com) (free, local, no card), Swoop keeps working exactly the same; the rules engine is the default and needs nothing. No cloud model, no key.

## What was actually tested

Tested for real on Linux (X11), in a virtual display:

- It captured the whole desktop (all three windows on screen) and showed the live view in the panel.
- A spoken command went in as real audio, was turned into text, and **scrolled a different application's window** (scroll position 0 → 480).
- It **switched focus** to that window, and **clicked** at a screen coordinate.
- It **deleted a file**, showed *Undo 30s*, and the Undo button put the file back with its contents.
- The **Ctrl+Alt+X** global hotkey stopped capture and listening.
- The hotkey fallback: with `Ctrl+Alt+Space` and `Ctrl+Shift+Space` deliberately taken by another process, Swoop registered `Ctrl+Alt+M` and said so in the log and in the panel; with every candidate taken, it showed the amber *Hold to talk (no hotkey, use this button)* state.
- 30 automated tests pass (`npm test`).

Not tested, and you should know it:

- **Windows has never been run.** The Windows input and speech code has been read line by line and repaired (see the list below), but no one has executed it on a Windows machine yet. The first run on yours is the real test, and the app now prints what it is doing so a failure is visible.
- **No real microphone on the test machine**, so speech recognition was exercised with recorded audio through the same code path, not by talking to it.
- **Wayland on Linux** is not supported by the input path; use an X11 session (the default on most distros, and you can pick "Xorg" at the login screen).
- **The one-click Arabic setup has not run on Windows.** Its PowerShell script was dry-run on Linux: the download, the unpack, the config write and the JSON read-back ran for real against the live whisper.cpp release and model, and the same argument line was run against the downloaded model. The parts only Windows can exercise are the `.bat` launcher, the Visual C++ check and the start of `whisper-cli.exe`.

### New in v0.2.7

- **A startup crash now names itself.** Every one of Swoop's own files is loaded inside a guard: if one is missing or broken the app writes the module name and the stack to `swoop-startup.log`, shows a dialog saying which file, and exits instead of vanishing. A syntax error in `main.js` still goes to Electron's own dialog, and the launcher captures that text too.
- **The launcher always leaves a trace.** `swoop-start-log.txt` in the folder records the time, the folder, the engine path, the launch and the outcome, on every run, successful or not.
- **"It closed and nothing happened" now has an answer.** Swoop runs one copy at a time. If a copy from before is still running without a window, the new one closes at once, and the launcher now spots that, prints `swoop-startup.log`, and tells you to end the `electron` task in Task Manager and try again, instead of closing silently.
- Verified against the upgrade path that broke: a working v0.2.4 folder with a v0.2.2 `node_modules` was updated to the new build and still launched, and a fresh unzip launches too.

### New in v0.2.6

- **It does what you ask, not only what was on a list.** The fixed list of allowed actions is gone. Swoop now opens apps by name (resolved the way Windows resolves them, so "open chrome" and "open calculator" both work), opens a URL or a folder, switches to a named window, maximizes it, closes it, minimizes everything, locks the screen, types, clicks, scrolls, deletes and writes files with the undo bin, and runs a command you say on purpose with "run ...". If the words do not match a known action, the log says so plainly instead of failing silently.
- **One thing is still refused, on purpose:** commands that would wreck the machine itself (formatting a drive, deleting the Windows folder, disabling Defender, wiping the event log). Those are refused before anything runs, with the reason in the log. Everything else on your own PC is your call.
- **A bug fix that was breaking window commands:** "minimize all windows" used to be read as "switch to window 's'" because the word *window* started the rule. Window switching now needs a verb, and minimize/maximize/close are their own actions.
- **Arabic and English are treated the same**, including "اقفل كروم", "صغر كل النوافذ", "كبر كروم".
- The Windows helper gained the matching system actions (start menu, minimize all, maximize, close, and a proper app resolver), and every failure names what it tried.

### New in v0.2.5

- **A startup crash can no longer be silent.** The app writes `swoop-startup.log` next to itself (or in `%TEMP%` if that folder is read-only) with one line per milestone: main.js loaded, single-instance lock, Electron ready, windows created, hotkeys, startup finished. The launcher waits five seconds after starting it; if no Swoop process is alive it prints that log and the launcher's own output, and holds the window open. An uncaught exception now also shows a dialog and is written to the same log.
- **One window at a time, without the mystery.** Double-clicking again while Swoop is running brings the existing window forward instead of doing nothing. If a leftover copy is holding the app, the launcher says so, names the process, and tells you to end it in Task Manager.
- **The build is self-consistent with an old `node_modules`.** v0.2.4's app was tested on top of the v0.2.2 `node_modules` tree, which is exactly what happens when you unzip a new version over an old folder: no new dependency, no `require` of anything that is not in the archive.

### New in v0.2.4

- **The push-to-talk hotkey is no longer a single point of failure.** Swoop used to try `Ctrl+Alt+Space` once and, if another app owned it, register nothing and quietly do nothing when you pressed it. It now walks a list (`Ctrl+Alt+Space`, `Ctrl+Shift+Space`, `Ctrl+Alt+M`, `Ctrl+Alt+V`), keeps the first free one, and says in plain words which key it took and what to do if none were free.
- **Hotkeys are configurable** in `~/.swoop/config.json`: `talkHotkey` and `stopHotkey`. The panel shows the key that actually registered, not a hardcoded one.
- **When no hotkey is free, the *Hold to talk* button turns amber** and renames itself to *Hold to talk (no hotkey, use this button)*.
- **Arabic is used when it is set up.** A configured whisper.cpp is now preferred over Windows speech, instead of being ignored on Windows. When only Windows speech is available the log says in one sentence that it has no Arabic and points at `setup-arabic-voice.bat`.
- **Nothing fails silently any more.** Every call from the panel to the app now runs through one guarded path: a failure comes back as a line in the action log with the real message instead of a click that does nothing. The panel also reports its own script errors and unhandled rejections into the same log, and a typed command echoes *Sent: "…"* the moment you press Enter or Go, so you can see whether it left the panel at all.
- **The panel says when the link is live**: the first log line reads *Panel connected to Swoop v0.2.4. Typing and voice both travel over this link.* If that line is missing, the problem is the link, not the microphone.
- `update-swoop.bat`: one double-click pulls the newest version from this repo over the folder and starts it.
- 39 automated tests (9 new ones cover the hotkey fallback).

### New in v0.2.3

- **`start-swoop.bat`: one double-click, no npm, no Node.js.** It fetches the Electron engine itself, unpacks it into `%LOCALAPPDATA%\Swoop\electron`, checks the program file is really there, and starts Swoop. This fixes the install that npm 11 breaks: npm now refuses to run Electron's install script, so the binary never downloaded and the app failed with *"Electron failed to install correctly"*.
- `run-windows.bat` now hands over to `start-swoop.bat`.
- `package.json`: Electron pinned to `38.8.6` (was a `^38.2.2` range), version bumped to 0.2.3.
- Nothing in the app itself changed.

### New in v0.2.2

- `setup-arabic-voice.bat` and `setup-arabic-voice.ps1`: the one-click Arabic voice setup described above. No other code changed.

### Windows fixes in v0.2.1

These were all found by reading the code, since there is no Windows machine here:

1. **Typing Arabic was destroyed.** The old typing path sent one byte per character, so anything above U+00FF arrived as garbage. Typing now goes through `SendInput` with Unicode code units, so Arabic, accents and emoji come out intact.
2. **"Ready" was treated as a spoken command.** The speech helper printed `READY` on stdout and every stdout line was executed, so the first thing Swoop "heard" was the word READY. There is now a small protocol: only `TEXT:` lines are commands.
3. **Arabic from the microphone came back as `???`.** The speech helper wrote its output in the console code page. It now writes UTF-8 and the app decodes UTF-8.
4. **The microphone could die silently.** If the speech process failed (no recogniser, no microphone, privacy switch off), the app still showed "listening" and nothing happened. Start-up now probes the Windows engine and logs the real reason, and the listening state turns off when the process dies.
5. **Wrong apps on Windows.** Spoken names were Linux names: "open Chrome" ran `google-chrome`, "open calculator" ran `gnome-calculator`, "files" ran `xdg-open .`. Each now resolves to the Windows equivalent (`chrome`, `calc`, `explorer`, `cmd`).
6. **Every PowerShell action blocked the whole app** for 1–3 seconds (the window froze). Input actions are now asynchronous.
7. **Text reached PowerShell through command-line quoting.** Quotes, newlines, leading dashes and non-Latin text could be mangled or read as a parameter. Text, window titles and app names are now passed base64-encoded.
8. **PowerShell errors were unreadable.** The helper now prints one clean line and the log shows it verbatim, e.g. `no open window matching 'chrome'`.
9. **Keys that did nothing:** F1–F12, Delete, Insert, Home and End were not in the key map, and horizontal scroll went the wrong way. Both fixed.
10. **Clicks landed in the wrong place on a scaled display** (125%/150% is the default on many laptops). The helper is now DPI-aware, and the log tells you the scale factor.
11. **Screen capture could pick the wrong monitor**, or return nothing without saying so. It now matches the primary display properly and logs a readable reason when the screen or its picture is missing.
12. **The launcher closed instantly on any error.** `run-windows.bat` now checks for Node.js, reports a failed `npm install`, keeps the window open, and runs Electron from `node_modules` instead of `npx`.
13. **Typed text and file paths were being "normalised"**: the planner folded Arabic letters (ة→ه, أ→ا) and lower-cased the sentence, so typing Arabic or deleting `صورة.jpg` acted on the wrong text. Free text is now taken from the sentence as spoken.

Still unverified on Windows: the real click/type/scroll into a third-party app, whether the Windows recogniser handles your accent, and the exact behaviour when Windows speech is present but no Arabic pack exists (there is no Arabic pack to install — that is why the README points Arabic at whisper).

## Running it on a server later

The app is a normal desktop program, so it needs a desktop session. On the old Lenovo you want to turn into a server, run it inside the graphical session (or over VNC / X11 forwarding). It does not need a GPU and stays under about 300 MB of RAM.

## Files

```
main.js            app window, capture loop, action log, hotkey wiring, undo wiring
src/hotkeys.js     picks a global hotkey that is actually free, and says which one
src/planner.js     turns a sentence into actions (English + Egyptian Arabic)
src/actions.js     the allowlist and the per-platform input code
src/trash.js       the 30-second undo bin
src/speech.js      Windows speech / whisper.cpp / audio handling
renderer/          the panel and the floating "watching" indicator
scripts/           win-input.ps1, win-speech.ps1 (Windows)
test/              30 automated tests
start-swoop.bat    Windows launcher: one double-click, downloads the engine itself, starts Swoop
run-windows.bat    old name for the launcher; now runs start-swoop.bat
update-swoop.bat   pulls the newest version from the repo over this folder, then starts it
swoop-runtime.ps1  what start-swoop.bat runs: downloads and unpacks the Electron engine
setup-arabic-voice.bat  one-click Arabic voice setup for Windows (whisper.cpp + model)
setup-arabic-voice.ps1  what that .bat runs: downloads, configures, verifies
```

MIT licensed. Written from scratch; no code from any other project.
