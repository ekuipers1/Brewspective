//
//  BreweryDetailView.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//
//  Replaces the old BreweryDetailView.swift.
//  All original features preserved: favourite toggle, address copy,
//  phone call, website, map, directions, camera, gallery, share,
//  photo viewer, update establishment.

import SwiftUI
import MapKit
import PhotosUI
import CoreLocation

// MARK: - Inline map subview

private struct DetailMap: View {
    let coordinate: CLLocationCoordinate2D

    var body: some View {
        // Static preview: no panning or zooming (Directions opens Apple Maps).
        Map(
            initialPosition: .region(MKCoordinateRegion(
                center: coordinate,
                latitudinalMeters: 600,
                longitudinalMeters: 600
            )),
            interactionModes: []
        ) {
            Annotation(coordinate: coordinate) {
                ZStack {
                    Circle()
                        .fill(Color.brewAmber)
                        .frame(width: 20, height: 20)
                    Circle()
                        .fill(.white)
                        .frame(width: 8, height: 8)
                }
                .shadow(color: Color.black.opacity(0.3), radius: 4, y: 2)
            } label: {
                EmptyView()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .allowsHitTesting(false)
    }
}

// MARK: - Address row

private struct AddressRow: View {
    let brewery: Brewery
    @State private var copied = false

    var body: some View {
        Button(action: {
            UIPasteboard.general.string = brewery.fullAddress
            withAnimation { copied = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                withAnimation { copied = false }
            }
        }) {
            HStack(spacing: 12) {
                Image(systemName: "location.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(Color.brewAmber)

                VStack(alignment: .leading, spacing: 2) {
                    if let street = brewery.street, !street.isEmpty {
                        Text(street)
                            .font(.subheadline)
                            .foregroundColor(.white)
                    }
                    let cityState = [brewery.city, brewery.stateProvince, brewery.postalCode]
                        .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
                    if !cityState.isEmpty {
                        Text(cityState)
                            .font(.subheadline)
                            .foregroundColor(.white)
                    }
                    if let country = brewery.country {
                        Text(country)
                            .font(.caption)
                            .foregroundColor(Color.white.opacity(0.45))
                    }
                }

                Spacer()

                Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                    .font(.system(size: 16))
                    .foregroundColor(copied ? Color.brewHop : Color.white.opacity(0.3))
                    .animation(.easeInOut(duration: 0.2), value: copied)
            }
            .padding(14)
            .background(Color.brewMalt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.brewAmber.opacity(0.2), lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityHint(copied ? "Address copied" : "Copies the address")
    }
}

// MARK: - BreweryDetailView

struct BreweryDetailView: View {
    let breweryId: String

    @EnvironmentObject var tabSelection: TabSelection
    @EnvironmentObject var favoritesStore: FavoritesStore
    @EnvironmentObject var recentsStore: RecentBreweriesStore
    @Environment(\.dismiss) var dismiss

    @State private var brewery: Brewery?
    @State private var coordinate: CLLocationCoordinate2D?
    @State private var isLoading    = true
    @State private var loadError:   String? = nil

    @State private var showLegend   = false
    @State private var showCamera   = false
    @State private var showGallery  = false
    @State private var showViewer   = false
    @State private var showUpdate   = false
    @State private var imageCount   = 0
    @State private var pickedImage: UIImage?
    @State private var galleryItem: PhotosPickerItem?

    @State private var showAlert    = false
    @State private var alertMessage = ""

    private let service = BreweryService()

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()

            if isLoading {
                loadingState
            } else if let error = loadError {
                errorState(error)
            } else if let brewery = brewery {
                content(brewery)
            }
        }
        .navigationBarHidden(true)
        .task { await fetch() }
        .sheet(isPresented: $showCamera) {
            ImagePicker(image: $pickedImage, sourceType: .camera)
                .onDisappear { savePickedImage() }
        }
        .photosPicker(isPresented: $showGallery, selection: $galleryItem, matching: .images)
        .onChange(of: galleryItem) { _, item in
            guard let item else { return }
            Task { await saveGalleryItem(item) }
        }
        .sheet(isPresented: $showViewer, onDismiss: refreshImageCount) {
            ImageViewerSheet(breweryId: breweryId)
        }
        .sheet(isPresented: $showUpdate) {
            EstablishmentForm(mode: .update, brewery: brewery)
        }
        .alert(alertMessage, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        }
    }

    // MARK: Content

    @ViewBuilder
    private func content(_ b: Brewery) -> some View {
        VStack(spacing: 0) {
            // Nav bar stays fixed at top
            BrewNavBar(
                title: "Brewery Information",
                onBack: { dismiss() },
                trailingIcon: "info.circle",
                trailingLabel: "Help",
                onTrailing: { showLegend = true }
            )

            // Single ScrollView wraps everything — header + body
            // so content is always reachable on any device size
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    headerBand(b)
                    detailBody(b)
                }
            }
        }
        .sheet(isPresented: $showLegend) { LegendSheetDetail() }
    }

    // MARK: Header band

    private func headerBand(_ b: Brewery) -> some View {
        let style = brewTypeStyle(for: b.breweryType)
        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                TypeBadge(type: b.breweryType)

                Text(b.name)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 8)

            // Favourite button — smaller so it doesn't crowd the name
            Button(action: { favoritesStore.toggle(b) }) {
                Image(systemName: favoritesStore.isFavorite(b.id) ? "heart.fill" : "heart")
                    .font(.system(size: 17))
                    .foregroundColor(favoritesStore.isFavorite(b.id)
                        ? Color(red: 0.886, green: 0.294, blue: 0.290)
                        : Color.white.opacity(0.4))
                    .frame(width: 34, height: 34)
                    .background(Color.brewMalt)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(style.tint.opacity(0.3), lineWidth: 1))
            }
            .accessibilityLabel(favoritesStore.isFavorite(b.id) ? "Remove from favorites" : "Add to favorites")
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brewSurface)
    }

    // MARK: Detail body

    private func detailBody(_ b: Brewery) -> some View {
        VStack(alignment: .leading, spacing: 12) {

            // Address
            if b.street != nil || b.city != nil {
                AddressRow(brewery: b)
            }

            // Contact pills
            let hasPills = b.phoneURL != nil || b.websiteURL != nil
            if hasPills {
                HStack(spacing: 8) {
                    if let url = b.phoneURL {
                        ActionPill(icon: "phone.fill", label: "Call") {
                            UIApplication.shared.open(url)
                        }
                    }
                    if let url = b.websiteURL {
                        ActionPill(icon: "safari", label: "Website", tint: Color.brewHop) {
                            UIApplication.shared.open(url)
                        }
                    }
                    Spacer()
                }
            }

            // Inline map — height scales with the screen (the scroll view's height)
            if let coord = coordinate {
                DetailMap(coordinate: coord)
                    .containerRelativeFrame(.vertical) { height, _ in height * 0.3 }
            }

            // Action bar
            actionBar(b)

            // Suggest a correction to Open Brewery DB, prefilled with this brewery
            Button(action: { showUpdate = true }) {
                Label("Suggest an edit", systemImage: "pencil")
                    .font(.subheadline).fontWeight(.medium)
                    .foregroundColor(Color.white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityHint("Opens a form to report wrong or missing details for this brewery")
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }

    // MARK: Action bar

    private func actionBar(_ b: Brewery) -> some View {
        HStack(spacing: 0) {
            // Directions
            actionBarButton(icon: "map.fill", label: "Directions") {
                openDirections(for: b)
            }

            // Photos
            actionBarButton(
                icon: "rectangle.grid.2x2.fill",
                label: "Photos",
                badge: imageCount > 0 ? "\(imageCount)" : nil,
                badgeColor: imageCount >= 6 ? Color(red: 0.886, green: 0.294, blue: 0.290) : Color.brewHop,
                enabled: imageCount > 0
            ) { showViewer = true }

            // Camera
            actionBarButton(icon: "camera.fill", label: "Camera") {
                showCamera = true
            }

            // Gallery
            actionBarButton(icon: "photo.fill", label: "Gallery") {
                showGallery = true
            }

            // Share
            let shareText = shareString(b)
            ShareLink(item: shareText, subject: Text("Brewery Information"), message: Text(b.name)) {
                VStack(spacing: 5) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 20))
                        .foregroundColor(Color.brewAmber)
                    Text("Share")
                        .font(.system(size: 10))
                        .foregroundColor(Color.white.opacity(0.45))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
        }
        .background(Color.brewMalt)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Color.brewAmber.opacity(0.2), lineWidth: 1))
    }

    private func actionBarButton(
        icon: String,
        label: LocalizedStringKey,
        badge: String? = nil,
        badgeColor: Color = Color.brewHop,
        enabled: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundColor(enabled ? Color.brewAmber : Color.white.opacity(0.2))
                    if let badge = badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(4)
                            .background(badgeColor)
                            .clipShape(Circle())
                            .offset(x: 8, y: -8)
                    }
                }
                Text(label)
                    .font(.system(size: 10))
                    .foregroundColor(Color.white.opacity(0.45))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!enabled && badge == nil)
    }

    // MARK: Loading / error states

    private var loadingState: some View {
        VStack(spacing: 20) {
            ProgressView().tint(Color.brewAmber).scaleEffect(1.4)
            Text("Loading brewery…")
                .font(.subheadline)
                .foregroundColor(Color.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorState(_ msg: String) -> some View {
        VStack(spacing: 16) {
            BrewEmptyState(
                icon: "wifi.slash",
                title: "Couldn't load brewery",
                message: LocalizedStringKey(msg)
            )
            Button(action: { Task { await fetch() } }) {
                Text("Retry")
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundColor(Color.brewDark)
                    .padding(.horizontal, 24).padding(.vertical, 10)
                    .background(Color.brewGold)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Data

    private func fetch() async {
        isLoading = true
        loadError = nil
        do {
            let b = try await service.fetchDetail(id: breweryId)
            brewery = b
            recentsStore.record(b)
            resolveCoordinate(for: b)
            refreshImageCount()
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func resolveCoordinate(for b: Brewery) {
        if let c = b.coordinate {
            coordinate = c
            return
        }
        let address = b.shortAddress
        guard !address.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        Task { coordinate = await LocationUtility.shared.geocode(address: address) }
    }

    // MARK: Helpers

    // Called after loading, after saving, and when the photo viewer closes
    // (photos may have been deleted there), so the Photos badge stays right.
    private func refreshImageCount() {
        imageCount = BreweryStorage.shared.getImageCount(for: breweryId)
    }

    private func saveGalleryItem(_ item: PhotosPickerItem) async {
        defer { galleryItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            alertMessage = String(localized: "The photo couldn't be saved.")
            showAlert = true
            return
        }
        pickedImage = image
        savePickedImage()
    }

    private func savePickedImage() {
        guard let img = pickedImage else { return }
        do {
            try BreweryStorage.shared.saveBreweryImage(id: breweryId, image: img)
            refreshImageCount()
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
        pickedImage = nil
    }

    private func openDirections(for b: Brewery) {
        Task {
            var target = coordinate
            if target == nil {
                target = await LocationUtility.shared.geocode(address: b.fullAddress)
            }
            guard let coord = target else {
                alertMessage = String(localized: "Unable to determine location.")
                showAlert = true
                return
            }
            let item = MKMapItem(placemark: MKPlacemark(coordinate: coord))
            item.name = b.name
            item.openInMaps(launchOptions: [
                MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
            ])
        }
    }

    private func shareString(_ b: Brewery) -> String {
        """
        \(b.name)
        Type: \(b.breweryType.capitalized)
        Address: \(b.fullAddress)
        Phone: \(b.phone ?? "N/A")
        Website: \(b.websiteUrl ?? "N/A")
        """
    }
}

// MARK: - Image viewer sheet
// Wraps the existing ImageViewer in a sheet presentation.

private struct ImageViewerSheet: View {
    let breweryId: String
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Text("Photos")
                        .font(.headline).foregroundColor(.white)
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.6))
                            .frame(width: 28, height: 28)
                            .background(Color.brewMalt)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Close")
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 12)

                ImageViewer(breweryId: breweryId)
            }
        }
    }
}

// MARK: - Legend sheet (detail)

private struct LegendSheetDetail: View {
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("How to navigate")
                        .font(.title3).fontWeight(.semibold).foregroundColor(.white)
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.6))
                            .frame(width: 28, height: 28)
                            .background(Color.brewMalt)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Close")
                }
                .padding(20)

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        helpRow(icon: "location.circle.fill", text: "Tap the address to copy it to your clipboard.")
                        helpRow(icon: "phone.fill", text: "Tap Call to dial the brewery directly.")
                        helpRow(icon: "safari", text: "Tap Website to open the brewery's page in Safari.")
                        helpRow(icon: "map.fill", text: "Tap Directions to get a route in Apple Maps.")
                        helpRow(icon: "camera.fill", text: "Use Camera or Gallery to add your own photos.")
                        helpRow(icon: "rectangle.grid.2x2.fill", text: "Tap Photos to view images you've saved for this brewery.")
                        helpRow(icon: "heart.fill", text: "Tap the heart to save this brewery to your Favorites.")
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
    }

    private func helpRow(icon: String, text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(Color.brewAmber)
                .frame(width: 32)
            Text(text)
                .font(.subheadline)
                .foregroundColor(Color.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color.brewMalt)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        BreweryDetailView(breweryId: "b54b16e1-ac3b-4bff-a11f-f7ae9ddc27e0")
            .environmentObject(TabSelection())
            .environmentObject(FavoritesStore())
            .environmentObject(RecentBreweriesStore())
    }
}
