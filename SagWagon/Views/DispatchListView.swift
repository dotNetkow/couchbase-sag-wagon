import SagCore
import SwiftUI

/// D1 to D5: the SAG team's screen. Live: reloads on every local or synced change.
struct DispatchListView: View {
    @EnvironmentObject var model: AppModel
    @State private var showSettings = false
    @State private var enRouteRow: DispatchRow?

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                List {
                    Section { Label(model.syncState.label, systemImage: "arrow.triangle.2.circlepath") }
                    if model.board.isEmpty {
                        Text("No open requests.").font(.title3)
                    }
                    ForEach(model.board) { row in
                        DispatchRowView(row: row, now: context.date, onEnRoute: { enRouteRow = row })
                    }
                }
            }
            .navigationTitle("SAG dispatch")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(item: $enRouteRow) { row in EnRouteSheet(row: row) }
            .refreshable { await model.reloadRequests() }
        }
    }
}

struct DispatchRowView: View {
    @EnvironmentObject var model: AppModel
    let row: DispatchRow
    let now: Date
    let onEnRoute: () -> Void

    var body: some View {
        let r = row.request
        let fix = describeFix(r.location, now: now)
        VStack(alignment: .leading, spacing: 6) {
            if row.kind == .standDown {
                Label("Stand down driver", systemImage: "hand.raised.fill")
                    .font(.title2.bold()).foregroundStyle(.red)
                Text("\(r.riderName) is rolling again.").font(.headline)
            }
            HStack {
                Text("\(r.riderName) · Bib \(r.bib)").font(.headline)
                Spacer()
                Text("Waiting \(describeWait(since: r.createdAt, now: now))").font(.subheadline)
            }
            if !r.note.isEmpty { Text(r.note) }
            if let gid = r.guideId, let g = model.guides[gid] {
                Label(g.title, systemImage: "wrench").font(.subheadline)
            }
            if let mile = r.mile { Text(String(format: "Mile %.1f", mile)).font(.subheadline.bold()) }
            HStack {
                if fix.isStale { Image(systemName: "exclamationmark.triangle.fill") }
                Text(fix.isStale ? "OLD FIX: \(fix.text)" : fix.text)
            }
            .font(.subheadline)
            .foregroundStyle(fix.isStale ? .orange : .secondary)
            .accessibilityLabel(fix.isStale ? "Location may be out of date. \(fix.text)" : fix.text)
            if let d = row.dispatch {
                Text("Status: \(d.state.rawValue.replacingOccurrences(of: "_", with: " "))"
                     + (d.etaMinutes.map { ", ETA \($0) min" } ?? ""))
                    .font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                switch row.kind {
                case .standDown:
                    Button("Acknowledge") { Task { await model.acknowledgeStandDown(row) } }
                        .buttonStyle(.borderedProminent).tint(.red)
                case .needsHelp(let next):
                    Button(next.title) {
                        if next == .driverOnTheWay { onEnRoute() } else { Task { await model.perform(next, on: row) } }
                    }
                    .buttonStyle(.borderedProminent)
                }
                Spacer()
                if let loc = r.location,
                   let url = URL(string: "http://maps.apple.com/?ll=\(loc.lat),\(loc.lon)&q=\(r.riderName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Rider")") {
                    Link(destination: url) { Label("Maps", systemImage: "map") }
                }
            }
        }
        .padding(.vertical, 6)
        .listRowBackground(row.kind == .standDown ? Color.red.opacity(0.1) : nil)
    }
}

struct EnRouteSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let row: DispatchRow
    @State private var driver = ""
    @State private var eta = 15

    var body: some View {
        NavigationStack {
            Form {
                TextField("Driver name", text: $driver)
                Stepper("ETA \(eta) min", value: $eta, in: 1...180, step: 5)
                Button("Driver on the way") {
                    Task { await model.perform(.driverOnTheWay, on: row, driverName: driver, eta: eta); dismiss() }
                }
                .buttonStyle(.borderedProminent)
            }
            .navigationTitle("Send a driver")
        }
        .presentationDetents([.medium])
    }
}
