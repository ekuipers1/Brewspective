//
//  Contentview.swift
//  Brewspective
//
//  Created by Erik Kuipers on 15.06.26.
//

import SwiftUI

// MARK: - Navigation destination

enum NavDestination: Hashable {
    case breweryDetail(id: String)
    case imageViewer(breweryId: String)
}

// MARK: - ContentView

struct ContentView: View {
    @EnvironmentObject var favoritesStore: FavoritesStore
    @EnvironmentObject var recentsStore:   RecentBreweriesStore

    @StateObject private var tabSelection      = TabSelection()
    @State private var isLoading = true

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()

            if isLoading {
                LoadingView { isLoading = false }
                    .transition(.opacity)
            } else {
                mainTabs
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: isLoading)
        .onAppear {
            // Hide the native UIKit tab bar so our BrewTabBar shows instead.
            // Must be set before the TabView renders.
            UITabBar.appearance().isHidden = true

            // LoadingView ends itself when the pour is done; this is only a
            // safety net so the app can never get stuck on the intro.
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                isLoading = false
            }
        }
        .environmentObject(tabSelection)
    }

    // MARK: - Tab shell
    // Uses default TabView style (not .page) so scroll gestures work normally.
    // The native tab bar is hidden via UITabBar.appearance().isHidden = true above.
    // Each screen draws its own BrewTabBar which calls tabSelection.select(_:).

    @ViewBuilder
    private var mainTabs: some View {
        TabView(selection: $tabSelection.activeTab) {

            NavigationStack {
                HomeView()
                    .navigationDestination(for: NavDestination.self, destination: destination)
            }
            .tag(BrewTab.home)

            NavigationStack {
                BreweryListView()
                    .navigationDestination(for: NavDestination.self, destination: destination)
            }
            .tag(BrewTab.breweries)

            NavigationStack {
                MapView()
                    .navigationDestination(for: NavDestination.self, destination: destination)
            }
            .tag(BrewTab.map)

            NavigationStack {
                FavoritesView()
                    .navigationDestination(for: NavDestination.self, destination: destination)
            }
            .tag(BrewTab.favorites)
        }
        // Default tabViewStyle — no .page, no gesture suppression
    }

    // MARK: - Destination builder

    @ViewBuilder
    private func destination(_ nav: NavDestination) -> some View {
        switch nav {
        case .breweryDetail(let id):
            BreweryDetailView(breweryId: id)
        case .imageViewer(let breweryId):
            ImageViewer(breweryId: breweryId)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(FavoritesStore())
        .environmentObject(RecentBreweriesStore())
}
