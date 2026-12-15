import SagCore
import SwiftUI

/// S5, S6: steps in large numbered text, readable at arm's length.
struct GuideView: View {
    @EnvironmentObject var model: AppModel
    let guide: Guide

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                DemoLocationBadge()
                if guide.rideability == .doNotRide {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Do not ride", systemImage: "xmark.octagon.fill")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.red)
                        Text("Make the bike safe to move, then request SAG.")
                            .font(.title3)
                        RequestSagButton(guideId: guide.id, note: guide.title, prominent: true)
                    }
                    .padding()
                    .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                } else {
                    RideabilityBadge(rideability: guide.rideability)
                }
                Text(guide.summary).font(.title3)
                HStack(spacing: 16) {
                    Label("\(guide.minutes) min", systemImage: "clock")
                    Label(guide.tools.joined(separator: ", "), systemImage: "wrench.and.screwdriver")
                }
                .font(.body).foregroundStyle(.secondary)
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Text("\(i + 1)")
                            .font(.title.bold().monospacedDigit())
                            .frame(minWidth: 36)
                        Text(step)
                            .font(.title2.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Step \(i + 1). \(step)")
                    Divider()
                }
                EmergencyFooter()
            }
            .padding()
        }
        .navigationTitle(guide.title)
        .navigationBarTitleDisplayMode(.inline)
        // S7: Request SAG reachable from an open guide too.
        .safeAreaInset(edge: .bottom) { RequestSagButton(guideId: guide.id, note: guide.title) }
    }
}
