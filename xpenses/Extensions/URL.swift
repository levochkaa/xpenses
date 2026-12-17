// URL.swift

import SwiftUI

extension URL: @retroactive Identifiable {
    public var id: URL { self }

    static let terms = URL(string: "https://xpenses.su/terms")!
    static let privacy = URL(string: "https://xpenses.su/privacy")!
    static let writeReview = URL(string: "https://apps.apple.com/app/id6535679972?action=write-review")!
    static let settings = URL(string: UIApplication.openSettingsURLString)!
}
