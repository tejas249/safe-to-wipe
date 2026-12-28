import Foundation

struct Git {
    let executable: String

    /// /usr/bin/git is only a stub that opens an installer when Apple's developer
    /// tools are missing, so look for a real git instead of calling it blindly.
    static func locate() -> Git? {
        var paths = ["/opt/homebrew/bin/git", "/usr/local/bin/git", "/Library/Developer/CommandLineTools/usr/bin/git"]
        if let dev = run("/usr/bin/xcode-select", ["-p"])?.trimmingCharacters(in: .whitespacesAndNewlines) {
            paths.append(dev + "/usr/bin/git")
        }
        return paths.first(where: FileManager.default.isExecutableFile(atPath:)).map(Git.init)
    }

    /// Returns nil when git fails or takes longer than a minute.
    func callAsFunction(_ repo: URL, _ args: String...) -> String? {
        run(executable, ["-c", "core.fsmonitor=false", "-C", repo.path] + args)
    }
}

/// Runs a command without network prompts. Returns nil if it fails or takes over a minute.
func run(_ path: String, _ args: [String]) -> String? {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    var env = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("GIT_") }
    env["GIT_OPTIONAL_LOCKS"] = "0"      // keeps `git status` from writing to the index
    env["GIT_TERMINAL_PROMPT"] = "0"
    env["GIT_NO_LAZY_FETCH"] = "1"       // no network
    env["LC_ALL"] = "C"
    p.environment = env
    let out = Pipe()
    p.standardOutput = out
    p.standardError = FileHandle.nullDevice
    p.standardInput = FileHandle.nullDevice
    do { try p.run() } catch { return nil }
    let timeout = DispatchWorkItem { p.terminate() }
    DispatchQueue.global().asyncAfter(deadline: .now() + 60, execute: timeout)
    let data = out.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    timeout.cancel()
    return p.terminationStatus == 0 ? String(decoding: data, as: UTF8.self) : nil
}

func checkRepo(_ repo: URL, git: Git?) -> [Finding] {
    func finding(_ s: Severity, _ title: String, _ detail: String, weight: Int = 0, _ c: Category = .git) -> Finding {
        Finding(c, s, title, detail, url: repo, place: repo, weight: weight)
    }
    guard let git else {
        return [finding(.check, "Git is not installed", "Install Apple's command line tools, then scan again.", .incomplete)]
    }
    guard let status = git(repo, "status", "--porcelain", "-z", "--no-renames", "--ignored"),
          let stashes = git(repo, "stash", "list"),
          let remotes = git(repo, "remote"),
          let refs = git(repo, "for-each-ref", "--count=1", "refs/heads")
    else {
        return [finding(.check, "Git could not read this project", "Open it and check by hand.", .incomplete)]
    }

    var result: [Finding] = []
    let detached = git(repo, "symbolic-ref", "-q", "HEAD") == nil
    let release = detached && isUntouchedRelease(repo, git)
    let entries = status.split(separator: "\0").map(String.init)
    let changed = entries.filter { !$0.hasPrefix("!!") }.count
    if changed > 0 {
        result.append(finding(.loss, plural(changed, "uncommitted change"), "Commit and push, or copy the files elsewhere.", weight: changed))
    }
    let ignored = entries.filter { $0.hasPrefix("!!") }.map { String($0.dropFirst(3)) }.filter { path in
        let parts = path.split(separator: "/").map(String.init)
        return !parts.contains(where: Junk.contains) && !Credentials.matches(parts.last ?? "")
    }
    if !ignored.isEmpty && !release {
        result.append(finding(.check, plural(ignored.count, "item") + " ignored by Git",
                              "Never pushed: " + ignored.prefix(5).joined(separator: ", ") + (ignored.count > 5 ? "…" : "")))
    }

    // A linked worktree shares branches and stashes with its main project.
    let dotGit = repo.appendingPathComponent(".git")
    if let link = try? String(contentsOf: dotGit, encoding: .utf8), link.contains("/worktrees/") { return result }

    let stashCount = stashes.split(separator: "\n").count
    if stashCount > 0 {
        result.append(finding(.loss, plural(stashCount, "stash", "stashes"), "Stashes are never pushed. Turn them into commits to keep them.", weight: stashCount * 3))
    }

    let names = remotes.split(separator: "\n").map(String.init)
    // A remote on this same disk is not a backup.
    let offMachine = names.filter { n in
        guard let url = git(repo, "remote", "get-url", n)?.trimmingCharacters(in: .whitespacesAndNewlines) else { return false }
        if url.hasPrefix("/Volumes/") || url.hasPrefix("file:///Volumes/") { return true }
        if url.hasPrefix("file://") || url.hasPrefix("/") || url.hasPrefix(".") || url.hasPrefix("~") { return false }
        return url.contains(":")
    }
    let hasCommits = !refs.isEmpty || detached
    if offMachine.isEmpty {
        if hasCommits {
            result.append(finding(.loss, "Exists only on this Mac",
                                  names.isEmpty ? "No remote is set up. Push it to GitHub or similar." : "Its remote is a folder on this same Mac.", weight: 1000))
        }
    } else if hasCommits {
        let args = ["rev-list", "--count", "--branches"] + (detached && !release ? ["HEAD"] : []) + ["--not"] + offMachine.map { "--remotes=\($0)" }
        guard let count = Git.count(git, repo, args) else {
            result.append(finding(.check, "Unpushed commits could not be counted", "Check this project by hand.", .incomplete))
            return result
        }
        if count > 0 {
            result.append(finding(.loss, plural(count, "unpushed commit"), "Push your branches. Based on the last time this project contacted its remote.", weight: count * 3))
        }
    }
    return result
}

/// Tools such as nvm are Git projects parked on a downloaded release tag. That is
/// not the user's work, as long as somebody else made that release and nothing in
/// the local history (which installers may clear) was committed here.
private func isUntouchedRelease(_ repo: URL, _ git: Git) -> Bool {
    func line(_ text: String?) -> String? { text?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    guard git(repo, "describe", "--tags", "--exact-match", "HEAD") != nil,
          let me = line(git(repo, "config", "user.email")), !me.isEmpty,
          let people = line(git(repo, "log", "-1", "--format=%ae%n%ce")), !people.contains(me),
          let log = git(repo, "reflog", "show", "--format=%gs", "HEAD") else { return false }
    return log.split(separator: "\n").allSatisfy { entry in
        ["checkout:", "clone:", "fetch", "pull"].contains(where: entry.hasPrefix)
    }
}

extension Git {
    static func count(_ git: Git, _ repo: URL, _ args: [String]) -> Int? {
        run(git.executable, ["-C", repo.path] + args).flatMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }
}
