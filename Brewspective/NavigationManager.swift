//
//  NavigationManager.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//
//  The old NavigationManager held a hand-rolled viewStack and ContentView
//  had a 15-case switch to render the right screen. That's replaced by:
//
//    • ContentView  — TabView with 4 NavigationStack tabs
//    • Each tab manages its own navigation path natively
//
//  This file is kept as a thin compatibility shim so any old files that
//  reference NavigationManager still compile during migration.
//  Once all screens are rewritten it can be deleted entirely.
//
//  Active usage after rebuild:
//    • .sheet(isPresented:) for SettingsView  ← driven by @State, not this
//    • Deep-link from HomeView → BreweryListView tab  ← TabSelection below
//
//  ─────────────────────────────────────────────────────────────────────────

import SwiftUI
import Combine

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

// MARK: - NavigationManager (compatibility shim)
// Kept so old screens that haven't been migrated yet still compile.
// The push/pop methods are no-ops — navigation is now handled by
// NavigationStack path bindings inside each tab.

final class NavigationManager: ObservableObject {
    @Published private(set) var viewStack: [ViewName] = [.home]
    @Published var selectedBreweryId: String?
    @Published var selectedCountry: Country?
    @Published var selectedImage: UIImage?

    var currentView: ViewName { viewStack.last ?? .home }

    func push(
        _ view: ViewName,
        breweryId: String? = nil,
        image: UIImage? = nil
    ) {
        if let id    = breweryId { selectedBreweryId = id }
        if let image = image     { selectedImage     = image }
        viewStack.append(view)
        objectWillChange.send()
    }

    func pop() {
        guard viewStack.count > 1 else { return }
        viewStack.removeLast()
        objectWillChange.send()
    }

    func popTo(_ view: ViewName) {
        while viewStack.count > 1, viewStack.last != view {
            viewStack.removeLast()
        }
        objectWillChange.send()
    }

    func navigateTo(_ view: ViewName) {
        viewStack = [view]
        objectWillChange.send()
    }

    // ViewName enum — all old cases kept for compile compatibility.
    // New screens don't use this; they use NavigationStack paths directly.
    enum ViewName: Equatable {
        case home
        case breweryAll
        case breweryFav
        case breweryType
        case breweryMap
        case brewerySettings
        case brewerySettingsAdd
        case brewerySettingsUpdate
        case breweryDetail
        case breweryCountry
        case breweryCountryDetail
        case breweryTypeViewDetail
        case breweryImage
        case breweryImageViewer
    }
}
