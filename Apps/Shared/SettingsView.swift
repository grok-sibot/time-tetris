import SwiftUI
import OverlapCore

struct SettingsView: View {
    @ObservedObject var model: OverlapViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Click sound", isOn: $model.soundEnabled)
                    #if os(watchOS)
                    Text("Digital Crown provides haptics while scrubbing time.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    #else
                    Text("A light haptic and soft click play on each dial step.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    #endif
                } header: {
                    Text("Feedback")
                }

                Section {
                    stepper("Good from", value: $model.thresholds.goodStartHour, range: 0...23)
                    stepper("Good until", value: $model.thresholds.goodEndHour, range: 1...24)
                    stepper("Okay from", value: $model.thresholds.okayStartHour, range: 0...23)
                    stepper("Okay until", value: $model.thresholds.okayEndHour, range: 1...24)
                    Button("Reset defaults") {
                        model.thresholds = .default
                    }
                } header: {
                    Text("Comfort hours")
                } footer: {
                    Text("Smiling inside the good band. Neutral in the wider okay band. Frowning overnight.")
                }

                Section("About") {
                    LabeledContent("App", value: "Overlap")
                    LabeledContent("Version", value: "1.0.0")
                }
            }
            .navigationTitle("Settings")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func stepper(_ title: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        Stepper(value: value, in: range) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: "%02d:00", value.wrappedValue % 24))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}
