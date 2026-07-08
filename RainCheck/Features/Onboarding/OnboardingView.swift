import SwiftUI

/// Three beats: the problem (plans die in the scroll), the gesture (share a
/// message to RainCheck), the payoff (a shared list with the people you said
/// it to). Teaching the share-sheet gesture is the whole job here.
struct OnboardingView: View {
    let onFinish: () -> Void
    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                OnboardingPage(
                    symbol: "bubble.left.and.bubble.right.fill",
                    title: "“We should totally…”",
                    message: "Every week you and your people trade plans in chat — restaurants, trips, movies. Then the messages keep coming, and the plans drown."
                ).tag(0)

                OnboardingPage(
                    symbol: "square.and.arrow.up.fill",
                    title: "Share it to RainCheck",
                    message: "Long-press any message in iMessage, Instagram, or WhatsApp → Share → RainCheck. We'll read the “we should” and file it as a real plan, on device."
                ).tag(1)

                OnboardingPage(
                    symbol: "heart.text.square.fill",
                    title: "One list for each of your people",
                    message: "Invite them with one tap — you both see the list, both check things off, and finished plans become memories."
                ).tag(2)
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < 2 {
                    withAnimation { page += 1 }
                } else {
                    onFinish()
                }
            } label: {
                Text(page < 2 ? "Next" : "Start catching plans")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.coral)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(Theme.paper)
    }
}

private struct OnboardingPage: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: symbol)
                .font(.system(size: 64))
                .foregroundStyle(Theme.coral)
            Text(title)
                .font(.display(30))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Spacer()
        }
    }
}
