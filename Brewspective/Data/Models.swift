//
//  Models.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//
//  Unified data layer — replaces BreweryModels.swift.
//  Delete BreweryModels.swift from the project after adding this file.
//
//  What changed vs the old split Brewery / BreweryDetail:
//  ─────────────────────────────────────────────────────
//  • Single `Brewery` struct decodes both list and detail responses.
//    All detail fields are optional so a list response (which omits
//    phone, website etc.) still decodes cleanly.
//  • `CLLocationCoordinate2D` computed property moved here from
//    BreweryDetail.
//  • `FavoriteEntry` — lightweight struct stored in UserDefaults.
//    Saves name, type, city alongside the ID so FavoritesView never
//    needs a network call just to show the list.
//  • `RecentEntry` — same pattern for recently-viewed breweries.
//  • `Country` model kept for the country-picker in BreweryListView.

import Foundation
import CoreLocation
import SwiftUI

// MARK: - Brewery
// Single model used for list rows, detail view, map pins, and favorites.
// The API returns snake_case; CodingKeys map to camelCase properties.

struct Brewery: Identifiable, Hashable {
    let id: String
    let name: String
    let breweryType: String
    let street: String?
    let address1: String?
    let address2: String?
    let address3: String?
    let city: String?
    let stateProvince: String?
    let postalCode: String?
    let country: String?
    let phone: String?
    let websiteUrl: String?
    let latitude: Double?
    let longitude: Double?
    let state: String?
    let countyProvince: String?

    // Formatted one-line address for display
    var shortAddress: String {
        [street, city, stateProvince]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    // City + state for list rows
    var locationLabel: String {
        [city, stateProvince]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    // Full mailing address for share sheet
    var fullAddress: String {
        [street, city, stateProvince, postalCode, country]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    // CLLocationCoordinate2D — returns nil if coords are missing / invalid
    var coordinate: CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude,
              lat != 0, lon != 0
        else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    // Formatted phone for tel: URL
    var phoneURL: URL? {
        guard let phone = phone, !phone.isEmpty else { return nil }
        let digits = phone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        return URL(string: "tel:\(digits)")
    }

    // Website URL
    var websiteURL: URL? {
        guard let raw = websiteUrl, !raw.isEmpty else { return nil }
        let prefixed = raw.hasPrefix("http") ? raw : "https://\(raw)"
        return URL(string: prefixed)
    }

    // Hashable / Equatable on id only
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: Brewery, rhs: Brewery) -> Bool { lhs.id == rhs.id }
}

// MARK: - Brewery + Decodable
// Manual decoder: every field is treated as optional/absent-safe.
// This means unknown or missing fields never cause a crash.
// The API returns ~20 fields; we only care about the ones listed above.

extension Brewery: Decodable {
    enum CodingKeys: String, CodingKey {
        case id, name, street, city, country, phone, latitude, longitude, state
        case breweryType   = "brewery_type"
        case address1      = "address_1"
        case address2      = "address_2"
        case address3      = "address_3"
        case stateProvince = "state_province"
        case postalCode    = "postal_code"
        case websiteUrl    = "website_url"
        case countyProvince = "county_province"
    }

    init(from decoder: Decoder) throws {
        // Use decodeIfPresent for every field except id and name —
        // if those are missing the record is useless anyway and we throw.
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self, forKey: .id)
        name          = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? "Unknown"
        breweryType   = (try? c.decodeIfPresent(String.self, forKey: .breweryType)) ?? "micro"
        street        = try? c.decodeIfPresent(String.self, forKey: .street)
        address1      = try? c.decodeIfPresent(String.self, forKey: .address1)
        address2      = try? c.decodeIfPresent(String.self, forKey: .address2)
        address3      = try? c.decodeIfPresent(String.self, forKey: .address3)
        city          = try? c.decodeIfPresent(String.self, forKey: .city)
        stateProvince = try? c.decodeIfPresent(String.self, forKey: .stateProvince)
        postalCode    = try? c.decodeIfPresent(String.self, forKey: .postalCode)
        country       = try? c.decodeIfPresent(String.self, forKey: .country)
        phone         = try? c.decodeIfPresent(String.self, forKey: .phone)
        websiteUrl    = try? c.decodeIfPresent(String.self, forKey: .websiteUrl)
        latitude      = try? c.decodeIfPresent(Double.self, forKey: .latitude)
        longitude     = try? c.decodeIfPresent(Double.self, forKey: .longitude)
        state         = try? c.decodeIfPresent(String.self, forKey: .state)
        countyProvince = try? c.decodeIfPresent(String.self, forKey: .countyProvince)
    }
}

// Backwards-compatibility typealias so any remaining references to
// BreweryDetail in files you haven't migrated yet still compile.
typealias BreweryDetail = Brewery

// MARK: - Country

struct Country: Identifiable, Hashable, Codable {
    var id: String { name }
    let name: String
    let flag: String

