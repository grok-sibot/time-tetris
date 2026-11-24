import SwiftUI
import TimeTetrisCore

struct SettingsView: View {
    @ObservedObject var model: TimeTetrisViewModel
    var showsDoneButton: Bool = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Click sound", isOn: $model.soundEnabled)
                    Toggle("Show best times", isOn: $model.showBestTimes)
                    Toggle("24-hour time", isOn: $model.uses24HourClock)
                    #if os(watchOS)
                    Text("Digital Crown provides haptics while scrubbing time. 24-hour time defaults to your system preference.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    #else
                    Text("A light haptic and soft click play on each dial step. Best times can be hidden from the main screen. 24-hour time defaults to your system preference; turn it off to show am/pm on every clock.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    #endif
                } header: {
                    Text("Feedback")
                }

                Section {
                    faceLegend
                } header: {
                    Text("Face scale")
                }

                Section {
                    stepper("Ideal from", value: $model.thresholds.idealStartHour, range: 0...23)
                    stepper("Ideal until", value: $model.thresholds.idealEndHour, range: 1...24)
                    stepper("Good from", value: $model.thresholds.goodStartHour, range: 0...23)
                    stepper("Good until", value: $model.thresholds.goodEndHour, range: 1...24)
                    stepper("Okay from", value: $model.thresholds.okayStartHour, range: 0...23)
                    stepper("Okay until", value: $model.thresholds.okayEndHour, range: 1...24)
                } header: {
                    Text("Comfort hours")
                } footer: {
                    Text("😍 ideal core, 😊 good work hours, 😐 okay edges. Narrower bands win when they overlap.")
                }

                Section {
                    stepper("Skull from", value: $model.thresholds.skullStartHour, range: 0...23)
                    stepper("Skull until", value: $model.thresholds.skullEndHour, range: 1...24)
                    stepper("Yawn morning from", value: $model.thresholds.yawnMorningStartHour, range: 0...23)
                    stepper("Yawn morning until", value: $model.thresholds.yawnMorningEndHour, range: 1...24)
                    stepper("Yawn evening from", value: $model.thresholds.yawnEveningStartHour, range: 0...23)
                    stepper("Yawn evening until", value: $model.thresholds.yawnEveningEndHour, range: 1...24)
                    Button("Reset defaults") {
                        model.thresholds = .default
                    }
                } header: {
                    Text("Night hours")
                } footer: {
                    Text("💀 really bad overnight core, 🥱 early/late shoulders, 😴 other night hours.")
                }

                Section {
                    LabeledContent("App", value: "Time Tetris")
                    LabeledContent("Version", value: AppVersion.displayString)
                } header: {
                    Text("About")
                } footer: {
                    Text(AppVersion.displayString)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 4)
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            #endif
            .navigationTitle("Settings")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                if showsDoneButton {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, idealWidth: 480, minHeight: 520)
        #endif
    }

    private var faceLegend: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(TimeFace.allCases, id: \.self) { face in
                HStack(spacing: 12) {
                    FaceView(face: face, size: 24)
                    Text(face.accessibilityLabel)
                        .font(.body)
                    Spacer()
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func stepper(_ title: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        Stepper(value: value, in: range) {
            HStack {
                Text(title)
                Spacer()
                Text(TimeTextFormatting.hourLabel(
                    hour: value.wrappedValue % 24,
                    style: model.hourStyle
                ).display)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}
