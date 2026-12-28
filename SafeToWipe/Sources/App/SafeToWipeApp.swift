import AppKit
import Core
import SwiftUI

@main
struct SafeToWipeApp: App {
    init() { useGraphite() }

    var body: some Scene {
        Window("Safe to Wipe?", id: "main") { ContentView() }
            .defaultSize(width: 980, height: 680)
            .windowToolbarStyle(.unified)
    }
}

/// Things the scan cannot see, kept as a checklist.
struct ManualCheck: Identifiable {
    let id: String
    let detail: String
    static let all = [
        ManualCheck(id: "Paid apps", detail: "Deactivate licenses that are limited to a number of Macs."),
        ManualCheck(id: "Accounts", detail: "Sign out of iCloud, Messages and your browsers."),
        ManualCheck(id: "App data", detail: "Notes, Mail, browser and game data in the Library folder are not scanned."),
        ManualCheck(id: "Other places", detail: "Hidden folders, other users and external drives are not scanned."),
    ]
}

@MainActor
final class ScanModel: ObservableObject {
    enum Phase { case idle, scanning, done }
    static let checklistID = "checklist"
    static let backupsID = "backups"

    @Published var phase = Phase.idle
    @Published var current = ""
    @Published var fraction = 0.0
    @Published private(set) var places: [Place] = []
    @Published var backups = Backups()
    @Published var handled: Set<UUID> = []
    @Published var manualDone: Set<String> = []
    @Published var filter: Core.Category?
    @Published var selection: String?
    @Published private(set) var ignored: Set<String>
    // `open "Safe to Wipe.app" --args --folder <path>` starts on another folder.
    @Published var folder: URL = UserDefaults.standard.string(forKey: "-folder").map { URL(fileURLWithPath: $0) }
        ?? FileManager.default.homeDirectoryForCurrentUser
    private var task: Task<Void, Never>?
    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        ignored = Set(store.stringArray(forKey: "ignored") ?? [])
    }

    // MARK: What is left

    var active: [Place] { places.filter { !ignored.contains($0.id) } }
    var ignoredPlaces: [Place] { places.filter { ignored.contains($0.id) } }
    /// Filtered list, with finished places moved to the end.
    var visible: [Place] {
        let shown = active.filter { place in filter == nil || place.findings.contains { $0.category == filter } }
        return shown.filter { !isDone($0) } + shown.filter(isDone)
    }
    var verdict: Verdict { .of(active.flatMap(open)) }
    var placesLeft: Int { active.filter { !isDone($0) }.count }
    var manualLeft: Int { ManualCheck.all.count - manualDone.count }
    var isHome: Bool { folder.standardizedFileURL.path == FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path }

    func open(_ place: Place) -> [Finding] { place.findings.filter { !handled.contains($0.id) } }
    func isDone(_ place: Place) -> Bool { open(place).isEmpty }
    func count(_ category: Core.Category) -> Int {
        active.filter { open($0).contains { $0.category == category } }.count
    }

    // MARK: Actions

    func scan() {
        task?.cancel()
        reset()
        phase = .scanning
        let root = folder
        task = Task {
            let worker = Task.detached(priority: .userInitiated) {
                let backups = Backups.detect()
                let places = try Place.group(Scanner(root: root, backups: backups) { name, fraction in
                    Task { @MainActor in
                        self.current = name
                        self.fraction = fraction
                    }
                }.scan())
                return (places, backups)
            }
            let result = await withTaskCancellationHandler { try? await worker.value } onCancel: { worker.cancel() }
            guard !Task.isCancelled, let result else { return }
            (places, backups) = result
            phase = .done
            selection = visible.first?.id ?? Self.checklistID
        }
    }

    func cancel() {
        task?.cancel()
        phase = .idle
    }

    private func reset() {
        current = ""
        fraction = 0
        places = []
        handled = []
        manualDone = []
        filter = nil
        selection = nil
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.directoryURL = folder
        panel.prompt = "Choose"
        if panel.runModal() == .OK, let url = panel.url {
            folder = url
            reset()
            phase = .idle
        }
    }

    func toggle(_ f: Finding) {
        if handled.remove(f.id) == nil { handled.insert(f.id) }
    }

    func setAll(_ place: Place, done: Bool) {
        let ids = place.findings.map(\.id)
        if done { handled.formUnion(ids) } else { handled.subtract(ids) }
    }

    func setIgnored(_ place: Place, _ on: Bool) {
        if on { ignored.insert(place.id) } else { ignored.remove(place.id) }
        store.set(ignored.sorted(), forKey: "ignored")
    }

    func openTerminal(_ url: URL) {
        let terminal = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
        NSWorkspace.shared.open([url], withApplicationAt: terminal, configuration: NSWorkspace.OpenConfiguration())
    }

    func openFullDiskAccess() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!)
    }

    func copyPath(_ url: URL) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.path, forType: .string)
    }
}
