// URL.swift

import SwiftUI

extension URL: @retroactive Identifiable {
    public var id: URL { self }
    
    static let terms = URL(string: "https://project10868033.tilda.ws/xpenses/terms")!
    static let privacy = URL(string: "https://project10868033.tilda.ws/xpenses/privacy")!
    static let settings = URL(string: UIApplication.openSettingsURLString)!
}
