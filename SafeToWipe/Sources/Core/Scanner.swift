import Foundation

/// Read-only scan of one folder, normally the home folder.
public final class Scanner {
    private let root: URL
    /// Name of what is being checked, and how far along the top-level folders are (0 to 1).
    public typealias Progress = @Sendable (String, Double) -> Void
    private let progress: Progress
    private var fraction = 0.0
    private let fm = FileManager.default
    private let git = Git.locate()
    private var findings: [Finding] = []
    private struct Tally {
        let url: URL
        var files = 0, bytes: Int64 = 0, uploading = 0, timeMachine = 0
        var synced: [String: Int] = [:]
    }
    private var tallies: [String: Tally] = [:]
    private let backups: Backups

    private static let keys: Set<URLResourceKey> = [
        .isDirectoryKey, .isSymbolicLinkKey, .isRegularFileKey, .fileSizeKey,
        .isUbiquitousItemKey, .ubiquitousItemIsUploadedKey,
        .contentModificationDateKey, .attributeModificationDateKey, .isExcludedFromBackupKey,
    ]

    public init(root: URL, backups: Backups = .detect(), progress: @escaping Progress = { _, _ in }) {
        self.root = realFolder(root)
        self.backups = backups
        self.progress = progress
    }

    public func scan() throws -> [Finding] {
        findings = Credentials.inHome(root)
        try walk(root, group: nil, repo: nil, excluded: false)
        for (name, t) in tallies {
            let size = ByteCountFormatter.string(fromByteCount: t.bytes, countStyle: .file)
            if t.files > 0 {
                findings.append(Finding(.files, .loss, "\(plural(t.files, "file")) with no backup found, \(size)",
                                        "Copy them somewhere, or tick this if you know they are backed up.", url: t.url, place: t.url, placeName: name, weight: min(t.files, 500)))
            }
            if t.timeMachine > 0, let date = backups.cutoff {
                findings.append(Finding(.files, .check, "\(plural(t.timeMachine, "file")) in Time Machine",
                                        "Unchanged since the backup before \(day(date)). Keep that disk and check that it opens.", url: t.url, place: t.url, placeName: name))
            }
            for (service, n) in t.synced {
                findings.append(Finding(.files, .check, "\(plural(n, "file")) in \(service)",
                                        "Check that \(service) says everything is up to date.", url: t.url, place: t.url, placeName: name))
            }
            if t.uploading > 0 {
                findings.append(Finding(.files, .loss, "\(plural(t.uploading, "file")) still uploading",
                                        "Let iCloud finish, then scan again.", url: t.url, place: t.url, placeName: name, weight: min(t.uploading, 500)))
            }
        }
        return findings
    }

    /// `group` is the top-level folder that loose files are counted under.
    private func walk(_ dir: URL, group: URL?, repo: URL?, excluded: Bool) throws {
        try Task.checkCancellation()
        let items: [URL]
        do {
            items = try fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: Array(Self.keys))
        } catch {
            findings.append(Finding(.incomplete, .check, "No access",
                                    "Allow access in System Settings → Privacy & Security → Files & Folders, then scan again.", url: dir, place: dir))
            return
        }

        var repo = repo
        if items.contains(where: { $0.lastPathComponent == ".git" }) {
            progress(dir.lastPathComponent, fraction)
            findings += repoFindings(dir, excluded: excluded)
            // A Git project at the top (dotfiles) usually ignores everything else in the home folder.
            if dir.path != root.path || group != nil { repo = dir }
        }

        for (index, item) in items.enumerated() {
            if dir.path == root.path { fraction = Double(index) / Double(items.count) }
            let name = item.lastPathComponent
            guard let v = try? item.resourceValues(forKeys: Self.keys) else {
                findings.append(Finding(.incomplete, .check, "Could not be read", "Check it by hand.", url: item, place: item))
                continue
            }
            if v.isSymbolicLink == true { continue }
            if v.isDirectory == true {
                try walkFolder(item, name: name, group: group, repo: repo, excluded: excluded || v.isExcludedFromBackup == true)
            } else if v.isRegularFile == true {
                count(item, name: name, values: v, group: group, repo: repo, excluded: excluded || v.isExcludedFromBackup == true)
            }
        }
    }

    private func walkFolder(_ item: URL, name: String, group: URL?, repo: URL?, excluded: Bool) throws {
        if Junk.skippedFolders.contains(name) || name.hasSuffix(".app") { return }
        if group == nil && ["Library", "Applications"].contains(name) { return }
        if name.hasSuffix(".photoslibrary") {
            findings.append(Finding(.files, .check, "Photos library",
                                    "In Photos → Settings → iCloud, check that syncing is on and finished.", url: item, place: item))
            return
        }
        if name.hasPrefix(".") {
            // Tool folders are mostly downloads. Only look for a Git project directly inside, such as ~/.dotfiles.
            if name != ".git", fm.fileExists(atPath: item.path + "/.git") { findings += repoFindings(item, excluded: excluded) }
            return
        }
        if group == nil { progress(name, fraction) }
        try walk(item, group: group ?? item, repo: repo, excluded: excluded)
    }

    /// Work that is in a backup is still worth a look, but would not be lost.
    private func repoFindings(_ repo: URL, excluded: Bool) -> [Finding] {
        let found = checkRepo(repo, git: git)
        guard found.contains(where: { $0.severity == .loss }) else { return found }
        let note: String
        if let service = backups.syncedBy(repo) {
            note = "It is in your \(service) folder. Check that \(service) says everything is up to date."
        } else if !excluded, let date = backups.cutoff, backups.timeMachineCovers(project: repo) {
            note = "In Time Machine, unchanged since the backup before \(day(date)). Keep that disk, or push it."
        } else {
            return found
        }
        return found.map { $0.severity == .loss ? Finding($0.category, .check, $0.title, note, url: $0.url, place: $0.place) : $0 }
    }

    private func count(_ item: URL, name: String, values v: URLResourceValues, group: URL?, repo: URL?, excluded: Bool) {
        if Credentials.matches(name) {
            let place = repo ?? item.deletingLastPathComponent()
            findings.append(Finding(.credentials, .check, String(item.path.dropFirst(place.path.count + 1)),
                                    "May hold passwords or keys. Save a copy somewhere safe if you still need it.", url: item, place: place))
            return
        }
        if repo != nil || name.hasPrefix(".") { return }   // Git checks already cover project files
        let key = group?.lastPathComponent ?? "Home folder"
        var t = tallies[key] ?? Tally(url: group ?? root)
        if v.isUbiquitousItem == true {
            if v.ubiquitousItemIsUploaded == false { t.uploading += 1 }
        } else if let service = backups.syncedBy(item) {
            t.synced[service, default: 0] += 1
        } else if let cutoff = backups.cutoff, !excluded, !backups.isExcluded(item), Backups.unchanged(v, since: cutoff) {
            t.timeMachine += 1
        } else {
            t.files += 1
            t.bytes += Int64(v.fileSize ?? 0)
        }
        tallies[key] = t
    }
}
