//
//  BreweryStorageTests.swift
//  BrewspectiveTests
//
//  Uses a temporary folder and UserDefaults suite, so the app's real
//  photos are never read or changed.
//

import Foundation
import Testing
import UIKit
@testable import Brewspective

final class BreweryStorageTests {
    let folder: URL
    let settings = TestDefaults()
    let storage: BreweryStorage
    let breweryId = "test-brewery"

    init() throws {
        folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("BreweryStorageTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        storage = BreweryStorage(directory: folder, defaults: settings.defaults)
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    /// A solid image `width` pixels wide, so saved photos can be told apart by size.
    private func image(width: CGFloat, height: CGFloat = 10) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { ctx in
            UIColor.orange.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    private func savedWidths() -> [CGFloat] {
        storage.getBreweryPhotos(for: breweryId).map { $0.thumbnail.size.width }
    }

    @Test func savesPhotosInOrder() throws {
        for width in [10.0, 20, 30] { try storage.saveBreweryImage(id: breweryId, image: image(width: width)) }
        #expect(storage.getImageCount(for: breweryId) == 3)
        #expect(savedWidths() == [10, 20, 30])
        #expect(storage.getStoredIDs() == [breweryId])
    }

    @Test func deletingRemovesExactlyThatPhotoAndRenumbersTheRest() throws {
        for width in [10.0, 20, 30] { try storage.saveBreweryImage(id: breweryId, image: image(width: width)) }

        let middle = storage.getBreweryPhotos(for: breweryId)[1]
        try storage.deletePhoto(middle, for: breweryId)

        #expect(savedWidths() == [10, 30])
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        #expect(files == ["\(breweryId)_1.jpg", "\(breweryId)_2.jpg"])
    }

    @Test func refusesASeventhPhoto() throws {
        for _ in 1...BreweryStorage.maxImages {
            try storage.saveBreweryImage(id: breweryId, image: image(width: 10))
        }
        #expect(throws: BreweryStorageError.self) {
            try storage.saveBreweryImage(id: breweryId, image: image(width: 10))
        }
        #expect(storage.getImageCount(for: breweryId) == BreweryStorage.maxImages)
    }

    @Test func aMissingFileInTheMiddleIsCountedAndRefilled() throws {
        for width in [10.0, 20, 30] { try storage.saveBreweryImage(id: breweryId, image: image(width: width)) }
        try FileManager.default.removeItem(at: folder.appendingPathComponent("\(breweryId)_2.jpg"))

        // The gap no longer hides photo 3...
        #expect(storage.getImageCount(for: breweryId) == 2)
        #expect(savedWidths() == [10, 30])

        // ...and the next photo fills the gap instead of overwriting photo 3.
        try storage.saveBreweryImage(id: breweryId, image: image(width: 40))
        #expect(savedWidths() == [10, 40, 30])
    }

    @Test func photosOfDifferentBreweriesAreSeparate() throws {
        try storage.saveBreweryImage(id: "one", image: image(width: 10))
        try storage.saveBreweryImage(id: "two", image: image(width: 20))
        #expect(storage.getImageCount(for: "one") == 1)
        #expect(storage.getImageCount(for: "two") == 1)
        #expect(storage.getStoredIDs() == ["one", "two"])
    }

    @Test func largePhotosAreScaledDownWhenSaved() throws {
        try storage.saveBreweryImage(id: breweryId, image: image(width: 4000, height: 3000))
        let photo = try #require(storage.getBreweryPhotos(for: breweryId).first)
        let full = try #require(photo.loadFullImage())
        #expect(full.size.width * full.scale == BreweryStorage.maxPixelSize)
        #expect(full.size.height * full.scale == 1536)
        // The grid gets a smaller thumbnail.
        #expect(photo.thumbnail.size.width <= 600)
    }

    @Test(arguments: [
        (CGSize(width: 4000, height: 3000), CGSize(width: 2048, height: 1536)),
        (CGSize(width: 3000, height: 4000), CGSize(width: 1536, height: 2048)),
        (CGSize(width: 1000, height: 500),  CGSize(width: 1000, height: 500)),   // never scaled up
    ])
    func fittingKeepsTheAspectRatio(size: CGSize, expected: CGSize) {
        #expect(BreweryStorage.fitting(size, within: 2048) == expected)
    }
}
