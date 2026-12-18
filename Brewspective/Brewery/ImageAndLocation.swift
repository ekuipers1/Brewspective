//
//  ImageAndLocation.swift
//  Brewspective
//
//  Created by Erik Kuipers on 15.06.26.
//
//  Consolidates three old files into one:
//    • ImageViewer.swift       → ImageViewer (grid of local photos)
//    • BreweryImageView.swift  → FullImageView (single photo fullscreen)
//    • LocationUtility.swift   → LocationUtility + LocationManager
//
//  Delete the three originals after adding this file.
//
//  Navigation change:
//    Old: navigationManager.pop() + custom nav bar
//    New: system dismiss (.environment(\.dismiss)) — works with both
//         NavigationStack back swipe and sheet presentation.

import SwiftUI
import CoreLocation
import Combine

// MARK: - ImageViewer
// Grid of locally-stored photos for a brewery.
// Presented as a sheet from BreweryDetailView (ImageViewerSheet wrapper).
// Tapping a photo pushes to FullImageView via a sheet.

struct ImageViewer: View {
    let breweryId: String

    @State private var images:        [UIImage] = []
    @State private var selectedImage: UIImage?  = nil
    @State private var indexToDelete: Int?      = nil
    @State private var showDeleteAlert          = false
    @State private var showFullImage            = false

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()

            if images.isEmpty {
                BrewEmptyState(
                    icon: "photo.on.rectangle",
                    title: "No photos yet",
                    message: "Add photos from the brewery detail screen"
                )
            } else {
                photoGrid
            }
        }
        .onAppear { images = BreweryStorage.shared.getBreweryImages(by: breweryId) }
        .alert("Delete Image", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let i = indexToDelete { deleteImage(at: i) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this image?")
        }
        .sheet(isPresented: $showFullImage) {
            if let img = selectedImage {
                FullImageView(image: img)
            }
        }
    }

    // MARK: Photo grid

    private var photoGrid: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)],
                spacing: 4
            ) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, image in
                    ZStack(alignment: .topTrailing) {
                        // Photo tile
                        Button(action: {
                            selectedImage = image
                            showFullImage = true
                        }) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(minWidth: 0, maxWidth: .infinity)
                                .frame(height: 160)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(PlainButtonStyle())

                        // Delete button
                        Button(action: {
                            indexToDelete = index
                            showDeleteAlert = true
                        }) {
                            Image(systemName: "trash.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(.white)
                                .background(
                                    Circle()
                                        .fill(Color.black.opacity(0.45))
                                        .frame(width: 28, height: 28)
                                )
                                .padding(8)
                        }
                    }
                }
            }
            .padding(12)
        }
    }

    // MARK: Delete logic (renumbers files to stay sequential)

    private func deleteImage(at index: Int) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let target = docs.appendingPathComponent("\(breweryId)_\(index + 1).jpg")
        do {
            try FileManager.default.removeItem(at: target)
            images.remove(at: index)
            // Renumber remaining files
            for i in index..<images.count {
                let old = docs.appendingPathComponent("\(breweryId)_\(i + 2).jpg")
                let new = docs.appendingPathComponent("\(breweryId)_\(i + 1).jpg")
                try? FileManager.default.moveItem(at: old, to: new)
            }
        } catch {
            print("ImageViewer: delete failed — \(error.localizedDescription)")
        }
    }
}

// MARK: - FullImageView
// Fullscreen single-photo viewer with pinch-to-zoom.
// Replaces BreweryImageView.swift — presented as a sheet.

struct FullImageView: View {
    let image: UIImage
    @Environment(\.dismiss) var dismiss

    @State private var scale:      CGFloat = 1.0
    @State private var lastScale:  CGFloat = 1.0
    @State private var offset:     CGSize  = .zero
    @State private var lastOffset: CGSize  = .zero

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            scale = max(1.0, lastScale * value)
                        }
                        .onEnded { _ in
                            lastScale = scale
                            if scale < 1.05 {
                                withAnimation(.spring()) {
                                    scale = 1.0
                                    offset = .zero
                                    lastScale = 1.0
                                    lastOffset = .zero
                                }
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture()
                        .onChanged { value in
                            guard scale > 1.0 else { return }
                            offset = CGSize(
                                width:  lastOffset.width  + value.translation.width,
                                height: lastOffset.height + value.translation.height
                            )
                        }
                        .onEnded { _ in lastOffset = offset }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring()) {
                        if scale > 1.0 {
                            scale = 1.0; offset = .zero
                            lastScale = 1.0; lastOffset = .zero
                        } else {
                            scale = 2.5; lastScale = 2.5
                        }
                    }
                }

            // Close button
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.white.opacity(0.85))
                    .background(Circle().fill(Color.black.opacity(0.3)))
            }
            .padding(20)
            .padding(.top, 8)
        }
    }
}

// MARK: - LocationUtility
// Singleton for geocoding an address string → coordinate.
// Used by BreweryDetailView and BreweryMapDetailsView fallback.
// Async/await wrapper added alongside the legacy completion handler.

final class LocationUtility {
    static let shared = LocationUtility()
    private init() {}

    // MARK: Async

    func geocode(address: String) async -> CLLocationCoordinate2D? {
        guard !address.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        do {
            let placemarks = try await CLGeocoder().geocodeAddressString(address)
            return placemarks.first?.location?.coordinate
        } catch {
            print("LocationUtility: geocoding failed — \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: Legacy completion wrapper (keeps BreweryDetailView compiling)

    func reverseGeocode(
        address: String,
        completion: @escaping (CLLocationCoordinate2D?) -> Void
    ) {
        Task {
            let result = await geocode(address: address)
            await MainActor.run { completion(result) }
        }
    }
}

// MARK: - LocationManager
// ObservableObject wrapper around CLLocationManager.
// Used by MapView's BreweryMapViewModel (which has its own embedded
// manager), but kept here for any other screen that needs user location.

final class LocationManager: NSObject, CLLocationManagerDelegate, ObservableObject {
    @Published var userLocation: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate         = self
        manager.desiredAccuracy  = kCLLocationAccuracyBest
        manager.requestWhenInUseAuthorization()
    }

    func requestLocation() {
        manager.requestLocation()
    }

    // MARK: CLLocationManagerDelegate

    func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        guard let loc = locations.first else { return }
        DispatchQueue.main.async {
            self.userLocation = loc.coordinate
        }
        manager.stopUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async {
            self.authorizationStatus = manager.authorizationStatus
            if manager.authorizationStatus == .authorizedWhenInUse ||
               manager.authorizationStatus == .authorizedAlways {
                manager.startUpdatingLocation()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("LocationManager: \(error.localizedDescription)")
    }
}

// MARK: - Previews

#Preview("ImageViewer — empty") {
    ImageViewer(breweryId: "preview-no-images")
}

#Preview("FullImageView") {
    FullImageView(image: UIImage(systemName: "photo")!)
}
