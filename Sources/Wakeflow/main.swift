import AppKit
import IOKit.pwr_mgt
import Foundation

class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var isActive = false

    private var displayAssertionID: IOPMAssertionID = 0
    private var systemAssertionID: IOPMAssertionID = 0
    private var caffeinateProcess: Process?

    private lazy var toggleMenuItem: NSMenuItem = {
        let item = NSMenuItem(title: "Enable Wakeflow", action: #selector(toggleWakeflow), keyEquivalent: "")
        item.target = self
        return item
    }()

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.addItem(toggleMenuItem)
        menu.addItem(.separator())
        let prefsItem = NSMenuItem(title: "Preferences…", action: #selector(openPreferences), keyEquivalent: ",")
        prefsItem.target = self
        menu.addItem(prefsItem)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.menu = menu
        refreshUI()

        if let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let appIcon = NSImage(contentsOf: iconURL) {
            NSApplication.shared.applicationIconImage = appIcon
        }

        if UserDefaults.standard.bool(forKey: PreferencesWindowController.kStartActive) {
            activate()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if displayAssertionID != 0 { IOPMAssertionRelease(displayAssertionID) }
        if systemAssertionID != 0 { IOPMAssertionRelease(systemAssertionID) }
        caffeinateProcess?.terminate()
        // Always reset pmset on quit — covers crashes, force-quit, and
        // the case where Wakeflow was deactivated before quitting but
        // the lid-close prevention setting is still on.
        if UserDefaults.standard.bool(forKey: PreferencesWindowController.kPreventLidClose) {
            runPmset(enable: false, synchronous: true)
        }
    }

    // MARK: - UI

    private func inactiveMenuBarIcon() -> NSImage? {
        if let url = Bundle.main.url(forResource: "icon-inactive", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            img.isTemplate = true
            img.size = NSSize(width: 18, height: 18)
            return img
        }
        let img = NSImage(systemSymbolName: "moon.zzz.fill", accessibilityDescription: "Wakeflow Off")
        img?.isTemplate = true
        return img
    }

    private func activeMenuBarIcon() -> NSImage? {
        if let url = Bundle.main.url(forResource: "icon-inactive", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            img.size = NSSize(width: 18, height: 18)
            return img.tinted(with: .systemGreen)
        }
        let config = NSImage.SymbolConfiguration(paletteColors: [.systemGreen])
        return NSImage(systemSymbolName: "cup.and.saucer.fill", accessibilityDescription: "Wakeflow On")?
            .withSymbolConfiguration(config)
    }

    private func refreshUI() {
        guard let button = statusItem.button else { return }
        if isActive {
            button.image = activeMenuBarIcon()
            button.toolTip = "Wakeflow: ON — preventing sleep"
            toggleMenuItem.title = "Disable Wakeflow"
        } else {
            button.image = inactiveMenuBarIcon()
            button.toolTip = "Wakeflow: OFF — click to enable"
            toggleMenuItem.title = "Enable Wakeflow"
        }
    }

    // MARK: - Toggle

    @objc private func toggleWakeflow() {
        isActive ? deactivate() : activate()
    }

    private func activate() {
        IOPMAssertionCreateWithName(
            kIOPMAssertPreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Wakeflow" as CFString,
            &displayAssertionID
        )
        IOPMAssertionCreateWithName(
            kIOPMAssertPreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Wakeflow" as CFString,
            &systemAssertionID
        )

        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        p.arguments = ["-dims"]
        try? p.run()
        caffeinateProcess = p

        if UserDefaults.standard.bool(forKey: PreferencesWindowController.kPreventLidClose) {
            runPmset(enable: true, synchronous: false)
        }

        isActive = true
        refreshUI()
    }

    private func deactivate(synchronous: Bool = false) {
        if displayAssertionID != 0 {
            IOPMAssertionRelease(displayAssertionID)
            displayAssertionID = 0
        }
        if systemAssertionID != 0 {
            IOPMAssertionRelease(systemAssertionID)
            systemAssertionID = 0
        }
        caffeinateProcess?.terminate()
        caffeinateProcess = nil

        if UserDefaults.standard.bool(forKey: PreferencesWindowController.kPreventLidClose) {
            runPmset(enable: false, synchronous: synchronous)
        }

        isActive = false
        refreshUI()
    }

    // MARK: - pmset (battery lid-close prevention)

    func updatePmsetFromPreferences() {
        guard isActive else { return }
        let enable = UserDefaults.standard.bool(forKey: PreferencesWindowController.kPreventLidClose)
        runPmset(enable: enable, synchronous: false)
    }

    private func runPmset(enable: Bool, synchronous: Bool) {
        let value = enable ? "1" : "0"
        // Uses sudo directly (no AppleScript password dialog) — requires a
        // one-time sudoers entry at /etc/sudoers.d/wakeflow:
        //   %admin ALL=(ALL) NOPASSWD: /usr/bin/pmset -b disablesleep 0
        //   %admin ALL=(ALL) NOPASSWD: /usr/bin/pmset -b disablesleep 1
        let run: () -> Void = {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
            p.arguments = ["/usr/bin/pmset", "-b", "disablesleep", value]
            try? p.run()
            p.waitUntilExit()
        }

        if synchronous {
            run()
        } else {
            DispatchQueue.global(qos: .userInitiated).async { run() }
        }
    }

    // MARK: - Preferences

    @objc private func openPreferences() {
        PreferencesWindowController.shared.show()
    }

    // MARK: - Quit

    @objc private func quitApp() {
        // Always deactivate on quit, regardless of current active state,
        // so that pmset is reset even if the user disabled Wakeflow manually
        // before quitting while the lid-close prevention setting is on.
        deactivate(synchronous: true)
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - NSImage tint helper

private extension NSImage {
    func tinted(with color: NSColor) -> NSImage {
        NSImage(size: size, flipped: false) { bounds in
            color.set()
            bounds.fill()
            self.draw(in: bounds, from: .zero, operation: .destinationIn, fraction: 1.0)
            return true
        }
    }
}

// MARK: - Entry Point

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
