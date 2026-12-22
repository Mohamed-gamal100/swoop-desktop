# Swoop Desktop

Swoop is an early desktop screen assistant for Windows and Linux. You choose a display and explicitly start capture. It can make one plain-language suggestion at a time. It never types, clicks, or scrolls unless you review that suggestion and press **Confirm this action**. The app hides before applying the confirmed step, then returns. A red **CAPTURING DESKTOP** indicator and Stop button stay visible while capture is active.

In the private GitHub repository, the full source is bundled in `swoop-source.zip`. Download and extract it, then follow the commands below. If you already have the extracted source folder, start at "Run from source".

**Name:** Swoop is short and memorable, with the same quick, aerial feel as Skydive without reusing the linked project's name.

Swoop is an independent implementation. It does not copy or bundle Freefall code and is not affiliated with Freefall or OpenAI.

![Swoop capturing a local test desktop with a single action proposal awaiting confirmation](swoop-working.png)

## What works in this prototype

- Electron desktop app. Windows and Linux are the first targets.
- Choose a screen from the app's screen list. Sharing a display includes all visible windows on that display. You can stop capture from the app at any time or press Escape while the app is focused.
- The app captures only after you click **Start capture**. It displays a red status while active. It does not save screenshots or action history.
- Offline rules work with no model, API key, payment, or network. They understand simple commands: `scroll down`, `scroll up`, `click 450, 300`, and `type hello`.
- Optional vision suggestions through an Ollama model you run yourself. The default endpoint is local: `http://127.0.0.1:11434/api/chat`. The screenshot is sent only after you click Analyze. Remote endpoints require HTTPS and an extra confirmation.
- One action per proposal. Clicks, scrolling and typing all wait for a separate on-screen confirmation. It does not press Enter or run a sequence. The action filter blocks other action types and password-like text.
- Voice input through the built-in browser Speech Recognition API when Electron/Chromium supports it. It may use the browser's speech service; typed input is the fallback.

## Important limits

- This is not audited security software. A desktop screenshot can include private information. Do not analyze password, banking, payment, private email or other sensitive screens.
- A click can submit, send, delete, or pay if it lands on the wrong control. The screenshot shows the suggested click point and the app requires your confirmation, but it cannot reliably identify every high-risk UI. Review the screenshot and point carefully.
- Typing goes to the previously focused desktop app after Swoop hides. Make sure the target window and text field are correct. Swoop never presses Enter, but a site may save text automatically.
- Offline rules do not understand the screenshot. For vision, connect your own local Ollama vision model. No paid API key is supported or required.
- Linux input control requires an X11 desktop and `xdotool`. Wayland capture may work, but input automation is not implemented for Wayland.
- Windows capture and input are implemented but could not be exercised in this Linux environment. macOS support is not included in this first build.
- The app is a desktop program, not a headless service. Hosting the GUI on a server does not make it a remote screen agent. You can run an Ollama model on a server you control, then explicitly configure Swoop to send screenshots there over HTTPS.

## Hardware and software

- Windows 10/11 or a Linux desktop with X11 for complete capture-and-input use. A monitor or desktop session is required. A microphone is optional.
- A normal laptop/desktop is enough for offline rules. The local service does not need a GPU.
- For vision suggestions, install Ollama and a vision-capable model. Model memory and speed depend on the model; check its own requirements. A GPU is optional but may speed up larger models.
- Node.js 20+ and npm are needed to run from source. The built app does not need Node installed.
- Linux input needs `xdotool` (`sudo apt install xdotool` on Debian/Ubuntu). The app does not request root access.

## Run from source

Install Node.js 20+ and Git. Clone the private repository, open a terminal in the folder, then run:

```sh
npm install
npm test
npm start
```

### Linux

```sh
sudo apt install xdotool
npm install
npm test
npm start
```

Start an X11 desktop session first. Click **Refresh**, choose a screen, press **Start capture**, and use **Analyze screen**. Keep the app open for the red capture indicator; the screenshot is refreshed with Swoop temporarily hidden.

### Windows PowerShell

```powershell
npm install
npm test
npm start
```

The app uses Windows input APIs through a fixed PowerShell helper. Do not run Swoop as Administrator. Windows capture/input still needs testing on an actual Windows machine.

## Prepare a runnable desktop folder

For a folder that includes the Electron runtime and does not need Node installed on the target laptop, run:

```sh
npm run package:folder
```

On Linux, run `dist/Swoop/Swoop`. On Windows, run `dist\\Swoop\\Swoop.exe`. The output is a portable app folder, not an installer. Move or copy the whole folder together. Linux still needs `xdotool` and an X11 session. This script only packages Windows or Linux when run on that same operating system; the Windows folder has not been runtime-tested in this environment.

## Optional local vision model

Install Ollama and a vision-capable model using Ollama's official instructions. Start the local Ollama service, open Swoop, select **Ollama vision model**, and use the model name shown by `ollama list`. The default endpoint is local. No API key or paid service is involved.

Swoop sends the screenshot and your request to the configured Ollama endpoint only after you click **Analyze screen**. For any endpoint outside your own computer, use HTTPS, select the remote-consent checkbox, and make sure it is behind a private network or access control. Do not expose an unauthenticated model server to the internet.

## Server use

The screen capture and input control must run on the laptop with an active desktop session. The app cannot run its GUI headlessly as a screen agent on a server. If you want a model on your own server, host Ollama there behind HTTPS/private access, then configure that endpoint in Swoop. Screenshots leave the laptop only after Analyze and go to that endpoint.

## Safety design

- Capture requires a start click and stays visibly marked; Stop ends it.
- A proposal contains one action. The main process stores it in memory and requires a one-time confirmation token. The token expires after 90 seconds and is discarded after use or cancel.
- The main process independently checks action type, coordinates, text length, and blocked input before using OS automation.
- No automatic sequences, Enter key, browser session capture, credentials, app logins, telemetry, screenshot files, or stored prompts.
- Model output and all screen content are treated as untrusted. The action allowlist is enforced again outside the renderer.

## Tests

```sh
npm test
```

Tests cover offline suggestions and action validation. They do not replace real Windows/Wayland testing or a security audit.
