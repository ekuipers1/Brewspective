//
//  NavigationManager.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//
//  Navigation is a TabView with one NavigationStack per tab (ContentView).
//  This file holds the two shared pieces that go with it:
//    • TabSelection — lets any screen switch tabs (e.g. Home's quick-access cards)
//    • Edge swipe-back while the system navigation bar is hidden
//

import SwiftUI

// MARK: - TabSelection
// Single ObservableObject that lets any screen switch the active tab
// or trigger a deep-link navigation from outside the tab hierarchy.
// Inject via .environmentObject at the root.

final class TabSelection: ObservableObject {
    @Published var activeTab: BrewTab = .home

    // Call this from HomeView quick-access cards to jump directly to a tab
    func select(_ tab: BrewTab) {
        activeTab = tab
    }
}

// MARK: - Swipe-back with a hidden navigation bar
// Every screen uses .navigationBarHidden(true) to draw BrewNavBar, which
// also disables UIKit's edge-swipe back gesture. Becoming the gesture's
// delegate re-enables it. It is only allowed to begin when there is a
// screen to go back to, so swiping on a root screen can't freeze the stack.

extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === interactivePopGestureRecognizer else { return true }
        return viewControllers.count > 1
    }
}
