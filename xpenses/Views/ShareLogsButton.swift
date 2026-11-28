// ShareLogsButton.swift

import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - ShareLogsButton

/// Builds the logs on tap, with a spinner in the row while it takes, then opens the share sheet. A `ShareLink` built
/// them before showing the sheet, so a tap looked like the app froze.
struct ShareLogsButton<Label: View>: View {
    @State private var preparing = false
    @State private var file: SharedFile?

    @ViewBuilder var label: (_ preparing: Bool) -> Label

    var body: some View {
        Button {
            preparing = true
            Task {
                file = await DiagnosticLogs.file().map(SharedFile.init)
                preparing = false
            }
        } label: {
            label(preparing)
        }
        .disabled(preparing)
        .sheet(item: $file) { file in
            ActivityView(items: [LogsItem(url: file.url)])
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
    }
}

// MARK: - SharedFile

private struct SharedFile: Identifiable {
    let url: URL

    var id: URL { url }
}

// MARK: - LogsItem

/// The log file offered as plain text: typed as a `.log` file, the share sheet drops Save to Files and most apps.
private final class LogsItem: NSObject, UIActivityItemSource {
    let url: URL

    init(url: URL) { self.url = url }

    func activityViewControllerPlaceholderItem(_: UIActivityViewController) -> Any { url }

    func activityViewController(_: UIActivityViewController, itemForActivityType _: UIActivity.ActivityType?) -> Any? {
        url
    }

    func activityViewController(
        _: UIActivityViewController,
        dataTypeIdentifierForActivityType _: UIActivity.ActivityType?,
    ) -> String {
        UTType.plainText.identifier
    }
}

// MARK: - ActivityView

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context _: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_: UIActivityViewController, context _: Context) {}
}
