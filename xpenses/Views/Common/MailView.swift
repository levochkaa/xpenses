// MailView.swift

import SwiftUI
import MessageUI

struct MailView: UIViewControllerRepresentable {
    let subject: String
    let toRecipients: [String]
    let body: String
    
    @Environment(\.dismiss) private var dismiss
    
    func sendMailByURL() {
        if let firstRecipent = toRecipients.first,
           let url = URL(
            string: """
                   mailto:\(firstRecipent)\
                   ?cc=\(toRecipients[1...].joined(separator: ","))\
                   &subject=\(subject)\
                   &body=\(body)
                   """
           )
        {
            UIApplication.shared.open(url)
        } else {
            UIApplication.shared.open(URL(string: "mailto://")!)
        }
    }
    
    static var canSendMail: Bool {
        MFMailComposeViewController.canSendMail()
    }
    
    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.setSubject(subject)
        vc.setToRecipients(toRecipients)
        vc.setMessageBody(body, isHTML: false)
        vc.mailComposeDelegate = context.coordinator
        return vc
    }
    
    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss)
    }
    
    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let dismiss: DismissAction
        
        init(dismiss: DismissAction) {
            self.dismiss = dismiss
        }
        
        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: (any Error)?
        ) {
            dismiss()
        }
    }
}
