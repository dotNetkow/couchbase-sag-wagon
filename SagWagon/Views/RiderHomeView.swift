import SagCore
import SwiftUI

struct RiderHomeView: View {
    @EnvironmentObject var model: AppModel
    @State private var text = ""
    @State private var showSettings = false
    @State private var showReady = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        NavigationStack {
            // A List, not a ScrollView, for the status card's swipe action.
            List {
                Group {
                    DemoLocationBadge()
                    if model.myRequest != nil, model.myStatus != nil {
                        RequestStatusCard()
                            .swipeActions(edge: .trailing) {
                                if model.myStatus?.canClear == true {
                                    Button("Delete", systemImage: "trash", role: .destructive) {
                                        Task { await model.clearStatus() }
                                    }
                                }
                            }
                    }
                    searchBox
                    if let outcome = model.lastSearch {
                        if outcome.noGoodMatch {
                            NoGoodMatchCard()
                        } else {
                            ForEach(outcome.results, id: \.guideId) { r in
                                if let guide = model.guides[r.guideId] {
                                    NavigationLink(value: guide.id) { GuideRow(guide: guide) }
                                        .navigationLinkIndicatorVisibility(.hidden)
                                }
                            }
                        }
                        Text(String(format: "Searched on this phone in %.0f ms", outcome.milliseconds))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }
            .listStyle(.plain)
            .navigationTitle("What's wrong?")
            .navigationDestination(for: String.self) { id in
                if let guide = model.guides[id] { GuideView(guide: guide) }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showReady = true } label: { Label("Ready for offline", systemImage: "checklist") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showReady) { ReadyView() }
            .safeAreaInset(edge: .bottom) { RequestSagButton(guideId: nil, note: text) }
        }
    }

    private var searchBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Describe the problem in your own words.").font(.headline)
            HStack {
                TextField("e.g. chain keeps falling off", text: $text, axis: .vertical)
                    .font(.title3)
                    .textFieldStyle(.roundedBorder)
                    .focused($searchFocused)
                    .submitLabel(.search)
                    .onSubmit { Task { await model.search(text) } }
                Button {
                    searchFocused = false
                    Task { await model.search(text) }
                } label: {
                    Image(systemName: "magnifyingglass").font(.title2)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("Search")
            }
            if model.filterByCarriedParts {
                Text("Only guides that need parts you carry").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct GuideRow: View {
    let guide: Guide
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(guide.title).font(.title3.bold()).multilineTextAlignment(.leading)
            RideabilityBadge(rideability: guide.rideability)
            HStack(spacing: 16) {
                Label("\(guide.minutes) min", systemImage: "clock")
                Label(guide.tools.joined(separator: ", "), systemImage: "wrench.and.screwdriver")
                    .lineLimit(2)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

/// S4: never show a weak match as an answer.
struct NoGoodMatchCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("No good match", systemImage: "questionmark.circle").font(.title3.bold())
            Text("None of the repair guides fit closely enough. Try other words, or request SAG.")
                .font(.body)
            RequestSagButton(guideId: nil, note: "")
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}
