import UIKit
import Combine

/// Privacy-respecting clipboard nudge. We never read the pasteboard silently —
/// `detectPatterns` tells us *whether* the clipboard looks interesting without
/// triggering iOS's "app pasted from…" banner. The actual read happens only
/// when the user taps the suggestion (an explicit paste).
@MainActor
final class ClipboardWatcher: ObservableObject {
    @Published private(set) var suggestion: String?

    private var lastSeenChangeCount = -1

    func check() {
        let pasteboard = UIPasteboard.general
        guard pasteboard.changeCount != lastSeenChangeCount else { return }
        lastSeenChangeCount = pasteboard.changeCount
        guard pasteboard.hasStrings || pasteboard.hasURLs else {
            suggestion = nil
            return
        }

        pasteboard.detectPatterns(for: [\.probableWebURL]) { [weak self] result in
            Task { @MainActor in
                switch result {
                case .success(let patterns) where patterns.contains(\.probableWebURL):
                    self?.suggestion = "You copied a link"
                case .success:
                    self?.suggestion = "You copied a message"
                case .failure:
                    self?.suggestion = nil
                }
            }
        }
    }

    func dismiss() {
        suggestion = nil
    }
}
