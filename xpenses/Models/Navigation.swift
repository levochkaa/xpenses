// Navigation.swift

import Observation

@Observable class Navigation {
    @ObservationIgnored static var shared = Navigation()
    
    var showAddCategory = false
    var showAddTransaction = false
    var showAddWallet = false
}
