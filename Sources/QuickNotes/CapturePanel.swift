import AppKit

private final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Spotlight-style floating box for jotting a note.
/// ⌘↩ saves, Esc closes (the draft is kept until saved).
@MainActor
final class CapturePanelController: NSObject, NSWindowDelegate {
    private let panel: KeyablePanel
    private let textView: NSTextView
    private var keyMonitor: Any?
    var onClose: (() -> Void)?

    override init() {
        let size = NSSize(width: 600, height: 220)
        panel = KeyablePanel(contentRect: NSRect(origin: .zero, size: size),
                             styleMask: [.titled, .fullSizeContentView, .closable],
                             backing: .buffered, defer: false)
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true

        let background = NSVisualEffectView()
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active

        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.translatesAutoresizingMaskIntoConstraints = false
        textView = scroll.documentView as! NSTextView
        textView.font = .systemFont(ofSize: 16)
        textView.drawsBackground = false
        textView.isRichText = false
        textView.allowsUndo = true
        textView.textContainerInset = NSSize(width: 4, height: 6)

        let hint = NSTextField(labelWithString: "⌘↩ save   ·   esc close")
        hint.font = .systemFont(ofSize: 11)
        hint.textColor = .secondaryLabelColor
        hint.translatesAutoresizingMaskIntoConstraints = false

        let title = NSTextField(labelWithString: "Quick Note")
        title.font = .systemFont(ofSize: 12, weight: .semibold)
        title.textColor = .secondaryLabelColor
        title.translatesAutoresizingMaskIntoConstraints = false

        background.addSubview(title)
        background.addSubview(scroll)
        background.addSubview(hint)
        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: background.topAnchor, constant: 8),
            title.centerXAnchor.constraint(equalTo: background.centerXAnchor),
            scroll.topAnchor.constraint(equalTo: background.topAnchor, constant: 32),
            scroll.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 14),
            scroll.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -14),
            scroll.bottomAnchor.constraint(equalTo: hint.topAnchor, constant: -6),
            hint.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -16),
            hint.bottomAnchor.constraint(equalTo: background.bottomAnchor, constant: -10),
        ])
        panel.contentView = background

        super.init()
        panel.delegate = self
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() {
        panel.isVisible ? close() : show()
    }

    func show() {
        if let screen = NSScreen.main {
            let f = screen.visibleFrame
            let origin = NSPoint(x: f.midX - panel.frame.width / 2,
                                 y: f.maxY - panel.frame.height - f.height * 0.18)
            panel.setFrameOrigin(origin)
        }
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(textView)
        textView.selectAll(nil)
        installKeyMonitor()
    }

    func close() {
        removeKeyMonitor()
        panel.orderOut(nil)
        onClose?()
    }

    private func saveAndClose() {
        NoteStore.shared.add(textView.string)
        textView.string = ""
        close()
    }

    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === self.panel else { return event }
            let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            switch event.keyCode {
            case 53: // esc
                self.close()
                return nil
            case 36 where mods.contains(.command), 76 where mods.contains(.command): // ⌘return / ⌘enter
                self.saveAndClose()
                return nil
            default:
                return event
            }
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    // Clicking outside dismisses the box (draft is kept).
    func windowDidResignKey(_ notification: Notification) {
        if panel.isVisible { close() }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        close()
        return false
    }
}
