import SwiftUI

struct EmptyStateView: View {
    @Environment(\.openURL) private var openURL
    @State private var showsFirstCardGuide = false
    @State private var isOpeningFirstCard = false
    @AppStorage(UserDefaultsKeys.outputLanguagePreference, store: UserDefaults(suiteName: appGroupID))
    private var outputLanguageRawValue = OutputLanguagePreference.automatic.rawValue

    private let firstCardURL = URL(string: "https://omnisift.app/save-ai-answers.html")!

    private var strings: AppStrings {
        AppStrings(rawPreferenceValue: outputLanguageRawValue)
    }

    var body: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.08))
                    .frame(width: 98, height: 98)

                Image(systemName: "square.and.arrow.up.on.square")
                    .font(.system(size: 38))
                    .foregroundStyle(Color.accentColor)
            }

            VStack(spacing: 8) {
                Text(strings.startCollecting)
                    .font(.title2.weight(.bold))

                Text(strings.emptyStateDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }

            firstCardSafariPrompt

            VStack(alignment: .leading, spacing: 16) {
                InstructionRow(
                    step: "1",
                    icon: "hand.tap",
                    text: strings.instructionOpen
                )
                InstructionRow(
                    step: "2",
                    icon: "square.and.arrow.up",
                    text: strings.instructionShare
                )
                InstructionRow(
                    step: "3",
                    icon: "app.fill",
                    text: strings.instructionChooseApp
                )
                InstructionRow(
                    step: "4",
                    icon: "sparkles",
                    text: strings.instructionAI
                )
            }
            .padding(20)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
        .frame(maxWidth: 460)
        .padding(.horizontal, 32)
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity)
    }

    private var firstCardSafariPrompt: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "safari.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(strings.createFirstCardInSafari)
                        .font(.headline)
                    Text(strings.firstCardSafariDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button {
                showsFirstCardGuide = true
            } label: {
                Label(strings.createFirstCardInSafari, systemImage: "safari")
                    .font(.headline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            Text(strings.firstCardSafariNote)
                .font(.caption)
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.accentColor.opacity(0.22), lineWidth: 1)
        }
        .sheet(isPresented: $showsFirstCardGuide) {
            firstCardGuideSheet
        }
    }

    private var firstCardGuideSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(strings.firstCardGuideTitle)
                        .font(.title2.weight(.bold))
                    Text(strings.firstCardGuideDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 14) {
                    InstructionRow(step: "1", icon: "square.and.arrow.up", text: strings.firstCardStepOpenShare)
                    InstructionRow(step: "2", icon: "app.badge", text: strings.firstCardStepChooseOmniSift)
                    InstructionRow(step: "3", icon: "checkmark.circle.fill", text: strings.firstCardStepTapSave)
                }
                .padding(16)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                Button {
                    openFirstCardPage()
                } label: {
                    Label(isOpeningFirstCard ? strings.openingSafari : strings.openSafari, systemImage: "safari")
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isOpeningFirstCard)

                Spacer(minLength: 0)
            }
            .padding(22)
            .navigationTitle(strings.createFirstCardInSafari)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(strings.cancel) {
                        showsFirstCardGuide = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func openFirstCardPage() {
        isOpeningFirstCard = true
        openURL(firstCardURL) { accepted in
            Task { @MainActor in
                isOpeningFirstCard = false
                if accepted {
                    showsFirstCardGuide = false
                }
            }
        }
    }
}

struct InstructionRow: View {
    let step: String
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Text(step)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color.accentColor, in: Circle())

            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)

            Text(text)
                .font(.subheadline)
        }
    }
}

#Preview {
    EmptyStateView()
}
