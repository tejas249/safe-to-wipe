import Foundation

/// Backups this Mac knows about. Anything uncertain counts as "not backed up".
public struct Backups: Sendable {
    public enum TimeMachine: Sendable, Equatable {
        case notSetUp
        case needsAccess          // set up, but macOS hides the details without Full Disk Access
        case neverRan
        case last(Date)
    }
    public struct Folder: Sendable {
        public let service: String
        public let url: URL
        public init(service: String, url: URL) { self.service = service; self.url = url }
    }

    public var timeMachine: TimeMachine
    /// Paths left out of Time Machine.
    public var excluded: [String]
    /// Synced folders that sit outside the Library folder, so the scan walks through them.
    public var synced: [Folder]
    /// Cloud apps with a folder in Library/CloudStorage. Their own files are not scanned.
    public var cloudApps: [String]
    public var desktopInICloud: Bool

    public init(timeMachine: TimeMachine = .notSetUp, excluded: [String] = [], synced: [Folder] = [],
                cloudApps: [String] = [], desktopInICloud: Bool = false) {
        self.timeMachine = timeMachine
        self.excluded = excluded
        self.synced = synced
        self.cloudApps = cloudApps
        self.desktopInICloud = desktopInICloud
    }

    public var noneFound: Bool {
        (timeMachine == .notSetUp || timeMachine == .neverRan) && synced.isEmpty && cloudApps.isEmpty && !desktopInICloud
    }

    public static func detect() -> Backups {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let fm = FileManager.default
        var b = Backups()

        let settings = URL(fileURLWithPath: "/Library/Preferences/com.apple.TimeMachine.plist")
        if let data = try? Data(contentsOf: settings) {
            (b.timeMachine, b.excluded) = parseTimeMachine(data)
        } else if run("/usr/bin/tmutil", ["destinationinfo"])?.contains("ID") == true {
            b.timeMachine = .needsAccess
        }

        // Documented by Dropbox: help.dropbox.com/installs/locate-dropbox-folder
        if let data = try? Data(contentsOf: home.appendingPathComponent(".dropbox/info.json")) {
            b.synced += parseDropbox(data)
        }
        let drive = home.appendingPathComponent("My Drive")
        if fm.fileExists(atPath: drive.path), fm.fileExists(atPath: home.path + "/Library/Application Support/Google/DriveFS") {
            b.synced.append(Folder(service: "Google Drive", url: drive))
        }

        let names = (try? fm.contentsOfDirectory(atPath: home.path + "/Library/CloudStorage")) ?? []
        b.cloudApps = Set(names.filter { !$0.hasPrefix(".") }.map { name in
            let app = String(name.prefix { $0 != "-" })
            return app == "GoogleDrive" ? "Google Drive" : app
        }).sorted()
        b.desktopInICloud = (try? home.appendingPathComponent("Desktop").resourceValues(forKeys: [.isUbiquitousItemKey]).isUbiquitousItem) ?? false
        return b
    }

    static func parseTimeMachine(_ data: Data) -> (TimeMachine, [String]) {
        guard let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return (.needsAccess, []) }
        let destinations = root["Destinations"] as? [[String: Any]] ?? []
        if destinations.isEmpty { return (.notSetUp, []) }
        // Files changed while a backup runs may be missing from it. Use the start of
        // the backup when it is known, and leave an hour of slack.
        let dates = destinations.compactMap { d -> Date? in
            guard let end = (d["SnapshotDates"] as? [Date])?.max() else { return nil }
            return min(end, d["ReferenceLocalSnapshotDate"] as? Date ?? end).addingTimeInterval(-3600)
        }
        let excluded = ["SkipPaths", "ExcludeByPath"].flatMap { root[$0] as? [String] ?? [] }.map { ($0 as NSString).expandingTildeInPath }
        return (dates.max().map(TimeMachine.last) ?? .neverRan, excluded)
    }

    static func parseDropbox(_ data: Data) -> [Folder] {
        guard let accounts = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [] }
        return accounts.values.compactMap { ($0 as? [String: Any])?["path"] as? String }
            .map { Folder(service: "Dropbox", url: URL(fileURLWithPath: $0)) }
    }

    /// Builds backups from files or a date instead of from this Mac. Nil if nothing is given.
    public static func forTests(plist: String?, date: Double?, dropbox: String?) -> Backups? {
        guard plist != nil || date != nil || dropbox != nil else { return nil }
        var b = Backups()
        if let data = plist.flatMap(FileManager.default.contents(atPath:)) { (b.timeMachine, b.excluded) = parseTimeMachine(data) }
        if let date { b.timeMachine = .last(Date(timeIntervalSince1970: date)) }
        if let data = dropbox.flatMap(FileManager.default.contents(atPath:)) { b.synced = parseDropbox(data) }
        return b
    }

    // MARK: Lookups

    static func contains(_ folder: String, _ path: String) -> Bool { path == folder || path.hasPrefix(folder + "/") }

    func syncedBy(_ url: URL) -> String? {
        synced.first { Self.contains(realFolder($0.url).path, url.path) }?.service
    }

    func isExcluded(_ url: URL) -> Bool { excluded.contains { Self.contains($0, url.path) } }

    var cutoff: Date? { if case .last(let d) = timeMachine { d } else { nil } }

    /// True only if every file in the project was last touched before the backup.
    func timeMachineCovers(project: URL) -> Bool {
        guard let cutoff, !isExcluded(project), !excluded.contains(where: { Self.contains(project.path, $0) }) else { return false }
        var isFolder: ObjCBool = false
        // A .git file means the history is stored somewhere else.
        guard FileManager.default.fileExists(atPath: project.path + "/.git", isDirectory: &isFolder), isFolder.boolValue else { return false }
        let keys: [URLResourceKey] = [.isDirectoryKey, .contentModificationDateKey, .attributeModificationDateKey, .isExcludedFromBackupKey]
        var readable = true
        guard let walker = FileManager.default.enumerator(at: project, includingPropertiesForKeys: keys, errorHandler: { _, _ in readable = false; return false })
        else { return false }
        for case let item as URL in walker {
            let name = item.lastPathComponent
            guard let v = try? item.resourceValues(forKeys: Set(keys)) else { return false }
            if v.isDirectory == true {
                if Junk.skippedFolders.contains(name) || Junk.contains(name) && name.hasPrefix(".") { walker.skipDescendants(); continue }
                if v.isExcludedFromBackup == true { return false }
                continue
            }
            if name == ".DS_Store" { continue }
            if v.isExcludedFromBackup == true || !Self.unchanged(v, since: cutoff) { return false }
        }
        return readable
    }

    /// The attribute date also moves when a file is copied or moved in, which the
    /// modification date does not.
    static func unchanged(_ v: URLResourceValues, since cutoff: Date) -> Bool {
        guard let a = v.contentModificationDate, let b = v.attributeModificationDate else { return false }
        return max(a, b) < cutoff
    }
}

/// One spelling per folder: symlinks followed, and /var always written as /private/var.
func realFolder(_ url: URL) -> URL {
    guard let c = realpath(url.path, nil) else { return url }
    defer { free(c) }
    return URL(fileURLWithPath: String(cString: c), isDirectory: true)
}

func day(_ date: Date) -> String { date.formatted(date: .abbreviated, time: .shortened) }
