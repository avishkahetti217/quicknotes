import AppKit
import Carbon
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let capture = CapturePanelController()
    private var notesWindow: NSWindow?
    private var hotKeys: [HotKey] = []
    private var launchAtLoginItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpStatusItem()

        // ⌥⌘N — new quick note;  ⇧⌥⌘N — open the notes browser
        hotKeys.append(HotKey(keyCode: kVK_ANSI_N, modifiers: cmdKey | optionKey) { [weak self] in
            self?.capture.toggle()
        })
        hotKeys.append(HotKey(keyCode: kVK_ANSI_N, modifiers: cmdKey | optionKey | shiftKey) { [weak self] in
            self?.showNotes()
        })

        capture.onClose = { [weak self] in
            // Hand focus back to whatever app was in front, unless our notes window is open.
            if self?.notesWindow?.isVisible != true { NSApp.hide(nil) }
        }
    }

    // MARK: - Menu bar

    private func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "QuickNotes")

        let menu = NSMenu()
        menu.delegate = self

        let newItem = NSMenuItem(title: "New Note", action: #selector(newNote), keyEquivalent: "n")
        newItem.keyEquivalentModifierMask = [.command, .option]
        menu.addItem(newItem)

        let showItem = NSMenuItem(title: "Show Notes", action: #selector(showNotes), keyEquivalent: "n")
        showItem.keyEquivalentModifierMask = [.command, .option, .shift]
        menu.addItem(showItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Open Notes Folder", action: #selector(openFolder), keyEquivalent: ""))
        launchAtLoginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        menu.addItem(launchAtLoginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit QuickNotes", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        for item in menu.items where item.action != #selector(NSApplication.terminate(_:)) {
            item.target = self
        }
        statusItem.menu = menu
    }

    func menuWillOpen(_ menu: NSMenu) {
        launchAtLoginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func newNote() {
        capture.show()
    }

    @objc func showNotes() {
        if capture.isVisible { capture.close() }
        if notesWindow == nil {
            let root = NotesView().environmentObject(NoteStore.shared)
            let window = NSWindow(contentViewController: NSHostingController(rootView: root))
            window.title = "QuickNotes"
            window.setContentSize(NSSize(width: 820, height: 560))
            window.styleMask.insert(.fullSizeContentView)
            window.isReleasedWhenClosed = false
            window.setFrameAutosaveName("QuickNotesBrowser")
            if !window.setFrameUsingName("QuickNotesBrowser") { window.center() }
            notesWindow = window
        }
        NSApp.activate()
        notesWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func openFolder() {
        NSWorkspace.shared.open(NoteStore.shared.folderURL)
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = "\(error.localizedDescription)\n\nMove QuickNotes.app to your Applications folder and try again."
            NSApp.activate()
            alert.runModal()
        }
    }
}
