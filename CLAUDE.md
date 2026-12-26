# Ventana: notes for Claude

Ventana tunes a Windows 11 ARM virtual machine in UTM (mouse, GPU driver, Retina) and builds a Mac app that opens it. `README.md` (Spanish) and `README.en.md` explain it to people.

## Installing it for the person

Use `install.sh`. It installs what is missing, copies Ventana to `~/Ventana` and runs `ventana install`. Talk to the person in their language.

This needs commands that run on the person's own Mac: a cloud session cannot do it. Keep this folder anywhere except `~/Ventana` (`~/ventana` is the same folder on a Mac), because the installer creates that one. If a sandbox blocks AppleScript, ask the person to allow it.

1. **See what is needed.** Run this from this folder:

   ```bash
   /bin/zsh install.sh < /dev/null
   ```

   With nobody to answer, it lists what is missing and stops. If nothing is missing, it copies Ventana to `~/Ventana` and stops before touching Windows.

2. **Ask the person before going on.** Tell them:
   - what will be installed (Apple's command line tools, Rosetta, UTM);
   - which virtual machine will be changed. If there are several, ask which one: `osascript -e 'tell application "UTM" to get name of virtual machines'`;
   - that Windows shuts down and starts by itself a few times, so they must save and close their work first;
   - that the video driver in Windows is replaced, after making a UTM snapshot, and that files they care about should also be backed up somewhere else.

3. **Install**, once they say yes:

   ```bash
   /bin/zsh install.sh --yes --vm "NAME"
   ```

   It takes about 5 minutes, and longer if it has to download UTM or Apple's tools. Run it in the background or with a 10-minute limit. Do not interrupt it or start it twice.

4. **Check the end of the output.** It worked if it ends with `✓` and the last check says `driver3d=running` and `relativemouse=off`. Tell the person to open the new app, which has the name of the virtual machine, from Applications.

### What only the person can do

- Choose **Allow** when macOS asks whether the app Claude runs in can control UTM, and again the first time they open the new app. If it was denied: System Settings → Privacy & Security → Automation.
- Accept in the window that installs Apple's command line tools.
- Accept Apple's license for Rosetta, by running `softwareupdate --install-rosetta` in Terminal. Do not add `--agree-to-license` for them.
- Get Windows, accept its terms and have a license. Ventana does not include Windows. Guide them with <https://docs.getutm.app/guides/windows/>, with **Install drivers and SPICE tools** checked, until they reach the Windows desktop. Then go back to step 1.

### Careful

- `ventana undo --restore` loses everything done in Windows since the installation, and `ventana clean` deletes the backup. Run them only if the person asks for exactly that, after explaining it.
- Never delete a virtual machine or its files.
- If a step fails, read the message and tell the person. Do not keep turning Windows on and off to try again. If Windows no longer starts well, `~/Ventana/ventana undo --restore` takes it back to the backup.

## Other commands

`~/Ventana/ventana help` lists them. `status` changes nothing. `scale 200` and `mac-folder` need Windows open, with someone signed in.

## Changing the code

- `ventana`: main script (zsh). It controls UTM with AppleScript and runs `guest/*.ps1` inside Windows through the QEMU guest agent.
- `launcher/main.swift`: the app, compiled on each Mac.
- Every message is in Spanish and English: `m "español" "English"`.
- Test on a separate virtual machine, never on one that somebody uses.
