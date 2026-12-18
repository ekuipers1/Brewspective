//
//  BreweryModelTests.swift
//  BrewspectiveTests
//

import Foundation
import Testing
@testable import Brewspective

struct BreweryModelTests {

    /// A real record from the Open Brewery DB API (Bermuda, fetched 2026-12-18).
    private let apiRecord = """
    {
        "id": "aee36c8e-1a83-457a-a2c0-facf8b4776db",
        "name": "Dockyard Brewing Company",
        "brewery_type": "micro",
        "address_1": "4 Maritime Lane",
        "address_2": "The Cooperage",
        "address_3": null,
        "city": "Somerset",
        "state_province": "Sandys",
        "postal_code": "MA 01",
        "country": "Bermuda",
        "longitude": -64.8337713,
        "latitude": 32.3280977,
        "phone": "+14412342900",
        "website_url": "https://www.irg.bm/dockyard-brewing-co",
        "state": "Sandys",
        "street": "4 Maritime Lane"
    }
    """

    private func decode(_ json: String) throws -> Brewery {
        try JSONDecoder().decode(Brewery.self, from: Data(json.utf8))
    }

    @Test func decodesAnAPIRecord() throws {
        let b = try decode(apiRecord)
        #expect(b.id == "aee36c8e-1a83-457a-a2c0-facf8b4776db")
        #expect(b.name == "Dockyard Brewing Company")
        #expect(b.breweryType == "micro")
        #expect(b.address2 == "The Cooperage")
        #expect(b.address3 == nil)
        #expect(b.stateProvince == "Sandys")
        #expect(b.country == "Bermuda")
        let coordinate = try #require(b.coordinate)
        #expect(coordinate.latitude == 32.3280977)
        #expect(coordinate.longitude == -64.8337713)
    }

    @Test func decodesAListOfRecords() throws {
        let list = try JSONDecoder().decode([Brewery].self, from: Data("[\(apiRecord),\(apiRecord)]".utf8))
        #expect(list.count == 2)
    }

    @Test func missingOptionalFieldsFallBackInsteadOfFailing() throws {
        let b = try decode(#"{"id": "x", "latitude": null, "phone": null}"#)
        #expect(b.name == "Unknown")
        #expect(b.breweryType == "micro")
        #expect(b.coordinate == nil)
        #expect(b.phoneURL == nil)
        #expect(b.websiteURL == nil)
        #expect(b.fullAddress.isEmpty)
    }

    @Test func aRecordWithoutAnIdIsRejected() {
        #expect(throws: DecodingError.self) {
            try decode(#"{"name": "No id"}"#)
        }
    }

    @Test func zeroCoordinatesCountAsMissing() throws {
        let b = try decode(#"{"id": "x", "latitude": 0, "longitude": 0}"#)
        #expect(b.coordinate == nil)
    }

    @Test func addressesSkipMissingParts() throws {
        let b = try decode(apiRecord)
        #expect(b.shortAddress == "4 Maritime Lane, Somerset, Sandys")
        #expect(b.locationLabel == "Somerset, Sandys")
        #expect(b.fullAddress == "4 Maritime Lane, Somerset, Sandys, MA 01, Bermuda")
    }

    @Test func phoneURLKeepsOnlyDigits() throws {
        let b = try decode(#"{"id": "x", "phone": "+1 (441) 234-2900"}"#)
        #expect(b.phoneURL?.absoluteString == "tel:14412342900")
    }

    @Test(arguments: [
        ("https://example.com", "https://example.com"),
        ("http://example.com",  "http://example.com"),
        ("example.com",         "https://example.com"),
    ])
    func websiteURLGetsAScheme(raw: String, expected: String) throws {
        let b = try decode(#"{"id": "x", "website_url": "\#(raw)"}"#)
        #expect(b.websiteURL?.absoluteString == expected)
    }

    @Test func breweriesAreEqualByIdOnly() throws {
        let a = try decode(#"{"id": "same", "name": "A"}"#)
        let b = try decode(#"{"id": "same", "name": "B"}"#)
        #expect(a == b)
        #expect(Set([a, b]).count == 1)
    }
}

struct CountryTests {

    @Test(arguments: [
        ("United States", "united_states"),
        ("Isle of Man",   "isle_of_man"),
        ("South Korea",   "south_korea"),
        ("Bahamas",       "bahamas"),
    ])
    func apiValueIsLowercaseWithUnderscores(name: String, expected: String) {
        #expect(Country(name: name, flag: "").apiValue == expected)
    }

    @Test func countryListIsSortedAndHasNoDuplicates() {
        let names = Country.all.map(\.name)
        #expect(names == names.sorted())
        #expect(Set(names).count == names.count)
    }
}

struct BreweryTypeStyleTests {

    /// Every brewery_type the API returns (checked against /v1/breweries/meta on 2026-12-18).
    static let apiTypes = [
        "micro", "nano", "regional", "brewpub", "large", "planning", "bar",
        "contract", "proprietor", "closed", "taproom", "beergarden", "cidery",
    ]

    @Test(arguments: apiTypes)
    func everyAPITypeHasItsOwnIcon(type: String) {
        #expect(brewTypeStyle(for: type).iconName != "questionmark.circle.fill")
    }

    @Test func unknownTypesGetTheFallbackIcon() {
        #expect(brewTypeStyle(for: "something-new").iconName == "questionmark.circle.fill")
    }

    @Test func typeLookupIgnoresCase() {
        #expect(brewTypeStyle(for: "MICRO").iconName == brewTypeStyle(for: "micro").iconName)
    }
}
