//
//  PolicyBlockTests.swift
//  BrewspectiveTests
//

import Foundation
import Testing
@testable import Brewspective

struct PolicyBlockTests {

    @Test func headingsAndParagraphsAreSplitOnBlankLines() {
        let blocks = PolicyBlock.parse("""
        ### Introduction ###

        Welcome to Brewspective!

        ### Contact Us

        Email: support@brewspective.com
        """)
        #expect(blocks == [
            .heading("Introduction"),
            .paragraph("Welcome to Brewspective!"),
            .heading("Contact Us"),
            .paragraph("Email: support@brewspective.com"),
        ])
    }

    @Test func extraBlankLinesAndWindowsLineEndingsAreIgnored() {
        let blocks = PolicyBlock.parse("### A\r\n\r\n\r\n\r\nText\r\n\r\n")
        #expect(blocks == [.heading("A"), .paragraph("Text")])
    }

    @Test func boldMarkersAreRemovedAndTheTextIsBold() {
        let text = PolicyBlock.attributed("**Location Data**: used when the app is open.")
        #expect(String(text.characters) == "Location Data: used when the app is open.")
        let boldRun = text.runs.first { $0.inlinePresentationIntent == .stronglyEmphasized }
        #expect(boldRun.map { String(text[$0.range].characters) } == "Location Data")
    }

    @Test func emailAddressesBecomeLinks() {
        let text = PolicyBlock.attributed("Email: support@brewspective.com")
        #expect(String(text.characters) == "Email: support@brewspective.com")
        #expect(text.runs.contains { $0.link == URL(string: "mailto:support@brewspective.com") })
    }

    @Test(arguments: ["PrivacyPolicy", "Datenschutzrichtlinie", "PolíticadePrivacidad"])
    func bundledPoliciesParseWithoutMarkdownLeftOver(file: String) throws {
        let url = try #require(Bundle.main.url(forResource: file, withExtension: "txt"))
        let blocks = PolicyBlock.parse(try String(contentsOf: url, encoding: .utf8))
        #expect(blocks.filter { if case .heading = $0 { true } else { false } }.count == 11)
        for block in blocks {
            switch block {
            case .heading(let title): #expect(!title.contains("#"))
            case .paragraph(let text): #expect(!String(PolicyBlock.attributed(text).characters).contains("**"))
            }
        }
    }
}
