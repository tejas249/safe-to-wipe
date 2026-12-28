import Foundation

/// Folders that can be downloaded or rebuilt, so losing them does not matter.
enum Junk {
    static let names: Set<String> = [
        "node_modules", ".build", "DerivedData", "Pods", "venv", ".venv", "__pycache__", ".next", ".nuxt",
        ".turbo", ".gradle", ".cache", ".pytest_cache", ".mypy_cache", ".ruff_cache", ".tox", ".parcel-cache",
        ".svelte-kit", ".DS_Store", ".localized", "dist", "build", "target", "coverage", ".vercel", "next-env.d.ts",
    ]
    static func contains(_ name: String) -> Bool {
        names.contains(name) || name.hasPrefix(".next-") || name.hasSuffix(".pyc") || name.hasSuffix(".tsbuildinfo") || name.hasSuffix(".egg-info")
    }
    /// Skipped while walking. "build", "dist" and "target" are left out because
    /// outside a code project they may be somebody's real folder.
    static let skippedFolders: Set<String> = names.subtracting(["dist", "build", "target", "coverage"])
}

/// Finds credentials by name and location. Contents are never reported.
enum Credentials {
    static func matches(_ name: String) -> Bool {
        let n = name.lowercased()
        if n == ".env" || n == ".envrc" { return true }
        if n.hasPrefix(".env.") { return ![".example", ".sample", ".template", ".dist"].contains(where: n.hasSuffix) }
        return [".p12", ".pfx", ".p8", ".keystore", ".jks", ".mobileprovision", ".ovpn", ".kdbx"].contains(where: n.hasSuffix)
    }

    static func inHome(_ home: URL) -> [Finding] {
        var found: [Finding] = []
        func add(_ path: String, _ title: String, _ detail: String, place: String = "", _ name: String = "Saved logins") {
            found.append(Finding(.credentials, .check, title, detail, url: home.appendingPathComponent(path),
                                 place: place.isEmpty ? home : home.appendingPathComponent(place), placeName: name))
        }
        func text(_ path: String) -> String? { try? String(contentsOf: home.appendingPathComponent(path), encoding: .utf8) }
        let fm = FileManager.default

        for name in ((try? fm.contentsOfDirectory(atPath: home.path + "/.ssh")) ?? []).sorted() {
            if let head = text(".ssh/" + name)?.prefix(100), head.contains("PRIVATE KEY-----") {
                add(".ssh/" + name, name, "Copy it to your new Mac, or remove it from GitHub and your servers.", place: ".ssh", "SSH keys")
            }
        }
        if let keys = try? fm.contentsOfDirectory(atPath: home.path + "/.gnupg/private-keys-v1.d"), !keys.isEmpty {
            add(".gnupg/private-keys-v1.d", "GPG private keys", "Export them if you sign or decrypt anything with them.")
        }
        let known = [
            (".aws/credentials", "AWS credentials", "aws_secret_access_key"),
            (".kube/config", "Kubernetes login", "users:"),
            (".npmrc", "npm login", "_authToken"),
            (".netrc", "Saved server passwords", "password"),
            (".docker/config.json", "Docker login", "\"auth\":"),
            (".config/gcloud/application_default_credentials.json", "Google Cloud login", "{"),
            (".config/gh/hosts.yml", "GitHub command line login", "oauth_token"),
        ]
        for (path, title, marker) in known where text(path)?.contains(marker) == true {
            add(path, title, "Sign out or revoke it before the Mac leaves you.")
        }
        return found
    }
}
