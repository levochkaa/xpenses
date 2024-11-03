// UIApplication.swift

import SwiftUI

extension UIApplication {
    static var keyWindow: UIWindow? {
        UIApplication
            .shared
            .connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .last { $0.isKeyWindow }
    }
    
    static var rootViewController: UIViewController? {
        keyWindow?.rootViewController
    }
    
    static var topViewController: UIViewController? {
        var topViewController = rootViewController
        while let presentedViewController = topViewController?.presentedViewController {
            topViewController = presentedViewController
        }
        return topViewController
    }
}