    // API expects lowercase with underscores: "united_states", "south_korea"
    var apiValue: String {
        name.lowercased().replacingOccurrences(of: " ", with: "_")
    }
}

// All countries supported by Open Brewery DB
extension Country {
    static let all: [Country] = [
        
        Country(name: "Australia",      flag: "🇦🇺"),
        Country(name: "Austria",        flag: "🇦🇹"),
        Country(name: "Bahamas",        flag: "🇧🇸"),
        Country(name: "Belgium",        flag: "🇧🇪"),
        Country(name: "Bermuda",        flag: "🇧🇲"),
        Country(name: "Canada",         flag: "🇨🇦"),
        Country(name: "England",        flag: "🏴󠁧󠁢󠁥󠁮󠁧󠁿"),
        Country(name: "Finland",        flag: "🇫🇮"),
        Country(name: "France",         flag: "🇫🇷"),
        Country(name: "Germany",        flag: "🇩🇪"),
        Country(name: "Ireland",        flag: "🇮🇪"),
        Country(name: "Isle of Man",    flag: "🇮🇲"),
        Country(name: "Italy",          flag: "🇮🇹"),
        Country(name: "Japan",          flag: "🇯🇵"),
        Country(name: "Netherlands",    flag: "🇳🇱"),
        Country(name: "New Zealand",    flag: "🇳🇿"),
        Country(name: "Poland",         flag: "🇵🇱"),
        Country(name: "Portugal",       flag: "🇵🇹"),
        Country(name: "Scotland",       flag: "🏴󠁧󠁢󠁳󠁣󠁴󠁿"),
        Country(name: "Singapore",      flag: "🇸🇬"),
        Country(name: "South Africa",   flag: "🇿🇦"),
        Country(name: "South Korea",    flag: "🇰🇷"),
        Country(name: "Sweden",         flag: "🇸🇪"),
        Country(name: "Ukraine",        flag: "🇺🇦"),
        Country(name: "United States",  flag: "🇺🇸"),
    ]
}

// MARK: - FavoriteEntry
// Lightweight snapshot stored in UserDefaults.
// Storing name/type/city alongside the id means FavoritesView loads
// instantly without any network call — the old approach fetched every
// brewery page recursively just to filter locally.

struct FavoriteEntry: Codable, Identifiable, Hashable {
    let id: String         // brewery id
    let name: String
    let breweryType: String
    let city: String?
    let stateProvince: String?
}

// MARK: - RecentEntry

struct RecentEntry: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let breweryType: String
    let city: String?
    let stateProvince: String?
    let viewedAt: Date
}

// MARK: - FavoritesStore
// ObservableObject — inject via .environmentObject at the root so all
// screens share the same source of truth.

final class FavoritesStore: ObservableObject {
    @Published private(set) var favorites: [FavoriteEntry] = []
    private let key = "bs_favorites_v2"

    init() { load() }

    // MARK: Public interface

    func isFavorite(_ id: String) -> Bool {
        favorites.contains { $0.id == id }
    }

    func toggle(_ brewery: Brewery) {
        if isFavorite(brewery.id) {
            favorites.removeAll { $0.id == brewery.id }
        } else {
            favorites.insert(
                FavoriteEntry(
                    id: brewery.id,
                    name: brewery.name,
                    breweryType: brewery.breweryType,
                    city: brewery.city,
                    stateProvince: brewery.stateProvince
                ),
                at: 0
            )
        }
        save()
    }

    // Remove by id (e.g. swipe-to-delete in FavoritesView)
    func remove(id: String) {
        favorites.removeAll { $0.id == id }
        save()
    }

    // MARK: Persistence

    private func save() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    private func load() {
        // Migrate old format (array of bare ID strings)
        if let oldIDs = UserDefaults.standard.stringArray(forKey: "FavoriteBreweries"),
           !oldIDs.isEmpty {
            // Preserve ids without names — detail view will show them fine
            favorites = oldIDs.map {
                FavoriteEntry(id: $0, name: "Unknown brewery", breweryType: "micro",
                              city: nil, stateProvince: nil)
            }
            save()
            UserDefaults.standard.removeObject(forKey: "FavoriteBreweries")
            return
        }

        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode([FavoriteEntry].self, from: data)
        else { return }
        favorites = saved
    }
}

// MARK: - RecentBreweriesStore
// Keeps the last 5 viewed breweries for the HomeView "Recently viewed" row.

final class RecentBreweriesStore: ObservableObject {
    @Published private(set) var recents: [RecentEntry] = []
    private let key = "bs_recents_v1"
    private let maxCount = 5

    init() { load() }

    func record(_ brewery: Brewery) {
        recents.removeAll { $0.id == brewery.id }
        recents.insert(
            RecentEntry(
                id: brewery.id,
                name: brewery.name,
                breweryType: brewery.breweryType,
                city: brewery.city,
                stateProvince: brewery.stateProvince,
                viewedAt: Date()
            ),
            at: 0
        )
        if recents.count > maxCount { recents = Array(recents.prefix(maxCount)) }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(recents) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode([RecentEntry].self, from: data)
        else { return }
        recents = saved
    }
}
