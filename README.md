# Swoop

A desktop assistant that **sees your whole screen — every window, not one browser tab — and does what you tell it by voice.**

Say "scroll down", "switch to the invoice window", "open Chrome", "type hello", and it happens straight away. No confirmation dialogs. Nothing is sent anywhere: there is no account, no API key and no card.

![Swoop running: live view of the whole desktop, the voice command in the log, and the always-on-top "Swoop is watching" indicator](swoop-verification.png)

The screenshot above is a real run on Linux: the panel on the left is Swoop, the window on the right is a separate app, and Swoop scrolled it after a spoken command.

---

## Run it

You need [Node.js](https://nodejs.org) 20 or newer (free). Then, in the folder you unzipped:

**Windows** — double-click `run-windows.bat`, or in a terminal:

```
npm install
npm start
```

**Linux** (X11):

```
npm install
npm start
```

The first `npm install` downloads Electron once (about 100 MB) and needs internet. After that it runs offline.

## Using it

1. Press **Start seeing my screen**. A red **REC** badge appears in the panel and a small "Swoop is watching" bar floats on top of every window. Press **Stop** and both go away.
2. Hold **Ctrl+Alt+Space** (or the big *Hold to talk* button), say the command, and let go. It listens for about 12 seconds at most and stops by itself when you go quiet.
3. **Ctrl+Alt+X** stops everything at once: capture off, listening off, nothing pending.

You can also type a command in the box at the bottom and press Enter.

### What it understands

| You say (English) | You say (Arabic) | It does |
|---|---|---|
| scroll down 5 | انزل تحت ٥ | scrolls the window under the mouse |
| scroll up | اطلع فوق | scrolls up |
| switch to Chrome | روح لنافذة كروم | brings that window to the front |
| open calculator | افتح الحاسبة | opens the app |
| type hello world | اكتب hello world | types into whatever has focus |
| press ctrl+t | دوس ctrl+t | presses the key combo |
| click at 640 300 | دوس عند ٦٤٠ ٣٠٠ | clicks that point on screen |
| delete /home/me/old.txt | امسح /home/me/old.txt | deletes it — but see the undo bin below |
| undo | رجّع | puts the last deleted/overwritten thing back |
| stop | قف | stops everything |

Anything it does not recognise is refused and shown as *blocked* in the log. It does not guess.

### Safety, without asking you every time

You said no confirmation dialogs, so there are none. Instead:

- **Always-visible Stop**, plus the **Ctrl+Alt+X** global hotkey that kills capture and pending actions even when Swoop is behind another window.
- **Live action log** — every action appears in the panel as it runs, with the exact words it heard.
- **30-second undo bin** — deletes and file overwrites are kept for 30 seconds with an **Undo** button on the log line. After 30 seconds the copy is purged.
- **Capture is opt-in** and can be switched off at any moment. Nothing is recorded to disk and no screenshot is ever uploaded.
- **Fixed allowlist** — the program can only scroll, click, type, press keys, switch windows, open apps, and delete/overwrite files (through the undo bin). It cannot run shell commands, install anything, or reach the network.

## Voice setup

Swoop picks the best engine it can find on your machine:

| Machine | Engine | Notes |
|---|---|---|
| Windows 10/11 | Built into Windows | Free, offline, nothing to install. Recognises the languages installed in Windows. English works out of the box; for Arabic add the Arabic speech language pack in Windows Settings → Time & language → Language. |
| Linux, or better Arabic accuracy on Windows | `whisper.cpp` | Free and offline. See below. |
| Neither | the text box | Still fully usable, just typed instead of spoken. |

### Adding whisper.cpp (free, offline, understands Egyptian Arabic well)

1. Download a release from <https://github.com/ggerganov/whisper.cpp/releases> and a model file, for example `ggml-base.bin` or `ggml-small.bin` (smaller = faster, bigger = more accurate).
2. Create `~/.swoop/config.json` (`C:\Users\<you>\.swoop\config.json` on Windows):

```json
{
  "whisperBin": "/full/path/to/whisper-cli",
  "whisperModel": "/full/path/to/ggml-small.bin"
}
```

On Windows use `whisper-cli.exe` and double backslashes in the paths, or forward slashes.

### Optional local model

If you ever install [Ollama](https://ollama.com) (free, local, no card), Swoop keeps working exactly the same; the rules engine is the default and needs nothing. No cloud model, no key.

## What was actually tested

Tested for real on Linux (X11), in a virtual display:

- It captured the whole desktop (all three windows on screen) and showed the live view in the panel.
- A spoken command went in as real audio, was turned into text, and **scrolled a different application's window** (scroll position 0 → 480).
- It **switched focus** to that window, and **clicked** at a screen coordinate.
- It **deleted a file**, showed *Undo 30s*, and the Undo button put the file back with its contents.
- The **Ctrl+Alt+X** global hotkey stopped capture and listening.
- 22 automated tests pass (`npm test`).

Not tested here, and you should know it:

- **Windows was not run.** The Windows input and speech scripts are written and reviewed but never executed on a Windows machine. Treat the first Windows run as a test.
- **No real microphone in the test machine**, so speech recognition itself was exercised with recorded audio fed through the same code path, not by talking to it. The first time you speak to it on your own machine is the real test.
- **Wayland on Linux** is not supported by the input path; use an X11 session (the default on most distros, and you can pick "Xorg" at the login screen).

## Running it on a server later

The app is a normal desktop program, so it needs a desktop session. On the old Lenovo you want to turn into a server, run it inside the graphical session (or over VNC / X11 forwarding). It does not need a GPU and stays under about 300 MB of RAM.

## Files

```
main.js            app window, capture loop, action log, hotkeys, undo wiring
src/planner.js     turns a sentence into actions (English + Egyptian Arabic)
src/actions.js     the allowlist and the per-platform input code
src/trash.js       the 30-second undo bin
src/speech.js      Windows speech / whisper.cpp / audio handling
renderer/          the panel and the floating "watching" indicator
scripts/           win-input.ps1, win-speech.ps1 (Windows)
test/              22 automated tests
```

MIT licensed. Written from scratch; no code from any other project.
