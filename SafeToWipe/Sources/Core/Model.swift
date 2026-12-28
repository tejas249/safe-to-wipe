import Foundation

public enum Severity: Int, Comparable, Sendable {
    case check = 1   // amber: look at this first
    case loss = 2    // red: would be lost, as far as the scan can tell
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

public enum Category: String, CaseIterable, Sendable {
    case git = "Code"
    case files = "Files"
    case credentials = "Keys"
    case incomplete = "Not checked"
}

public struct Finding: Identifiable, Sendable {
    public let id = UUID()
    public let category: Category
    public let severity: Severity
    public let title: String
    public let detail: String
    /// What to show in Finder for this one finding.
    public let url: URL
    /// The project or folder this belongs to.
    public let place: URL
    public let placeName: String
    /// Rough size of the possible loss, used only for sorting.
    public let weight: Int

    init(_ category: Category, _ severity: Severity, _ title: String, _ detail: String,
         url: URL, place: URL, placeName: String? = nil, weight: Int = 0) {
        self.category = category
        self.severity = severity
        self.title = title
        self.detail = detail
        self.url = url
        self.place = place
        self.placeName = placeName ?? place.lastPathComponent
        self.weight = weight
    }
}

/// Everything found in one project or folder.
public struct Place: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let url: URL
    public let findings: [Finding]

    public var severity: Severity { findings.map(\.severity).max() ?? .check }
    var weight: Int { findings.filter { $0.severity == .loss }.map(\.weight).reduce(0, +) }

    /// Most serious first.
    public static func group(_ findings: [Finding]) -> [Place] {
        Dictionary(grouping: findings) { $0.place.path + "|" + $0.placeName }
            .map { id, items in
                Place(id: id, name: items[0].placeName, url: items[0].place,
                      findings: items.sorted { ($0.severity, $0.weight, $1.title) > ($1.severity, $1.weight, $0.title) })
            }
            .sorted { ($0.severity, $0.weight, $1.name.lowercased()) > ($1.severity, $1.weight, $0.name.lowercased()) }
    }
}

public enum Verdict: String, Sendable {
    case red, amber, green

    /// Worst remaining finding wins. Unreadable places are findings too, so an
    /// incomplete scan can never come out green.
    public static func of(_ findings: [Finding]) -> Verdict {
        switch findings.map(\.severity).max() {
        case .loss: .red
        case .check: .amber
        case nil: .green
        }
    }
}

public func plural(_ n: Int, _ one: String, _ many: String? = nil) -> String {
    "\(n.formatted()) \(n == 1 ? one : many ?? one + "s")"
}
