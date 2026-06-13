// Navigation.swift

import SwiftUI

final class Navigation {
    static let shared = Navigation()

    enum Route {
        case paywall(feature: Feature)
        case transaction(transaction: WalletTransaction?)

        enum Erased {
            case paywall, transaction
        }

        var erased: Erased {
            switch self {
            case .paywall: .paywall
            case .transaction: .transaction
            }
        }
    }

    func present(_ route: Route) {
        guard let topViewController = UIApplication.topViewController else {
            return
        }
        if let routeHostingController = topViewController as? RouteHostingController,
           routeHostingController.route.erased == route.erased
        {
            return
        }
        let viewController = RouteHostingController(route: route, rootView: view(for: route))
        viewController.sheetPresentationController?.preferredCornerRadius = 30
        topViewController.present(viewController, animated: true)
    }

    @ViewBuilder func view(for route: Route) -> some View {
        switch route {
        case let .paywall(feature): PaywallView(feature: feature)
        case let .transaction(transaction): TransactionView(transaction: transaction)
        }
    }
}

final class RouteHostingController: UIHostingController<AnyView> {
    let route: Navigation.Route

    init(route: Navigation.Route, rootView: some View) {
        self.route = route
        super.init(rootView: AnyView(rootView))
    }

    @available(*, unavailable)
    @MainActor @preconcurrency dynamic required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
