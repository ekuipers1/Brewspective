//
//  MapView.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//

import SwiftUI
import MapKit
import CoreLocation

// MARK: - ViewModel

@MainActor
final class MapViewModel: NSObject, ObservableObject, CLLocationManagerDelegate {

    private static let defaultSpan = MKCoordinateSpan(latitudeDelta: 0.15, longitudeDelta: 0.15)
    private static let startRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        span: defaultSpan
    )

    /// Drives the map. Set it (through move(to:)) to move the map.
    @Published var cameraPosition: MapCameraPosition = .region(startRegion)
    /// What the map is showing now, kept current by onMapCameraChange.
    /// "Search this area" and the fallbacks fetch around its centre.
    var region = startRegion
    @Published var breweries:       [Brewery] = []
    @Published var selectedBrewery: Brewery?  = nil
    @Published var isLoading        = false
    @Published var loadError:       String?   = nil
    @Published var userLocation:    CLLocationCoordinate2D? = nil
    @Published var authDenied       = false

    var mappable: [Brewery] { breweries.filter { $0.coordinate != nil } }

    private let locationManager = CLLocationManager()
    private let service         = BreweryService()
    private var didSetInitial   = false

    override init() {
        super.init()
        locationManager.delegate        = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
    }

    // MARK: Location

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.first else { return }
        Task { @MainActor in
            self.userLocation = loc.coordinate
            if !self.didSetInitial {
                self.didSetInitial = true
                await self.fetch(at: loc.coordinate)
                self.locationManager.stopUpdatingLocation()
            }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                self.locationManager.startUpdatingLocation()
            case .denied, .restricted:
                self.authDenied = true
                await self.fetch(at: self.region.center)
            default: break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didFailWithError error: Error) {
        Task { @MainActor in
            if self.breweries.isEmpty {
                await self.fetch(at: self.region.center)
            }
        }
    }

    // MARK: Fetch

    func fetch(at coord: CLLocationCoordinate2D) async {
        guard !isLoading else { return }
        isLoading = true
        loadError = nil
        move(to: coord, span: region.span)
        do {
            breweries = try await service.fetchNearby(coordinate: coord)
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    func recenterOnUser() {
        if let loc = userLocation {
            move(to: loc, span: Self.defaultSpan)
            Task { await fetch(at: loc) }
        } else {
            locationManager.startUpdatingLocation()
        }
    }

    func refresh() {
        Task { await fetch(at: region.center) }
    }

    func move(to center: CLLocationCoordinate2D, span: MKCoordinateSpan) {
        let target = MKCoordinateRegion(center: center, span: span)
        region = target
        cameraPosition = .region(target)
    }
}

// MARK: - Pin view

private struct BreweryPin: View {
    let brewery: Brewery
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        let style = brewTypeStyle(for: brewery.breweryType)
        Button(action: onTap) {
            VStack(spacing: 2) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.brewGold : Color.brewMalt)
                        .frame(width: isSelected ? 44 : 34, height: isSelected ? 44 : 34)
                        .overlay(
                            Circle().stroke(
                                isSelected ? Color.brewGold : style.tint.opacity(0.8),
                                lineWidth: isSelected ? 2.5 : 1.5
                            )
                        )
                        .shadow(color: .black.opacity(0.4), radius: 4, y: 2)

                    Image(systemName: style.iconName)
                        .font(.system(size: isSelected ? 18 : 14, weight: .semibold))
                        .foregroundColor(isSelected ? Color.brewDark : style.tint)
                }
                Image(systemName: "triangle.fill")
                    .font(.system(size: 6))
                    .foregroundColor(isSelected ? Color.brewGold : Color.brewMalt)
                    .offset(y: -3)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(Text("\(brewery.name), \(brewery.breweryType.capitalized)"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .scaleEffect(isSelected ? 1.15 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isSelected)
    }
}

// MARK: - Mini detail card

private struct MiniDetailCard: View {
    let brewery: Brewery
    let onDismiss: () -> Void
    let onViewDetail: () -> Void
    @EnvironmentObject var favoritesStore: FavoritesStore

    var body: some View {
        VStack(spacing: 0) {
            // Handle row — drag handle + close button
            HStack {
                Spacer()
                RoundedRectangle(cornerRadius: 2.5)
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 36, height: 4)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.5))
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .accessibilityLabel("Close")
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            HStack(alignment: .top, spacing: 12) {
                let style = brewTypeStyle(for: brewery.breweryType)
                Image(systemName: style.iconName)
                    .font(.system(size: 20))
                    .foregroundColor(style.tint)
                    .frame(width: 48, height: 48)
                    .background(style.tint.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 5) {
                    Text(brewery.name)
                        .font(.headline).foregroundColor(.white).lineLimit(2)
                    HStack(spacing: 6) {
                        TypeBadge(type: brewery.breweryType, small: true)
                        if !brewery.locationLabel.isEmpty {
                            Text(brewery.locationLabel)
                                .font(.caption)
                                .foregroundColor(Color.white.opacity(0.45))
                                .lineLimit(1)
                        }
                    }
                    if let url = brewery.phoneURL {
                        ActionPill(icon: "phone.fill", label: "Call") {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                Spacer()
                Button(action: { favoritesStore.toggle(brewery) }) {
                    Image(systemName: favoritesStore.isFavorite(brewery.id) ? "heart.fill" : "heart")
                        .font(.system(size: 18))
                        .foregroundColor(
                            favoritesStore.isFavorite(brewery.id)
                                ? Color(red: 0.886, green: 0.294, blue: 0.290)
                                : Color.white.opacity(0.35)
                        )
                }
                .accessibilityLabel(favoritesStore.isFavorite(brewery.id) ? "Remove from favorites" : "Add to favorites")
            }
            .padding(.horizontal, 16)

            Button(action: onViewDetail) {
                HStack {
                    Text("View full details").font(.subheadline).fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "arrow.right").font(.subheadline)
                }
                .foregroundColor(Color.brewDark)
                .padding(.horizontal, 16).padding(.vertical, 11)
                .background(Color.brewGold)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 20)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .background(Color.brewMalt)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
            .stroke(Color.brewAmber.opacity(0.25), lineWidth: 1))
        .padding(.horizontal, 12).padding(.bottom, 8)
        // Drag down to dismiss
        .gesture(
            DragGesture(minimumDistance: 30, coordinateSpace: .local)
                .onEnded { value in
                    if value.translation.height > 40 { onDismiss() }
                }
        )
    }
}

// MARK: - Nearby list sheet

private struct NearbyListSheet: View {
    let breweries: [Brewery]
    @Binding var selected: Brewery?
    let onViewDetail: (String) -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 2.5)
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 36, height: 4)
                    .padding(.top, 10).padding(.bottom, 14)
                HStack {
                    Text("Nearby breweries")
                        .font(.title3).fontWeight(.semibold).foregroundColor(.white)
                    Spacer()
                    Text("\(breweries.count)")
                        .font(.caption).fontWeight(.semibold).foregroundColor(Color.brewAmber)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.brewAmber.opacity(0.15)).clipShape(Capsule())
                }
                .padding(.horizontal, 20).padding(.bottom, 12)

                List {
                    ForEach(breweries) { brewery in
                        Button(action: {
                            selected = brewery
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                onViewDetail(brewery.id)
                            }
                        }) {
                            BrewRow(name: brewery.name, type: brewery.breweryType,
                                    city: brewery.city, stateProvince: brewery.stateProvince)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .listRowBackground(Color.brewDark)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
    }
}

