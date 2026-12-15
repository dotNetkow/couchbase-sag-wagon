import SagCore
import SwiftUI

/// S7/R1: tap 1 opens the sheet, tap 2 confirms.
struct RequestSagButton: View {
    @EnvironmentObject var model: AppModel
    var guideId: String?
    var note: String
    var prominent = false
    @State private var showSheet = false

    var body: some View {
        if !model.hasOpenRequest {
            Button { showSheet = true } label: {
                Label("Request SAG", systemImage: "car.fill")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .padding(prominent ? 0 : 12)
            .background(prominent ? Color.clear : Color(.systemBackground).opacity(0.95))
            .sheet(isPresented: $showSheet) {
                RequestSagSheet(guideId: guideId, initialNote: note)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

struct RequestSagSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    var guideId: String?
    @State var note: String
    @State private var attachGuide = true

    init(guideId: String?, initialNote: String) {
        self.guideId = guideId
        _note = State(initialValue: initialNote)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        Task {
                            await model.requestSag(note: note, guideId: attachGuide ? guideId : nil)
                            dismiss()
                        }
                    } label: {
                        Label("Confirm: send for SAG", systemImage: "car.fill")
                            .font(.title2.bold())
                            .frame(maxWidth: .infinity, minHeight: 54)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .listRowInsets(EdgeInsets())
                }
                Section("Note for the SAG team") {
                    TextField("What happened", text: $note, axis: .vertical).font(.title3)
                    if let guideId, let g = model.guides[guideId] {
                        Toggle("Attach guide: \(g.title)", isOn: $attachGuide)
                    }
                }
                Section("Your location") {
                    if let fix = model.location.lastFix {
                        Text(model.positionText(for: fix) ?? "Location found")
                        Text("Within \(Int(fix.accuracyM)) m").foregroundStyle(.secondary)
                    } else {
                        Text("No location yet. Your request is saved anyway, and the app keeps trying.")
                    }
                    DemoLocationBadge()
                }
                Section { EmergencyFooter() }
            }
            .navigationTitle("Request SAG")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

/// R4: exactly one status. R5: fallback options until a person confirms.
struct RequestStatusCard: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmRolling = false

    var body: some View {
        if let request = model.myRequest, let status = model.myStatus {
            VStack(alignment: .leading, spacing: 12) {
                Label(status.headline, systemImage: icon(status))
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                if case let .enRoute(eta, updatedAt) = status {
                    if let eta { Text("ETA about \(eta) min").font(.title3) }
                    if let driver = model.myDispatch?.driverName { Text("Driver: \(driver)").font(.title3) }
                    Text("Updated \(updatedAt.formatted(date: .omitted, time: .shortened))")
                        .foregroundStyle(.secondary)
                }
                if let fix = request.location {
                    Text(model.positionText(for: fix) ?? "")
                        .font(.body)
                } else if !status.isFinished {
                    Text("No location yet. Still trying.").font(.body)
                }
                if status.showsFallbackOptions {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Until the SAG team confirms:").font(.headline)
                        Label("Flag down a passing rider for help.", systemImage: "hand.raised")
                        if let url = URL(string: "tel://\(model.config.sagPhoneNumber.filter { $0.isNumber })") {
                            Link(destination: url) {
                                Label("Call SAG at \(model.config.sagPhoneNumber)", systemImage: "phone")
                            }
                        }
                    }
                    .font(.body)
                }
                if model.hasOpenRequest {
                    Button { confirmRolling = true } label: {
                        Label("I'm rolling again", systemImage: "bicycle")
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .confirmationDialog("Cancel your SAG request?", isPresented: $confirmRolling) {
                        Button("Yes, I'm rolling again") { Task { await model.rollingAgain() } }
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
            .accessibilityElement(children: .contain)
        }
    }

    private func icon(_ s: RiderStatus) -> String {
        switch s {
        case .savedNotSent, .cancelSavedNotSent: return "iphone.and.arrow.forward"
        case .sentWaiting: return "hourglass"
        case .received: return "checkmark.circle"
        case .enRoute: return "car.fill"
        case .arrived: return "flag.checkered"
        case .canceled: return "bicycle"
        case .closed: return "checkmark.seal"
        }
    }
}
