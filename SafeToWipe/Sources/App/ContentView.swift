import AppKit
import Core
import SwiftUI

struct ContentView: View {
    @StateObject var model = ScanModel()

    var body: some View {
        Group {
            switch model.phase {
            case .idle: StartView(model: model)
            case .scanning: ProgressPage(model: model)
            case .done:
                NavigationSplitView {
                    PlaceList(model: model).navigationSplitViewColumnWidth(min: 270, ideal: 310, max: 420)
                } detail: {
                    detail
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .safeAreaInset(edge: .top, spacing: 0) { Header(model: model) }
                }
            }
        }
        .frame(minWidth: 760, minHeight: 500)
        // The black layer keeps the glass deep and the text readable over any wallpaper.
        .background(WindowGlass().overlay(Color.black.opacity(0.4)).ignoresSafeArea())
        .toolbarBackground(.hidden, for: .windowToolbar)
        .tint(.white)
        .preferredColorScheme(.dark)
        .onAppear { NSApp.appearance = NSAppearance(named: .darkAqua) } // also covers menus and the folder picker
        .toolbar {
            ToolbarItem {
                Button("Choose Folder…", systemImage: "folder") { model.chooseFolder() }
                    .help("Scan a different folder")
                    .disabled(model.phase == .scanning)
            }
        }
    }

    @ViewBuilder private var detail: some View {
        if let place = model.places.first(where: { $0.id == model.selection }) {
            PlaceDetail(model: model, place: place)
        } else if model.selection == ScanModel.backupsID {
            BackupsDetail(model: model)
        } else {
            Checklist(model: model)
        }
    }
}

// MARK: - Before and during the scan

struct StartView: View {
    @ObservedObject var model: ScanModel

