// Navigation.swift

import SwiftUI

final class Navigation {
    static let shared = Navigation()
    
    enum Route {
        case paywall
    }
    
    func present(_ route: Route) {
        guard let topViewController = UIApplication.topViewController else {
            return
        }
        if let routeHostingController = topViewController as? RouteHostingController, routeHostingController.route == route {
            return
        }
        let viewController = RouteHostingController(route: route, rootView: view(for: route))
        viewController.sheetPresentationController?.preferredCornerRadius = 30
        topViewController.present(viewController, animated: true)
    }
    
    func view(for route: Route) -> some View {
        switch route {
            case .paywall: PaywallView()
        }
    }
}

final class RouteHostingController: UIHostingController<AnyView> {
    let route: Navigation.Route
    
    init(route: Navigation.Route, rootView: some View) {
        self.route = route
        super.init(rootView: AnyView(rootView))
    }
    
    @MainActor @preconcurrency required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
