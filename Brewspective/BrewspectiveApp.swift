//
//  BrewspectiveApp.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//

import SwiftUI

@main
struct BrewspectiveApp: App {

    // Shared stores — injected at root so every screen in every tab
    // reads from and writes to the same source of truth.
    @StateObject private var favoritesStore     = FavoritesStore()
    @StateObject private var recentsStore       = RecentBreweriesStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(favoritesStore)
                .environmentObject(recentsStore)
        }
    }
}
