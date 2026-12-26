// Ventana launcher: opens one UTM virtual machine directly, with UTM working invisibly behind it.
//
// The installer builds one app per virtual machine and writes its id in Info.plist (VentanaVMID).
//
// UTM is started hidden, with no Dock icon and its library window closed. This app is the one that
// shows in the Dock and in Cmd+Tab; activating it brings the Windows window forward. When Windows
// shuts down, UTM and this app quit. The UTM options are passed as launch arguments, so opening UTM
// by hand still behaves as usual.
import AppKit

let utmBundleID = "com.utmapp.UTM"
let vmID = Bundle.main.object(forInfoDictionaryKey: "VentanaVMID") as? String ?? ""
let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Windows"

let isSpanish = Locale.preferredLanguages.first?.hasPrefix("es") ?? false
func text(_ es: String, _ en: String) -> String { isSpanish ? es : en }

// MARK: - Helpers

struct ScriptError: Error { let message: String }

/// Runs AppleScript inside `tell application id UTM`, off the main thread.
@discardableResult
func utmScript(_ body: String) async throws -> String {
    let source = "with timeout of 120 seconds\ntell application id \"\(utmBundleID)\"\n"
        + "set vm to virtual machine id \"\(vmID)\"\n\(body)\nend tell\nend timeout"
    return try await withCheckedThrowingContinuation { cont in
        DispatchQueue.global().async {
            let p = Process(), out = Pipe(), err = Pipe()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", source]
            p.standardOutput = out; p.standardError = err
            do { try p.run() } catch { return cont.resume(throwing: error) }
            let o = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            let e = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            p.waitUntilExit()
            if p.terminationStatus == 0 {
                cont.resume(returning: o.trimmingCharacters(in: .whitespacesAndNewlines))
            } else {
                cont.resume(throwing: ScriptError(message: e.trimmingCharacters(in: .whitespacesAndNewlines)))
            }
        }
    }
}

/// Process ids of every running QEMU emulator (UTM runs one per virtual machine).
func emulatorPIDs() -> [pid_t] {
    var pids = [pid_t](repeating: 0, count: 8192)
    let n = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size)))
    var buf = [CChar](repeating: 0, count: 4096)
    return pids.prefix(max(0, n)).filter { pid in
        pid > 0 && proc_pidpath(pid, &buf, UInt32(buf.count)) > 0 && String(cString: buf).hasSuffix("/QEMULauncher")
    }
}

/// Process id of the emulator that runs our virtual machine: its id is one of the QEMU arguments.
func emulatorPID() -> pid_t? {
    emulatorPIDs().first { pid in
        var mib = [CTL_KERN, KERN_PROCARGS2, pid], size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 0 else { return false }
        var args = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &args, &size, nil, 0) == 0 else { return false }
        return String(decoding: args.prefix(size), as: UTF8.self).localizedCaseInsensitiveContains(vmID)
    }
}

func sleep(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1e9)) }

