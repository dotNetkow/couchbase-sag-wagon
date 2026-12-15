import SagCore
import SwiftUI

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Group {
            if let error = model.startupError {
                ContentUnavailableView("SAG Wagon couldn't start", systemImage: "exclamationmark.triangle",
                                       description: Text(error))
            } else if !model.isReady {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Getting repair guides ready…").font(.title3)
                }
            } else {
                switch model.role {
                case .rider: RiderHomeView()
                case .sag: DispatchListView()
                }
            }
        }
        .alert(model.userMessage ?? "", isPresented: Binding(get: { model.userMessage != nil },
                                                             set: { if !$0 { model.userMessage = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }
}

/// Shown on every rider screen (A3).
struct EmergencyFooter: View {
    var body: some View {
        Label(emergencyDisclaimer, systemImage: "cross.case")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(emergencyDisclaimer)
    }
}

/// A4: shown above all results when the text suggests injury or illness.
struct Call911Banner: View {
    var body: some View {
        Link(destination: URL(string: "tel://911")!) {
            HStack(spacing: 12) {
                Image(systemName: "phone.fill").font(.title2)
                VStack(alignment: .leading) {
                    Text("Call 911").font(.title2.bold())
                    Text(InjuryCheck.bannerText).font(.body)
                }
                Spacer()
            }
            .padding()
            .foregroundStyle(.white)
            .background(Color.red, in: RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityLabel("Call 911. \(InjuryCheck.bannerText)")
    }
}

/// Demo location must be labeled clearly whenever it is on (section 9).
struct DemoLocationBadge: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        if let mile = model.location.demoMile {
            Label(String(format: "DEMO LOCATION: mile %.1f", mile), systemImage: "location.slash")
                .font(.caption.bold())
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Color.orange.opacity(0.25), in: Capsule())
                .accessibilityLabel("Demo location is on")
        }
    }
}

struct RideabilityBadge: View {
    let rideability: Rideability
    var body: some View {
        Label(rideability.label, systemImage: icon)
            .font(.subheadline.bold())
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(color.opacity(0.18), in: Capsule())
            .foregroundStyle(color)
    }
    private var icon: String {
        switch rideability {
        case .rideOn: return "checkmark.circle"
        case .rideEasy: return "tortoise"
        case .doNotRide: return "xmark.octagon"
        }
    }
    private var color: Color {
        switch rideability {
        case .rideOn: return .green
        case .rideEasy: return .orange
        case .doNotRide: return .red
        }
    }
}
