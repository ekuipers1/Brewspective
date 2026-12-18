//
//  StoreTests.swift
//  BrewspectiveTests
//
//  Each test uses its own UserDefaults suite, so the app's real
//  favorites and history are never read or changed.
//

import Foundation
import Testing
@testable import Brewspective

/// A throwaway UserDefaults suite, deleted when the test ends.
final class TestDefaults {
    let suiteName = "BrewspectiveTests-\(UUID().uuidString)"
    let defaults: UserDefaults

    init() { defaults = UserDefaults(suiteName: suiteName)! }
    deinit { defaults.removePersistentDomain(forName: suiteName) }
}

func makeBrewery(_ id: String, name: String? = nil, type: String = "micro") throws -> Brewery {
    let json = #"{"id": "\#(id)", "name": "\#(name ?? "Brewery \(id)")", "brewery_type": "\#(type)", "city": "Town"}"#
    return try JSONDecoder().decode(Brewery.self, from: Data(json.utf8))
}

struct FavoritesStoreTests {
    let storage = TestDefaults()

    @Test func startsEmpty() {
        #expect(FavoritesStore(defaults: storage.defaults).favorites.isEmpty)
    }

    @Test func toggleAddsNewestFirstAndRemovesOnSecondToggle() throws {
        let store = FavoritesStore(defaults: storage.defaults)
        let a = try makeBrewery("a"), b = try makeBrewery("b")

        store.toggle(a)
        store.toggle(b)
        #expect(store.favorites.map(\.id) == ["b", "a"])
        #expect(store.isFavorite("a"))

        store.toggle(a)
        #expect(store.favorites.map(\.id) == ["b"])
        #expect(!store.isFavorite("a"))
    }

    @Test func savesNameTypeAndCity() throws {
        let store = FavoritesStore(defaults: storage.defaults)
        store.toggle(try makeBrewery("a", name: "Hop House", type: "brewpub"))
        let entry = try #require(store.favorites.first)
        #expect(entry.name == "Hop House")
        #expect(entry.breweryType == "brewpub")
        #expect(entry.city == "Town")
    }

    @Test func removeById() throws {
        let store = FavoritesStore(defaults: storage.defaults)
        store.toggle(try makeBrewery("a"))
        store.toggle(try makeBrewery("b"))
        store.remove(id: "a")
        #expect(store.favorites.map(\.id) == ["b"])
    }

    @Test func favoritesSurviveARelaunch() throws {
        let first = FavoritesStore(defaults: storage.defaults)
        first.toggle(try makeBrewery("a"))
        first.toggle(try makeBrewery("b"))

        let reopened = FavoritesStore(defaults: storage.defaults)
        #expect(reopened.favorites.map(\.id) == ["b", "a"])
    }

    @Test func migratesFavoritesFromTheOldAppVersion() {
        storage.defaults.set(["old-1", "old-2"], forKey: "FavoriteBreweries")

        let store = FavoritesStore(defaults: storage.defaults)
        #expect(store.favorites.map(\.id) == ["old-1", "old-2"])
        #expect(storage.defaults.stringArray(forKey: "FavoriteBreweries") == nil)

        // The migrated list is saved in the new format.
        #expect(FavoritesStore(defaults: storage.defaults).favorites.map(\.id) == ["old-1", "old-2"])
    }
}

struct RecentBreweriesStoreTests {
    let storage = TestDefaults()

    @Test func newestViewComesFirst() throws {
        let store = RecentBreweriesStore(defaults: storage.defaults)
        store.record(try makeBrewery("a"))
        store.record(try makeBrewery("b"))
        #expect(store.recents.map(\.id) == ["b", "a"])
    }

    @Test func viewingAgainMovesToTheFrontWithoutDuplicating() throws {
        let store = RecentBreweriesStore(defaults: storage.defaults)
        store.record(try makeBrewery("a"))
        store.record(try makeBrewery("b"))
        store.record(try makeBrewery("a"))
        #expect(store.recents.map(\.id) == ["a", "b"])
    }

    @Test func keepsOnlyTheLatestFew() throws {
        let store = RecentBreweriesStore(defaults: storage.defaults)
        for i in 1...(RecentBreweriesStore.maxCount + 2) {
            store.record(try makeBrewery("\(i)"))
        }
        #expect(store.recents.count == RecentBreweriesStore.maxCount)
        #expect(store.recents.first?.id == "\(RecentBreweriesStore.maxCount + 2)")
    }

    @Test func historySurvivesARelaunch() throws {
        RecentBreweriesStore(defaults: storage.defaults).record(try makeBrewery("a"))
        #expect(RecentBreweriesStore(defaults: storage.defaults).recents.map(\.id) == ["a"])
    }
}
