// MailComposer.swift

import MessageUI
import SwiftUI

// MARK: - MailDraft

struct MailDraft: Identifiable {
    let id = UUID()
    let recipient: String
    let subject: String
    let attachment: Data
    let fileName: String
}

// MARK: - MailComposer

/// The system mail sheet with a file attached; `mailto:` links can't attach one. Only where Mail has an account:
/// check `MFMailComposeViewController.canSendMail()` first.
struct MailComposer: UIViewControllerRepresentable {
    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let dismiss: DismissAction

        init(dismiss: DismissAction) { self.dismiss = dismiss }

        func mailComposeController(
            _: MFMailComposeViewController,
            didFinishWith _: MFMailComposeResult,
            error _: Error?,
        ) {
            dismiss()
        }
    }

    @Environment(\.dismiss) private var dismiss

    let draft: MailDraft

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        controller.setToRecipients([draft.recipient])
        controller.setSubject(draft.subject)
        controller.addAttachmentData(draft.attachment, mimeType: "text/plain", fileName: draft.fileName)
        return controller
    }

    func updateUIViewController(_: MFMailComposeViewController, context _: Context) {}
}
