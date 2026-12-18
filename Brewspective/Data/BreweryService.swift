//
//  BreweryService.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//
//  Open Brewery DB client. All methods use async/await.
//
//  Endpoints used:
//  ┌─────────────────────────────────────────────────────────────┐
//  │ List (paginated)   GET /v1/breweries?per_page=&page=        │
//  │ Search             GET /v1/breweries/search?query=&per_page=│
//  │ Detail             GET /v1/breweries/{id}                   │
//  │ By type            GET /v1/breweries?by_type=&per_page=     │
//  │ By country         GET /v1/breweries?by_country=&per_page=  │
//  │ Near location      GET /v1/breweries?by_dist=lat,lon        │
//  │ Totals             GET /v1/breweries/meta (same filters)    │
//  └─────────────────────────────────────────────────────────────┘

import Foundation
import CoreLocation

// MARK: - Constants

private enum API {
    static let base     = "https://api.openbrewerydb.org/v1/breweries"
    static let pageSize = 50      // rows per paginated request
    static let mapSize  = 200     // rows for map (higher, no pagination UI)
    static let searchSize = 25    // rows per search request
    static let timeout: TimeInterval = 12
}

/// The part of the /meta response the app uses.
private struct BreweryMeta: Decodable {
    let total: Int
}

// MARK: - BreweryService

final class BreweryService {

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest  = API.timeout
        config.timeoutIntervalForResource = API.timeout * 3
        return URLSession(configuration: config)
    }()

    // MARK: - Async API

    /// Paginated brewery list. Pass type / country to filter server-side.
    func fetchBreweries(
        page: Int = 1,
        type: String? = nil,
        country: String? = nil
    ) async throws -> [Brewery] {
        var components = URLComponents(string: API.base)!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "per_page", value: "\(API.pageSize)"),
            URLQueryItem(name: "page",     value: "\(page)"),
        ]
        if let type    = type,    !type.isEmpty    { items.append(URLQueryItem(name: "by_type",    value: type))    }
        if let country = country, !country.isEmpty { items.append(URLQueryItem(name: "by_country", value: country)) }
        components.queryItems = items
        return try await fetch([Brewery].self, from: components.url!)
    }

    /// Total number of breweries matching the filters (the API's /meta endpoint),
    /// so the list can show the real count rather than the rows loaded so far.
    func fetchTotal(type: String? = nil, country: String? = nil) async throws -> Int {
        var components = URLComponents(string: "\(API.base)/meta")!
        var items: [URLQueryItem] = []
        if let type    = type,    !type.isEmpty    { items.append(URLQueryItem(name: "by_type",    value: type))    }
        if let country = country, !country.isEmpty { items.append(URLQueryItem(name: "by_country", value: country)) }
        components.queryItems = items.isEmpty ? nil : items
        return try await fetch(BreweryMeta.self, from: components.url!).total
    }

    /// Full-text search across name and city.
    func search(query: String, page: Int = 1) async throws -> [Brewery] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        var components = URLComponents(string: "\(API.base)/search")!
        components.queryItems = [
            URLQueryItem(name: "query",    value: query),
            URLQueryItem(name: "per_page", value: "\(API.searchSize)"),
            URLQueryItem(name: "page",     value: "\(page)"),
        ]
        return try await fetch([Brewery].self, from: components.url!)
    }

    /// Single brewery detail by id.
    func fetchDetail(id: String) async throws -> Brewery {
        guard let url = URL(string: "\(API.base)/\(id)") else {
            throw BreweryError.invalidURL
        }
        return try await fetch(Brewery.self, from: url)
    }

    /// Breweries near a coordinate — used by MapView.
    func fetchNearby(
        coordinate: CLLocationCoordinate2D,
        page: Int = 1
    ) async throws -> [Brewery] {
        var components = URLComponents(string: API.base)!
        components.queryItems = [
            URLQueryItem(name: "by_dist",  value: "\(coordinate.latitude),\(coordinate.longitude)"),
            URLQueryItem(name: "per_page", value: "\(API.mapSize)"),
            URLQueryItem(name: "page",     value: "\(page)"),
        ]
        return try await fetch([Brewery].self, from: components.url!)
    }

    // MARK: - Private core

    private func fetch<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T {
        let (data, response) = try await session.data(from: url)

        guard let http = response as? HTTPURLResponse else {
            throw BreweryError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw BreweryError.httpError(http.statusCode)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw BreweryError.decodingFailed(error)
        }
    }
}

// MARK: - BreweryError

enum BreweryError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case decodingFailed(Error)
    case noData

    var errorDescription: String? {
        switch self {
        case .invalidURL:            return String(localized: "Invalid URL.")
        case .invalidResponse:       return String(localized: "Invalid server response.")
        case .httpError(let code):   return String(localized: "Server error \(code).")
        case .decodingFailed(let e): return String(localized: "Couldn't read the data: \(e.localizedDescription)")
        case .noData:                return String(localized: "No data received.")
        }
    }
}