// MARK: - App

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private var utm: NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: utmBundleID).first { !$0.isTerminated }
    }
    private var exitSource: DispatchSourceProcess?
    private var isReady = false          // the VM window exists
    private var isBusyWithAlert = false  // keep the focus here while asking something
    private var isFinishing = false
    private var isWaitingToQuit = false
    private var isLogoutPending = false  // macOS is waiting for our answer
    private var skipsConfirmation = false
    private var termSource: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        // `kill <pid>` shuts Windows down cleanly, without the question.
        signal(SIGTERM, SIG_IGN)
        termSource = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        termSource?.setEventHandler { [weak self] in self?.skipsConfirmation = true; NSApp.terminate(nil) }
        termSource?.resume()
        Task { await startWindows() }
    }

    func applicationDidBecomeActive(_ note: Notification) { showWindows() }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindows(); return false
    }

    // MARK: Start

    private func startWindows() async {
        do {
            // A UTM opened by hand shows its own Dock icon: reopen it hidden, unless a VM is in use.
            if let app = utm, app.activationPolicy == .regular, emulatorPIDs().isEmpty {
                app.terminate()
                for _ in 0..<50 where utm != nil { await sleep(0.1) }
            }
            if utm == nil { try await launchHiddenUTM() }
            try await askForPermission()

            var status = ""
            for attempt in 0..<40 {
                do { status = try await utmScript("return (status of vm) as text"); break }
                catch { if attempt == 39 { throw error }; await sleep(0.25) }
            }
            _ = try? await utmScript("close (every window whose name is \"UTM\")")
            utm?.unhide()
            if status == "stopped" || status == "paused" { try await utmScript("start vm") }
            isReady = true
            showWindows()
            await watchEmulator()
        } catch {
            fail((error as? ScriptError)?.message ?? error.localizedDescription)
        }
    }

    private func launchHiddenUTM() async throws {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: utmBundleID) else {
            throw ScriptError(message: text("No encontré UTM en esta Mac. Windows lo necesita para funcionar.",
                                            "UTM is not installed on this Mac. Windows needs it to run."))
        }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        config.hides = true
        config.addsToRecentItems = false
        // Typed values (UTM requires real booleans and integers here).
        config.arguments = ["-HideDockIcon", "<true/>",
                            "-KeepRunningAfterLastWindowClosed", "<true/>",
                            "-QuitRunningVirtualMachinesPolicy", "<integer>1</integer>"]  // 1 = shut the guest down
        _ = try await NSWorkspace.shared.openApplication(at: url, configuration: config)
    }

    /// macOS asks once whether this app may control UTM.
    private func askForPermission() async throws {
        var result: OSStatus = OSStatus(procNotFound)
        for _ in 0..<40 {
            result = await Task.detached {
                let target = NSAppleEventDescriptor(bundleIdentifier: utmBundleID)
                return AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, true)
            }.value
            if result != OSStatus(procNotFound) { break }
            await sleep(0.25)
        }
        if result == OSStatus(errAEEventNotPermitted) { throw ScriptError(message: "PERMISSION") }
    }

    // MARK: Show

    @objc private func showWindows() {
        guard isReady, !isBusyWithAlert, !isFinishing, let app = utm else { return }
        app.unhide()
        NSApp.yieldActivation(to: app)
        app.activate(from: .current, options: [])
        Task { _ = try? await utmScript("set miniaturized of (every window whose miniaturized is true) to false") }
    }

    // MARK: End

    /// Waits for QEMU to exit, which is when Windows has shut down.
    private func watchEmulator() async {
        var pid = emulatorPID()
        for _ in 0..<60 where pid == nil { await sleep(0.5); pid = emulatorPID() }
        guard let pid else { return await finish() }
        let source = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        source.setEventHandler { [weak self] in
            source.cancel()
            Task { @MainActor in
                await sleep(1.5)
                if emulatorPID() != nil { await self?.watchEmulator() } else { await self?.finish() }
            }
        }
        exitSource = source
        source.resume()
        if kill(pid, 0) != 0 && errno == ESRCH { source.cancel(); await finish() }  // it ended meanwhile
    }

    private func finish() async {
        guard !isFinishing else { return }
        isFinishing = true
        // Close UTM too, but only if it is the hidden one this app opened.
        for _ in 0..<15 {
            guard let app = utm, app.activationPolicy != .regular, emulatorPIDs().isEmpty else { break }
            app.terminate()
            await sleep(1)
        }
        if isLogoutPending { NSApp.reply(toApplicationShouldTerminate: true) } else { NSApp.terminate(nil) }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if isFinishing || emulatorPID() == nil { return .terminateNow }
        if isWaitingToQuit { return isLogoutPending ? .terminateLater : .terminateCancel }
        // Logging out or turning the Mac off: shut Windows down without asking.
        let reason = NSAppleEventManager.shared().currentAppleEvent?
            .attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason))?.enumCodeValue
        if reason == nil && !skipsConfirmation {
            isBusyWithAlert = true
            defer { isBusyWithAlert = false }
            NSApp.activate()
            let alert = NSAlert()
            alert.messageText = text("¿Apagar Windows?", "Shut down Windows?")
            alert.informativeText = text("Windows se va a apagar de forma normal. Guarda antes lo que tengas abierto.",
                                         "Windows will shut down normally. Save your open work first.")
            alert.addButton(withTitle: text("Apagar", "Shut Down"))
            alert.addButton(withTitle: text("Cancelar", "Cancel"))
            guard alert.runModal() == .alertFirstButtonReturn else {
                DispatchQueue.main.async { self.showWindows() }
                return .terminateCancel
            }
        }
        isWaitingToQuit = true
        Task {
            // Ask Windows itself first; the virtual power button is the fallback.
            do { try await utmScript("execute vm at \"C:\\\\Windows\\\\System32\\\\shutdown.exe\" with arguments {\"/s\", \"/t\", \"0\"}") }
            catch { _ = try? await utmScript("stop vm by request") }
            self.showWindows()
            await sleep(120)
            guard self.isWaitingToQuit, !self.isFinishing else { return }
            self.isWaitingToQuit = false   // something in Windows is holding the shutdown
            if reason != nil { self.isLogoutPending = false; NSApp.reply(toApplicationShouldTerminate: false) }
        }
        // Only a logout has to wait for the reply. Otherwise stay open: finish() quits once Windows is off.
        // (Waiting here would block the main queue when the request did not come from an event.)
        isLogoutPending = reason != nil
        return isLogoutPending ? .terminateLater : .terminateCancel
    }

    // MARK: Errors and menu

    private func fail(_ message: String) {
        isBusyWithAlert = true
        NSApp.activate()
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = text("No se pudo abrir Windows", "Windows could not be opened")
        if message == "PERMISSION" {
            alert.informativeText = text(
                "Falta el permiso para controlar UTM. En Ajustes → Privacidad y seguridad → Automatización, activa UTM debajo de «\(appName)» y vuelve a abrirlo.",
                "Permission to control UTM is missing. In System Settings → Privacy & Security → Automation, turn on UTM under “\(appName)” and open it again.")
            alert.addButton(withTitle: text("Abrir Ajustes", "Open Settings"))
            alert.addButton(withTitle: text("Cerrar", "Close"))
            if alert.runModal() == .alertFirstButtonReturn {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
            }
        } else {
            alert.informativeText = message
            alert.runModal()
        }
        Task { await finish() }
    }

    private func buildMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: text("Mostrar Windows", "Show Windows"), action: #selector(showWindows), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: text("Ocultar otros", "Hide Others"), action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: text("Apagar Windows y salir", "Shut Down Windows and Quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let item = NSMenuItem(); item.submenu = menu
        let main = NSMenu(); main.addItem(item)
        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