// MARK: - BreweryDetailID

private struct BreweryDetailID: Identifiable { let id: String }

// MARK: - MapView

struct MapView: View {
    @EnvironmentObject var tabSelection:   TabSelection
    @EnvironmentObject var favoritesStore: FavoritesStore

    @StateObject private var vm = MapViewModel()
    @State private var showNearby      = false
    @State private var detailBreweryId: String? = nil

    var body: some View {
        ZStack(alignment: .bottom) {

            breweryMap

            // Floating controls
            VStack {
                HStack(spacing: 10) {
                    controlButton(icon: "location.fill", label: "Show my location") { vm.recenterOnUser() }
                    Spacer()
                    listButton
                    controlButton(icon: "arrow.triangle.2.circlepath", label: "Search this area") { vm.refresh() }
                }
                .padding(.horizontal, 16)
                .padding(.top, 56)
                Spacer()
            }

            // Mini card
            if let brewery = vm.selectedBrewery {
                MiniDetailCard(
                    brewery: brewery,
                    onDismiss: { withAnimation { vm.selectedBrewery = nil } },
                    onViewDetail: {
                        detailBreweryId = brewery.id
                        vm.selectedBrewery = nil
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Tab bar
            if vm.selectedBrewery == nil {
                BrewTabBar(selected: Binding(
                    get: { tabSelection.activeTab },
                    set: { tabSelection.select($0) }
                ))
                .transition(.move(edge: .bottom))
            }
        }
        .navigationBarHidden(true)
        .animation(.easeInOut(duration: 0.25), value: vm.selectedBrewery?.id)
        .sheet(isPresented: $showNearby) {
            NearbyListSheet(
                breweries: vm.breweries,
                selected: Binding(
                    get: { vm.selectedBrewery },
                    set: { b in
                        if let b = b {
                            vm.selectedBrewery = b
                            if let coord = b.coordinate {
                                vm.move(to: coord, span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
                            }
                        }
                    }
                ),
                onViewDetail: { id in detailBreweryId = id }
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(item: Binding(
            get: { detailBreweryId.map { BreweryDetailID(id: $0) } },
            set: { newVal in
                detailBreweryId = newVal?.id
                if newVal == nil { withAnimation { vm.selectedBrewery = nil } }
            }
        )) { item in
            NavigationStack {
                BreweryDetailView(breweryId: item.id)
                    .environmentObject(favoritesStore)
            }
        }
    }

    // MARK: - Map

    private var breweryMap: some View {
        Map(position: $vm.cameraPosition) {
            UserAnnotation()
            ForEach(vm.mappable) { brewery in
                Annotation(brewery.name, coordinate: brewery.coordinate!, anchor: .bottom) {
                    pin(for: brewery)
                }
                .annotationTitles(.hidden)
            }
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            vm.region = context.region
        }
        .ignoresSafeArea()
        .onTapGesture {
            withAnimation { vm.selectedBrewery = nil }
        }
    }

    private func pin(for brewery: Brewery) -> some View {
        let isSelected = vm.selectedBrewery?.id == brewery.id
        return BreweryPin(brewery: brewery, isSelected: isSelected) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                vm.selectedBrewery = isSelected ? nil : brewery
            }
        }
    }

    // MARK: - Helpers

    private func controlButton(icon: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color.brewAmber)
                .frame(width: 40, height: 40)
                .background(.regularMaterial)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
        }
        .accessibilityLabel(label)
    }

    private var listButton: some View {
        Button(action: { showNearby = true }) {
            HStack(spacing: 6) {
                if vm.isLoading {
                    ProgressView().tint(Color.brewAmber).scaleEffect(0.8)
                } else {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color.brewAmber)
                    Text("\(vm.breweries.count) nearby")
                        .font(.caption).fontWeight(.semibold).foregroundColor(.primary)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(.regularMaterial)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
        }
        .accessibilityLabel(vm.isLoading ? Text("Loading nearby breweries") : Text("\(vm.breweries.count) nearby"))
        .accessibilityHint("Shows the breweries as a list")
        .disabled(vm.breweries.isEmpty && !vm.isLoading)
    }
}

#Preview {
    NavigationStack {
        MapView()
            .environmentObject(TabSelection())
            .environmentObject(FavoritesStore())
    }
}
