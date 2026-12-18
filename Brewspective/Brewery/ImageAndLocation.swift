//
//  ImageAndLocation.swift
//  Brewspective
//
//  Created by Erik Kuipers on 15.06.26.
//
//  Contains:
//    • ImageViewer     — grid of a brewery's saved photos
//    • FullImageView   — one photo full screen, pinch to zoom
//    • LocationUtility — address → coordinate geocoding

import SwiftUI
import CoreLocation

// MARK: - ImageViewer
// Grid of locally-stored photos for a brewery.
// Presented as a sheet from BreweryDetailView (ImageViewerSheet wrapper).
// Tapping a photo pushes to FullImageView via a sheet.

struct ImageViewer: View {
    let breweryId: String

    @State private var photos:        [StoredPhoto] = []
    @State private var selectedPhoto: StoredPhoto?  = nil
    @State private var photoToDelete: StoredPhoto?  = nil
    @State private var showDeleteAlert              = false

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()

            if photos.isEmpty {
                BrewEmptyState(
                    icon: "photo.on.rectangle",
                    title: "No photos yet",
                    message: "Add photos from the brewery detail screen"
                )
            } else {
                photoGrid
            }
        }
        .onAppear(perform: reload)
        .alert("Delete Image", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let photo = photoToDelete { delete(photo) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this image?")
        }
        // sheet(item:) so the viewer always gets the photo that was tapped.
        .sheet(item: $selectedPhoto) { photo in
            FullImageView(image: photo.loadFullImage() ?? photo.thumbnail)
        }
    }

    // MARK: Photo grid

    private var photoGrid: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)],
                spacing: 4
            ) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    ZStack(alignment: .topTrailing) {
                        // Photo tile
                        Button(action: { selectedPhoto = photo }) {
                            Image(uiImage: photo.thumbnail)
                                .resizable()
                                .scaledToFill()
                                .frame(minWidth: 0, maxWidth: .infinity)
                                .frame(height: 160)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .accessibilityLabel(Text("Photo \(index + 1) of \(photos.count)"))
                        .accessibilityHint("Opens the photo full screen")

                        // Delete button
                        Button(action: {
                            photoToDelete = photo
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
                        .accessibilityLabel(Text("Delete photo \(index + 1)"))
                    }
                }
            }
            .padding(12)
        }
    }

    // MARK: Data

    private func reload() {
        photos = BreweryStorage.shared.getBreweryPhotos(for: breweryId)
    }

    private func delete(_ photo: StoredPhoto) {
        do {
            try BreweryStorage.shared.deletePhoto(photo, for: breweryId)
        } catch {
            print("ImageViewer: delete failed — \(error.localizedDescription)")
        }
        // Files are renumbered after a delete, so read them back fresh.
        reload()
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
                .frame(maxWidth: .infinity, maxHeight: .infinity)   // centred; the ZStack's alignment is for the close button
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
            .accessibilityLabel("Close")
            .padding(20)
            .padding(.top, 8)
        }
    }
}

// MARK: - LocationUtility
// Singleton for geocoding an address string → coordinate.
// Used by BreweryDetailView when the API has no coordinates for a brewery.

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
}

// MARK: - Previews

#Preview("ImageViewer — empty") {
    ImageViewer(breweryId: "preview-no-images")
}

#Preview("FullImageView") {
    FullImageView(image: UIImage(systemName: "photo")!)
}
