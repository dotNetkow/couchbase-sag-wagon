import SagCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var demoOn = true
    @State private var demoMile = 62.4
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Who is using this phone") {
                    Picker("Role (debug)", selection: $model.role) {
                        ForEach(AppRole.allCases) { Text($0.label).tag($0) }
                    }
                    if model.role == .rider {
                        LabeledField("Rider name", text: $model.riderName)
                        LabeledField("Bib number", text: $model.bib).keyboardType(.numberPad)
                    }
                }
                Section {
                    Text(model.syncState.label)
                    LabeledField("App Services user name", text: $model.username)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    if model.config.endpointURL == nil {
                        Text("No endpoint configured. The app works fully offline; sync is off.")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else if model.hasCredentials {
                        Button("Sign out of sync", role: .destructive) { model.signOut() }
                    } else {
                        SecureField("Password", text: $password)
                        Button("Sign in and sync") { model.signIn(password: password); password = "" }
                            .disabled(password.isEmpty)
                    }
                } header: { Text("Sync with App Services") } footer: {
                    Text("Passwords are stored in the iPhone Keychain only.")
                }
                Section("Location") {
                    Toggle("Demo location", isOn: $demoOn)
                    if demoOn {
                        Stepper(String(format: "Mile %.1f", demoMile), value: $demoMile, in: 0...(model.route?.totalMiles ?? 100), step: 0.1)
                        Text("Places you on the route for indoor demos. Clearly labeled while on.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    if !model.location.isAllowed && !demoOn {
                        Button("Allow location") { model.location.requestPermission() }
                    }
                }
                if model.role == .rider {
                    Section("Parts I'm carrying (S8)") {
                        Toggle("Only show guides I have parts for", isOn: $model.filterByCarriedParts)
                        ForEach(model.allParts, id: \.self) { part in
                            Toggle(part, isOn: Binding(get: { model.carriedParts.contains(part) },
                                                       set: { on in
                                                           if on { model.carriedParts.insert(part) }
                                                           else { model.carriedParts.remove(part) } }))
                        }
                    }
                }
                Section("Debug") {
                    NavigationLink("Compare semantic and keyword search") { CompareSearchView() }
                    Button("Reset demo", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onAppear {
                demoOn = model.location.demoMile != nil
                demoMile = model.location.demoMile ?? 62.4
            }
            .onChange(of: demoOn) { _, on in model.location.demoMile = on ? demoMile : nil; model.location.refresh() }
            .onChange(of: demoMile) { _, mile in if demoOn { model.location.demoMile = mile } }
            .onChange(of: model.username) { _, _ in model.startSyncIfConfigured() }
            .confirmationDialog("Delete all requests and dispatches on this phone?", isPresented: $confirmReset) {
                Button("Reset demo", role: .destructive) { Task { await model.resetDemo() } }
            }
        }
    }
}

/// A text field whose label stays visible once it has a value.
private struct LabeledField: View {
    let label: String
    @Binding var text: String

    init(_ label: String, text: Binding<String>) {
        self.label = label
        _text = text
    }

    var body: some View {
        HStack {
            // The field takes what's left, so a long label isn't cut off.
            Text(label).layoutPriority(1).accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text("Required"))
                .multilineTextAlignment(.trailing)
                .accessibilityLabel(label)
        }
    }
}

/// A1: "Ready for offline".
struct ReadyView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.readiness) { check in
                    HStack(alignment: .top) {
                        Image(systemName: check.ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(check.ok ? .green : .red)
                            .font(.title2)
                        VStack(alignment: .leading) {
                            Text(check.title).font(.headline)
                            Text((check.ok ? "OK. " : "Not ready. ") + check.detail).font(.subheadline)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                Section { EmergencyFooter() }
            }
            .navigationTitle("Ready for offline")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .topBarLeading) {
                    Button("Check again") { Task { await model.runReadinessChecks() } }
                }
            }
            .task { await model.runReadinessChecks() }
        }
    }
}

/// S9: semantic and keyword results side by side for the same query.
struct CompareSearchView: View {
    @EnvironmentObject var model: AppModel
    @State private var text = "chain keeps falling off when I shift down"

    var body: some View {
        List {
            Section {
                TextField("Query", text: $text)
                Button("Search both") { Task { await model.search(text) } }
            }
            HStack(alignment: .top) {
                column("Semantic (vector)", model.lastSearch?.results ?? [], showDistance: true)
                Divider()
                column("Keyword (full-text)", model.keywordResults, showDistance: false)
            }
        }
        .navigationTitle("Search compare")
    }

    private func column(_ title: String, _ results: [RankedGuide], showDistance: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            if results.isEmpty { Text("No match").foregroundStyle(.secondary) }
            ForEach(results, id: \.guideId) { r in
                VStack(alignment: .leading) {
                    Text(model.guides[r.guideId]?.title ?? r.guideId).font(.subheadline.bold())
                    Text("“\(r.matchedPhrase)”").font(.caption)
                    if showDistance { Text(String(format: "distance %.3f", r.distance)).font(.caption2.monospacedDigit()) }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
