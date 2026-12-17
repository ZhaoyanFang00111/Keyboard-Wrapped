import AppKit
import ServiceManagement

final class Controller: NSObject, NSApplicationDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let tool = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/keyboard-wrapped")
    private let root = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Keyboard Wrapped")
    private let login = SMAppService.mainApp
    private var recorder: Process?
    private let defaults = UserDefaults.standard

    func applicationDidFinishLaunching(_ notification: Notification) {
        updateMenu()
        if defaults.bool(forKey: "resumeRecording") {
            start()
        } else if !defaults.bool(forKey: "introduced") {
            defaults.set(true, forKey: "introduced")
            alert("Keyboard Wrapped", "Use the keyboard icon in your menu bar to start counting. This requires Input Monitoring. Only daily counts by key are saved on this Mac. No typed text or sequences are stored.")
        }
    }

    private func alert(_ title: String, _ message: String) {
        let panel = NSAlert()
        panel.messageText = title
        panel.informativeText = message
        NSApp.activate(ignoringOtherApps: true)
        panel.runModal()
    }

    private func updateMenu() {
        let active = recorder != nil
        let status = active ? "Recording" : "Stopped"
        item.button?.image = NSImage(systemSymbolName: active ? "keyboard.fill" : "keyboard",
                                    accessibilityDescription: "Keyboard Wrapped · " + status)
        item.button?.toolTip = "Keyboard Wrapped · " + status
        let menu = NSMenu()
        func action(_ title: String, _ selector: Selector) {
            menu.addItem(withTitle: title, action: selector, keyEquivalent: "").target = self
        }
        menu.addItem(withTitle: "Keyboard Wrapped · " + status, action: nil, keyEquivalent: "")
        action(active ? "Stop Recording" : "Start Recording", #selector(toggle))
        action("Open This Year’s Report", #selector(report))
        action("Preview Sample Report", #selector(demo))
        menu.addItem(.separator())
        action("Open Data Folder", #selector(folder))
        action("Input Monitoring Settings…", #selector(settings))
        action("Open at Login", #selector(toggleLogin))
        menu.items.last?.state = login.status == .enabled ? .on : .off
        menu.addItem(.separator())
        action("Quit Keyboard Wrapped", #selector(quit))
        item.menu = menu
    }

    private func process(_ args: [String]) throws -> Process {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let task = Process()
        task.executableURL = tool
        task.arguments = args
        task.currentDirectoryURL = root
        return task
    }

    private func start() {
        guard recorder == nil else { return }
        guard CGPreflightListenEventAccess() || CGRequestListenEventAccess() else {
            alert("Input Monitoring required", "Enable Keyboard Wrapped under Privacy & Security → Input Monitoring, reopen the app and choose Start Recording.")
            return
        }
        do {
            let task = try process(["record"])
            var environment = ProcessInfo.processInfo.environment
            environment["KEYBOARD_WRAPPED_APP_PID"] = String(getpid())
            task.environment = environment
            task.terminationHandler = { [weak self] finished in
                DispatchQueue.main.async {
                    guard let self, self.recorder === finished else { return }
                    self.recorder = nil
                    self.defaults.set(false, forKey: "resumeRecording")
                    self.updateMenu()
                    self.alert("Recording stopped", "Check Input Monitoring, available disk space and whether another recorder is running.")
                }
            }
            try task.run()
            recorder = task
            defaults.set(true, forKey: "resumeRecording")
            updateMenu()
        } catch { alert("Cannot start recording", error.localizedDescription) }
    }

    private func stop() {
        guard let task = recorder else { return }
        recorder = nil
        if task.isRunning { task.terminate() }
        task.waitUntilExit() // Give the recorder time to save pending counts.
        updateMenu()
    }

    @objc private func toggle() {
        if recorder == nil { start() }
        else {
            defaults.set(false, forKey: "resumeRecording")
            stop()
        }
    }

    private func generate(_ command: String) {
        do {
            let task = try process([command])
            let output = Pipe(), errors = Pipe()
            task.standardOutput = output
            task.standardError = errors
            try task.run()
            task.waitUntilExit()
            func read(_ pipe: Pipe) -> String {
                String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
            guard task.terminationStatus == 0 else {
                alert("Report unavailable", read(errors))
                return
            }
            NSWorkspace.shared.open(root.appendingPathComponent(read(output)))
        } catch { alert("Report unavailable", error.localizedDescription) }
    }

    @objc private func report() { generate("report") }
    @objc private func demo() { generate("demo") }
    @objc private func folder() {
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            NSWorkspace.shared.open(root)
        } catch { alert("Cannot open data folder", error.localizedDescription) }
    }
    @objc private func settings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
    }
    @objc private func toggleLogin() {
        do {
            if login.status == .enabled { try login.unregister() }
            else { try login.register() }
            if login.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            updateMenu()
        } catch { alert("Cannot change login settings", error.localizedDescription) }
    }
    @objc private func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) { stop() }
}

let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
app.run()
