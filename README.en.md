<p align="center"><img src="docs/icon.png" width="128" alt=""></p>

# Ventana

**Windows 11 on your Mac in one click.** · [Español](README.md)

Ventana (“window” in Spanish) takes a Windows 11 virtual machine in [UTM](https://mac.getutm.app) and tunes it to feel like any other Mac app:

- **Opens in one click.** An app named after your Windows starts it directly. UTM works behind the scenes, with no Dock icon and no extra windows.
- **The mouse reaches the whole screen** without capturing it or pressing Control + Option.
- **Uses your Mac's GPU.** Installs UTM's DirectX driver (on top of Metal) instead of drawing everything on the CPU.
- **Looks sharp.** Retina resolution that follows the window size.
- **Closes by itself.** When Windows shuts down, UTM and the app close too.

Ventana does not include Windows, a license or UTM.

> **New project, tested on a single Mac:** MacBook Air M4, macOS 27.2.1, UTM 5.0.9 and Windows 11 ARM (build 26300). The full installation and `undo --restore` were tested there on a freshly installed Windows, and the same settings are in daily use. The line that installs UTM and the rest was tested in parts, not on a brand-new Mac. It may fail on other machines: back up the files you have in Windows first.

## What you need

- A Mac with Apple silicon (M1 or later) and macOS 14 or later.
- Room for Windows, if you do not have it yet. It takes up about 30 GB on the test Mac.
- A Windows 11 license.

## Installation

Open the **Terminal** app, paste this line and press Return:

```bash
/bin/zsh -c "$(curl -fsSL https://raw.githubusercontent.com/enriqueleonardorivera-create/ventana/main/install.sh)"
```

1. **It installs what is missing**, asking first: Apple's command line tools, Rosetta and [UTM](https://mac.getutm.app).
2. **If you do not have Windows, it explains how to add it.** Ventana cannot include it, because it belongs to Microsoft. Follow [UTM's guide](https://docs.getutm.app/guides/windows/), leave **Install drivers and SPICE tools** checked and, once you reach the Windows desktop, paste the same line again.
3. **It makes a backup and tunes Windows.** This takes about 5 minutes. Windows shuts down and starts by itself a few times.

macOS asks whether Terminal can control UTM: choose **Allow**.

When it finishes, find your Windows in Applications or Spotlight, and drag it to the Dock if you like. macOS asks for the permission again, this time for the new app.

If everything looks tiny in full screen, run this with Windows open and in full screen:

```bash
~/Ventana/ventana scale 200
```

To update Ventana, paste the installation line again.

### Let Claude install it for you

If you use [Claude Code](https://claude.com/claude-code) on your Mac (the **Code** tab of the Claude app, or Terminal), ask for it like this:

> Install Ventana on this Mac. Follow the CLAUDE.md file in https://github.com/enriqueleonardorivera-create/ventana

You can also download the ZIP from GitHub's **Code** button, open that folder in Claude Code and say “install this”.

Claude checks what is missing, asks you before touching your Windows and runs the installation. Your part is to give the permissions macOS asks for, accept the licenses and have Windows installed; if you do not have it, Claude guides you.

A regular Claude chat, on the web or on your phone, cannot do this because it has no access to your Mac.

<details>
<summary>Install it by hand, without <code>install.sh</code></summary>

You need UTM 5.0.9 or later in Applications, Windows 11 ARM installed in UTM, Apple's command line tools (`xcode-select --install`) and Rosetta (`softwareupdate --install-rosetta`).

```bash
git clone https://github.com/enriqueleonardorivera-create/ventana.git
cd ventana
./ventana install
```

</details>

## More commands

| Command | What it does |
| --- | --- |
| `~/Ventana/ventana status` | Shows the state of the virtual machine, changing nothing |
| `~/Ventana/ventana scale 200` | Changes the size of things in Windows |
| `~/Ventana/ventana mac-folder` | Puts a folder with the files you share in UTM on the Windows desktop. **These are the real files: what you delete there is deleted on the Mac** |
| `~/Ventana/ventana clean` | Deletes the backup and frees up space |
| `~/Ventana/ventana undo` | Removes the app and leaves Windows as it is |
| `~/Ventana/ventana undo --restore` | Removes the app and takes Windows back to the backup. **Everything you did in Windows since installing Ventana is lost** |

`~/Ventana/ventana help` shows the options, such as `--vm`, `--app-name` and `--icon`.

## Good to know

- **Shut Windows down from Start → Shut down.** The window's red button cuts its power.
- **When Windows restarts, the window may close.** Open the app again.
- **The video driver is new** and is made by the UTM team. Some programs and games may fail.
- **Games with anti-cheat** usually block virtual machines.
- **UTM's “Capture mouse” mode** may not move the pointer, because Ventana turns the relative mouse off. To turn it back on: Device Manager → Mice → Enable.

## How it works

- [`install.sh`](install.sh) downloads UTM from its official page, checks that it is signed by its authors and puts Ventana in `~/Ventana`.
- [`ventana`](ventana) controls UTM with AppleScript and runs the scripts in [`guest/`](guest) inside Windows through the QEMU guest agent.
- **Mouse:** the SPICE agent sends the pointer to the wrong display when Windows sees two. With `-spice agent-mouse=off`, the pointer goes through the absolute USB tablet that UTM already includes.
- **Video:** switches the display to `virtio-ramfb-gl` and installs [viogpu3d](https://github.com/utmapp/viogpu-wddm) v0.6, downloaded from its official page. Its SHA-256 and Microsoft signature are checked before installing.
- **App:** [`launcher/main.swift`](launcher/main.swift) opens UTM hidden, starts the virtual machine and hands it the focus. It is compiled on your Mac.

## Author, credits and license

Author: [enriqueleonardorivera-create](https://github.com/enriqueleonardorivera-create)

The heavy lifting is done by [UTM](https://github.com/utmapp/UTM), [QEMU](https://www.qemu.org) and [viogpu-wddm](https://github.com/utmapp/viogpu-wddm). Ventana's own code is under the [MIT license](LICENSE).

Ventana is an independent project, not affiliated with Microsoft or UTM. Windows is a trademark of Microsoft.
