//
//  FavoritesView.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//
//  Replaces FavoriteView.swift.
//
//  Key improvement: loads instantly from FavoritesStore (UserDefaults cache).
//  No network call needed just to show the list.
//  Tapping a row pushes BreweryDetailView via NavigationStack.

import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject var tabSelection:   TabSelection
    @EnvironmentObject var favoritesStore: FavoritesStore

    @State private var searchText = ""

    private var displayed: [FavoriteEntry] {
        guard !searchText.isEmpty else { return favoritesStore.favorites }
        return favoritesStore.favorites.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            BrewNavBar(title: "Favorites")
                .padding(.bottom, 4)

            if !favoritesStore.favorites.isEmpty {
                BrewSearchBar(
                    text: $searchText,
                    placeholder: "Search favorites…"
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }

            if favoritesStore.favorites.isEmpty {
                emptyState
            } else {
                listBody
                    .frame(maxHeight: .infinity)
            }

            BrewTabBar(selected: Binding(
                get: { tabSelection.activeTab },
                set: { tabSelection.select($0) }
            ))
        }
        .background(Color.brewDark.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    // MARK: List

    // A List (not a ScrollView) is required: .swipeActions only works on List rows.
    private var listBody: some View {
        List {
            if displayed.isEmpty {
                BrewEmptyState(
                    icon: "magnifyingglass",
                    title: "No matches",
                    message: "No favorites match your search"
                )
                .listRowBackground(Color.brewDark)
                .listRowSeparator(.hidden)
            } else {
                countHeader
                    .listRowBackground(Color.brewDark)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 0, trailing: 16))

                ForEach(displayed) { entry in
                    PlainNavigationRow(value: .breweryDetail(id: entry.id)) {
                        favoriteRow(entry)
                    }
                    .listRowBackground(Color.brewDark)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            withAnimation { favoritesStore.remove(id: entry.id) }
                        } label: {
                            Label("Remove", systemImage: "heart.slash")
                        }
                        .tint(Color(red: 0.886, green: 0.294, blue: 0.290))
                    }
                }
            }
        }
        .listStyle(.plain)
        .environment(\.defaultMinListRowHeight, 0)   // keeps the "N saved" header row compact
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .background(Color.brewDark)
    }

    // MARK: Count header

    private var countHeader: some View {
        HStack {
            Text(searchText.isEmpty
                 ? "\(favoritesStore.favorites.count) saved"
                 : "\(displayed.count) of \(favoritesStore.favorites.count)")
                .font(.caption)
                .foregroundColor(Color.white.opacity(0.35))
            Spacer()
        }
        .padding(.bottom, 4)
    }

    // MARK: Row

    private func favoriteRow(_ entry: FavoriteEntry) -> some View {
        HStack(spacing: 12) {
            let style = brewTypeStyle(for: entry.breweryType)

            Image(systemName: style.iconName)
                .font(.system(size: 18))
                .foregroundColor(style.tint)
                .frame(width: 44, height: 44)
                .background(style.tint.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    TypeBadge(type: entry.breweryType, small: true)

                    let loc = [entry.city, entry.stateProvince]
                        .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
                    if !loc.isEmpty {
                        Text(loc)
                            .font(.caption)
                            .foregroundColor(Color.white.opacity(0.4))
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: 4)

            Image(systemName: "heart.fill")
                .font(.system(size: 13))
                .foregroundColor(Color(red: 0.886, green: 0.294, blue: 0.290).opacity(0.7))

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.2))
        }
        .padding(12)
        .background(Color.brewMalt)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.brewAmber.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: Empty state

    private var emptyState: some View {
        VStack {
            Spacer()
            BrewEmptyState(
                icon: "heart",
                title: "No favorites yet",
                message: "Tap the heart on any brewery to save it here"
            )

            Button(action: { tabSelection.select(.breweries) }) {
                HStack(spacing: 6) {
                    Image(systemName: "building.2")
                    Text("Browse breweries")
                        .fontWeight(.semibold)
                }
                .foregroundColor(Color.brewDark)
                .padding(.horizontal, 20)
                .padding(.vertical, 11)
                .background(Color.brewGold)
                .clipShape(Capsule())
            }
            .padding(.top, 8)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    NavigationStack {
        FavoritesView()
            .environmentObject(TabSelection())
            .environmentObject({
                let store = FavoritesStore()
                // Seed preview data
                let b1 = Brewery(
                    id: "founders-brewing-grand-rapids-mi",
                    name: "Founders Brewing Co.",
                    breweryType: "micro",
                    street: nil, address1: nil, address2: nil, address3: nil,
                    city: "Grand Rapids", stateProvince: "MI",
                    postalCode: nil, country: nil, phone: nil,
                    websiteUrl: nil, latitude: nil, longitude: nil, state: nil, countyProvince: nil
                )
                let b2 = Brewery(
                    id: "dogfish-head-brewing-rehoboth-beach-de",
                    name: "Dogfish Head Brewing",
                    breweryType: "brewpub",
                    street: nil, address1: nil, address2: nil, address3: nil,
                    city: "Rehoboth Beach", stateProvince: "DE",
                    postalCode: nil, country: nil, phone: nil,
                    websiteUrl: nil, latitude: nil, longitude: nil, state: nil, countyProvince: nil
                )
                let b3 = Brewery(
                    id: "goose-island-clybourn-chicago-il",
                    name: "Goose Island Clybourn",
                    breweryType: "closed",
                    street: nil, address1: nil, address2: nil, address3: nil,
                    city: "Chicago", stateProvince: "IL",
                    postalCode: nil, country: nil, phone: nil,
                    websiteUrl: nil, latitude: nil, longitude: nil, state: nil, countyProvince: nil
                )
                store.toggle(b1); store.toggle(b2); store.toggle(b3)
                return store
            }())
    }
}
