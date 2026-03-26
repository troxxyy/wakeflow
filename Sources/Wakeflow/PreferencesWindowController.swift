import AppKit
import ServiceManagement

class PreferencesWindowController: NSWindowController {

    static let shared = PreferencesWindowController()

    // MARK: - UserDefaults Keys

    static let kStartActive      = "startActive"
    static let kPreventLidClose  = "preventLidClose"

    // MARK: - Init

    private init() {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 260),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        panel.title = "Preferences"
        panel.isReleasedWhenClosed = false
        panel.center()
        super.init(window: panel)
        buildUI()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - UI

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 0
        root.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(root)

        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            root.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -20),
        ])

        // ── App header ──────────────────────────────────────────────────
        let iconView = NSImageView()
        if let url = Bundle.main.url(forResource: "icon-inactive", withExtension: "png") {
            iconView.image = NSImage(contentsOf: url)
        }
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 40),
            iconView.heightAnchor.constraint(equalToConstant: 40),
        ])

        let appName = NSTextField(labelWithString: "Wakeflow")
        appName.font = .boldSystemFont(ofSize: 15)

        let appSubtitle = NSTextField(labelWithString: "Keep your Mac awake")
        appSubtitle.font = .systemFont(ofSize: 12)
        appSubtitle.textColor = .secondaryLabelColor

        let textStack = NSStackView(views: [appName, appSubtitle])
        textStack.orientation = .vertical
        textStack.alignment = .leading
        textStack.spacing = 2

        let headerStack = NSStackView(views: [iconView, textStack])
        headerStack.orientation = .horizontal
        headerStack.alignment = .centerY
        headerStack.spacing = 10
        root.addArrangedSubview(headerStack)

        root.setCustomSpacing(16, after: headerStack)
        addSeparator(to: root)
        root.setCustomSpacing(16, after: root.arrangedSubviews.last!)

        // ── General section ─────────────────────────────────────────────
        root.addArrangedSubview(sectionLabel("General"))
        root.setCustomSpacing(8, after: root.arrangedSubviews.last!)

        let loginCheck = checkbox(
            "Launch at login",
            state: SMAppService.mainApp.status == .enabled,
            action: #selector(toggleLaunchAtLogin(_:))
        )
        root.addArrangedSubview(loginCheck)
        root.setCustomSpacing(6, after: loginCheck)

        let startActiveCheck = checkbox(
            "Start preventing sleep on launch",
            state: UserDefaults.standard.bool(forKey: Self.kStartActive),
            action: #selector(toggleStartActive(_:))
        )
        root.addArrangedSubview(startActiveCheck)
        root.setCustomSpacing(16, after: startActiveCheck)

        addSeparator(to: root)
        root.setCustomSpacing(16, after: root.arrangedSubviews.last!)

        // ── Sleep section ───────────────────────────────────────────────
        root.addArrangedSubview(sectionLabel("Sleep Prevention"))
        root.setCustomSpacing(8, after: root.arrangedSubviews.last!)

        let lidCloseCheck = checkbox(
            "Prevent sleep when lid closed on battery",
            state: UserDefaults.standard.bool(forKey: Self.kPreventLidClose),
            action: #selector(togglePreventLidClose(_:))
        )
        root.addArrangedSubview(lidCloseCheck)
        root.setCustomSpacing(3, after: lidCloseCheck)

        let note = NSTextField(labelWithString: "May require administrator password on first use.")
        note.font = .systemFont(ofSize: 11)
        note.textColor = .secondaryLabelColor
        let noteIndent = NSStackView(views: [note])
        noteIndent.edgeInsets = NSEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        root.addArrangedSubview(noteIndent)
    }

    // MARK: - Helpers

    private func sectionLabel(_ text: String) -> NSTextField {
        let lbl = NSTextField(labelWithString: text.uppercased())
        lbl.font = .systemFont(ofSize: 10, weight: .semibold)
        lbl.textColor = .secondaryLabelColor
        return lbl
    }

    private func addSeparator(to stackView: NSStackView) {
        let box = NSBox()
        box.boxType = .separator
        box.translatesAutoresizingMaskIntoConstraints = false
        stackView.addArrangedSubview(box)
        // Pin width to the parent stack view so the separator spans full width.
        box.widthAnchor.constraint(equalTo: stackView.widthAnchor).isActive = true
    }

    private func checkbox(_ title: String, state: Bool, action: Selector) -> NSButton {
        let btn = NSButton(checkboxWithTitle: title, target: self, action: action)
        btn.state = state ? .on : .off
        return btn
    }

    // MARK: - Actions

    @objc private func toggleLaunchAtLogin(_ sender: NSButton) {
        do {
            if sender.state == .on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Revert checkbox if registration failed
            sender.state = sender.state == .on ? .off : .on
        }
    }

    @objc private func toggleStartActive(_ sender: NSButton) {
        UserDefaults.standard.set(sender.state == .on, forKey: Self.kStartActive)
    }

    private func installSudoersIfNeeded() throws {
        let sudoersPath = "/etc/sudoers.d/wakeflow"
        guard !FileManager.default.fileExists(atPath: sudoersPath) else { return }

        let script = """
        do shell script "mkdir -p /etc/sudoers.d && echo '%admin ALL=(ALL) NOPASSWD: /usr/bin/pmset -b disablesleep 0, /usr/bin/pmset -b disablesleep 1' > /etc/sudoers.d/wakeflow && chmod 440 /etc/sudoers.d/wakeflow" with administrator privileges
        """
        
        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(&error)
            if let error = error {
                throw NSError(domain: "Wakeflow", code: 1, userInfo: error as? [String: Any])
            }
        }
    }

    @objc private func togglePreventLidClose(_ sender: NSButton) {
        let enable = sender.state == .on
        if enable {
            do {
                try installSudoersIfNeeded()
            } catch {
                sender.state = .off
                UserDefaults.standard.set(false, forKey: Self.kPreventLidClose)
                return
            }
        }
        UserDefaults.standard.set(enable, forKey: Self.kPreventLidClose)
        
        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.updatePmsetFromPreferences()
        }
    }

    // MARK: - Show

    func show() {
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