    var body: some View {
        VStack(spacing: 28) {
            VStack(spacing: 8) {
                Mark(size: 72).padding(.bottom, 14)
                Text("Is this Mac safe to wipe?").font(.largeTitle.weight(.semibold))
                Text(model.isHome ? "Find what you would lose before you sell, return or erase it."
                                  : "Checking only “\(model.folder.lastPathComponent)”.")
                    .font(.title3).foregroundStyle(.secondary)
            }
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 12) {
                line("chevron.left.forwardslash.chevron.right", "Code that was never pushed")
                line("externaldrive.badge.xmark", "Files with no backup")
                line("key", "Keys and passwords left in files")
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 20)
            .glass(18)
            VStack(spacing: 12) {
                Button { model.scan() } label: { Text("Scan").frame(width: 140) }
                    .buttonStyle(MainButton())
                    .keyboardShortcut(.defaultAction)
                Text("Nothing is changed, deleted or sent anywhere.\nmacOS may ask you to allow access to some folders.")
                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func line(_ icon: String, _ text: String) -> some View {
        GridRow {
            Image(systemName: icon).symbolRenderingMode(.hierarchical).foregroundStyle(.primary).font(.title3).gridColumnAlignment(.center).accessibilityHidden(true)
            Text(text)
        }
    }
}

struct ProgressPage: View {
    @ObservedObject var model: ScanModel

    var body: some View {
        VStack(spacing: 16) {
            Mark(size: 56).padding(.bottom, 6)
            Text("Scanning…").font(.title.weight(.semibold))
            ProgressView(value: model.fraction).frame(width: 320)
            Text(model.current.isEmpty ? "Starting" : "Checking \(model.current)")
                .foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle).frame(width: 320)
            Button("Cancel") { model.cancel() }.keyboardShortcut(.cancelAction)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Results

struct Header: View {
    @ObservedObject var model: ScanModel

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: look.icon).font(.system(size: 32)).foregroundStyle(.primary).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(look.title).font(.title2.bold())
                Text(look.subtitle).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Scan Again", systemImage: "arrow.clockwise") { model.scan() }.controlSize(.large).buttonBorderShape(.capsule)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glass(18)
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private var look: (icon: String, title: String, subtitle: String) {
        let skipped = model.ignoredPlaces.count
        let note = skipped == 0 ? "" : ", \(skipped) ignored"
        let left = plural(model.placesLeft, "place") + " left to deal with" + note
        switch model.verdict {
        case .red: return ("xmark.octagon.fill", "Don’t wipe yet", left)
        case .amber: return ("exclamationmark.triangle.fill", "Almost there", left)
        case .green where model.manualLeft > 0:
            return ("checklist", "Scan list is clear" + note, "\(plural(model.manualLeft, "thing")) left to check yourself")
        case .green where !model.isHome:
            return ("checkmark.circle.fill", "“\(model.folder.lastPathComponent)” is clear" + note, "Only this folder was scanned, not the whole Mac.")
        case .green:
            return ("checkmark.circle.fill", "Ready to wipe" + note, "Everything on your list is dealt with.")
        }
    }
}

struct PlaceList: View {
    @ObservedObject var model: ScanModel

    var body: some View {
        VStack(spacing: 0) {
            Picker("Show", selection: $model.filter) {
                Text("All \(model.placesLeft)").tag(Core.Category?.none)
                ForEach(Core.Category.allCases, id: \.self) { c in
                    if model.active.contains(where: { $0.findings.contains { $0.category == c } }) {
                        Text("\(c.rawValue) \(model.count(c))").tag(Core.Category?.some(c))
                    }
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            List(selection: $model.selection) {
                ForEach(model.visible) { row($0) }
                Section("Before you wipe") {
                    HStack(spacing: 10) {
                        Image(systemName: "externaldrive").foregroundStyle(.secondary).frame(width: 18)
                        Text("Backups").foregroundStyle(.primary)
                        Spacer()
                        if model.backups.noneFound { Text("None found").fontWeight(.semibold).foregroundStyle(.primary) }
                        if model.backups.timeMachine == .needsAccess { Text("Needs access").fontWeight(.semibold).foregroundStyle(.primary) }
                    }
                    .padding(.vertical, 4)
                    .tag(ScanModel.backupsID)
                    HStack(spacing: 10) {
                        Image(systemName: model.manualLeft == 0 ? "checkmark.circle.fill" : "checklist")
                            .foregroundStyle(.secondary)
                            .frame(width: 18)
                        Text("Check these yourself").foregroundStyle(.primary)
                        Spacer()
                        if model.manualLeft > 0 { Text("\(model.manualLeft)").foregroundStyle(.secondary) }
                    }
                    .padding(.vertical, 4)
                    .tag(ScanModel.checklistID)
                }
                if !model.ignoredPlaces.isEmpty {
                    Section("Ignored") { ForEach(model.ignoredPlaces) { row($0).opacity(0.6) } }
                }
            }
            .listStyle(.sidebar)
        }
    }

    private func row(_ place: Place) -> some View {
        let open = model.open(place)
        return HStack(spacing: 10) {
            StatusIcon(severity: open.map(\.severity).max())
            VStack(alignment: .leading, spacing: 2) {
                Text(place.name).fontWeight(.medium).foregroundStyle(.primary).lineLimit(1)
                Text(open.isEmpty ? "Done" : open.map(\.title).joined(separator: ", "))
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .tag(place.id)
        .help(place.url.path)
        .contextMenu { PlaceActions(model: model, place: place) }
    }
}

struct StatusIcon: View {
    let severity: Severity?   // nil means done

    var body: some View {
        switch severity {
        case .loss: Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.primary).frame(width: 18).accessibilityLabel("Would be lost")
        case .check: Image(systemName: "eye.circle").foregroundStyle(.primary).frame(width: 18).accessibilityLabel("Worth a look")
        case nil: Image(systemName: "checkmark.circle.fill").foregroundStyle(.secondary).frame(width: 18).accessibilityLabel("Done")
        }
    }
}

struct PlaceActions: View {
    @ObservedObject var model: ScanModel
    let place: Place

    var body: some View {
        Button("Show in Finder", systemImage: "folder") { NSWorkspace.shared.activateFileViewerSelecting([place.url]) }
        Button("Open in Terminal", systemImage: "terminal") { model.openTerminal(place.url) }
        Button("Copy Path", systemImage: "doc.on.doc") { model.copyPath(place.url) }
        if model.ignored.contains(place.id) {
            Button("Stop Ignoring", systemImage: "eye") { model.setIgnored(place, false) }
        } else {
            Button("Ignore", systemImage: "eye.slash") { model.setIgnored(place, true) }
                .help("Leave this out of the verdict, now and in later scans")
        }
    }
}

struct PlaceDetail: View {
    @ObservedObject var model: ScanModel
    let place: Place

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(place.name).font(.title.weight(.semibold))
                    Text((place.url.path as NSString).abbreviatingWithTildeInPath)
                        .foregroundStyle(.secondary).textSelection(.enabled)
                }
                HStack { PlaceActions(model: model, place: place) }.labelStyle(.titleOnly)
                section("Would be lost", place.findings.filter { $0.severity == .loss })
                section("Worth a look", place.findings.filter { $0.severity == .check })
                if place.findings.count > 1 {
                    let done = model.isDone(place)
                    Button(done ? "Untick All" : "Tick All") { model.setAll(place, done: !done) }
                }
            }
            .padding(24)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private func section(_ title: String, _ findings: [Finding]) -> some View {
        if !findings.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                Rows {
                    ForEach(findings) { f in
                        if f.id != findings.first?.id { Divider().padding(.leading, 14) }
                        CheckRow(title: f.title, detail: f.detail, done: model.handled.contains(f.id)) { model.toggle(f) }
                    }
                }
            }
        }
    }
}

/// Rows grouped in one panel, as in System Settings.
struct Rows<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .background(Color(nsColor: .quaternarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct CheckRow: View {
    let title: String
    let detail: String
    let done: Bool
    let toggle: () -> Void

    var body: some View {
        Toggle(isOn: Binding(get: { done }, set: { _ in toggle() })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).strikethrough(done).foregroundStyle(done ? .secondary : .primary)
                Text(detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .toggleStyle(.checkbox)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }
}

struct BackupsDetail: View {
    @ObservedObject var model: ScanModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Backups").font(.title.weight(.semibold))
                    Text(model.backups.noneFound ? "No backup was found on this Mac. Make one before you wipe it."
                                                 : "Backed up items are marked “Worth a look”, so you can confirm them yourself.")
                        .foregroundStyle(.secondary)
                }
                Rows {
                    timeMachine
                    Divider().padding(.leading, 14)
                    line("iCloud", model.backups.desktopInICloud ? "Desktop and Documents are syncing." : "Desktop and Documents are not syncing.",
                         on: model.backups.desktopInICloud)
                    ForEach(model.backups.cloudApps, id: \.self) { app in
                        Divider().padding(.leading, 14)
                        line(app, "Files in its Library folder are not listed. Check that it says everything is up to date.", on: true)
                    }
                    ForEach(model.backups.synced, id: \.url) { folder in
                        Divider().padding(.leading, 14)
                        line(folder.service, "Syncs \((folder.url.path as NSString).abbreviatingWithTildeInPath).", on: true)
                    }
                }
                Text("Other backups, such as copies on a USB drive, other folders that Google Drive mirrors, or Backblaze, can’t be seen. Tick those items yourself.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .padding(24)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var timeMachine: some View {
        switch model.backups.timeMachine {
        case .notSetUp: line("Time Machine", "Not set up.", on: false)
        case .neverRan: line("Time Machine", "Set up, but no finished backup was found.", on: false)
        case .last(let date): line("Time Machine", "Covers files unchanged since \(date.formatted(date: .abbreviated, time: .shortened)).", on: true)
        case .needsAccess:
            VStack(alignment: .leading, spacing: 10) {
                line("Time Machine", "Set up, but macOS hides the backup date. Turn on Full Disk Access for Safe to Wipe, reopen it, then scan again.", on: false)
                Button("Open Full Disk Access Settings") { model.openFullDiskAccess() }.padding([.leading, .bottom], 14)
            }
        }
    }

    private func line(_ title: String, _ detail: String, on: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: on ? "checkmark.circle.fill" : "minus.circle")
                .foregroundStyle(on ? .primary : .secondary)
                .accessibilityLabel(on ? "Found" : "Not found")
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }
}

struct Checklist: View {
    @ObservedObject var model: ScanModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Check these yourself").font(.title.weight(.semibold))
                    Text("The scan can’t see these, so tick them off by hand.").foregroundStyle(.secondary)
                }
                Rows {
                    ForEach(ManualCheck.all) { item in
                        if item.id != ManualCheck.all.first?.id { Divider().padding(.leading, 14) }
                        CheckRow(title: item.id, detail: item.detail, done: model.manualDone.contains(item.id)) {
                            if model.manualDone.remove(item.id) == nil { model.manualDone.insert(item.id) }
                        }
                    }
                }
                if model.verdict == .green && model.manualLeft == 0 && model.isHome {
                    Text("To erase this Mac, open System Settings → General → Transfer or Reset → Erase All Content and Settings.")
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(24)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
