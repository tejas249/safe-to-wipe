import Core
import Foundation

// Usage: safetowipe-cli <folder> [--summary]
// For test.sh, these replace the backups found on this Mac:
//   --tm-plist=<file>  --tm-date=<unix time>  --dropbox-info=<file>  --no-backups
let args = CommandLine.arguments.dropFirst()
guard let path = args.first(where: { !$0.hasPrefix("--") }) else {
    print("usage: safetowipe-cli <folder> [--summary]")
    exit(2)
}
func option(_ name: String) -> String? {
    args.first { $0.hasPrefix("--\(name)=") }.map { String($0.dropFirst(name.count + 3)) }
}
var backups = Backups.forTests(plist: option("tm-plist"), date: option("tm-date").flatMap(Double.init), dropbox: option("dropbox-info"))
if backups == nil && !args.contains("--no-backups") { backups = .detect() }
let findings = try Scanner(root: URL(fileURLWithPath: path), backups: backups ?? Backups()).scan()
print("verdict: \(Verdict.of(findings).rawValue)")
for category in Category.allCases {
    print("\(category.rawValue): \(findings.filter { $0.category == category }.count)")
}
if !args.contains("--summary") {
    for place in Place.group(findings) {
        for f in place.findings { print("  [\(f.severity)] \(place.name): \(f.title) | \(f.detail)") }
    }
}
