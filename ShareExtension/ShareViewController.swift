import UIKit
import SwiftUI
import UniformTypeIdentifiers
import RainCheckKit

/// Entry point for "long-press message → Share → RainCheck".
/// Extracts text/URL from the host app, hands it to the shared parser, and
/// presents a compact SwiftUI confirm sheet. Saves into the App Group store —
/// the plan is already in the main app the next time it opens.
final class ShareViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        loadSharedContent()
    }

    private func loadSharedContent() {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem])?
            .flatMap { $0.attachments ?? [] } ?? []

        Task { @MainActor in
            var texts: [String] = []
            var url: URL?

            for provider in providers {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                   let loaded = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL {
                    url = loaded
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                          let text = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String {
                    texts.append(text)
                }
            }

            var combined = texts.joined(separator: "\n")
            if let url, !combined.contains(url.absoluteString) {
                combined += (combined.isEmpty ? "" : " ") + url.absoluteString
            }
            presentCaptureSheet(for: combined)
        }
    }

    private func presentCaptureSheet(for text: String) {
        let sheet = CaptureSheet(
            sharedText: text,
            sourceApp: hostAppName(),
            onSave: { [weak self] in self?.complete() },
            onCancel: { [weak self] in self?.cancel() }
        )
        let host = UIHostingController(rootView: sheet)
        addChild(host)
        view.addSubview(host.view)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.didMove(toParent: self)
    }

    /// iOS exposes no public API for the invoking app's identity, so the
    /// keepsake caption falls back to a generic "from your chat".
    private func hostAppName() -> String? { nil }

    private func complete() {
        extensionContext?.completeRequest(returningItems: nil)
    }

    private func cancel() {
        extensionContext?.cancelRequest(withError: CocoaError(.userCancelled))
    }
}
