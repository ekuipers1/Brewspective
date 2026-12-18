//
//  BreweryListView.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//

import SwiftUI

// MARK: - Type filter pill row

private let allTypes: [String] = [
    "All", "micro", "nano", "regional", "brewpub",
    "large", "bar", "contract", "taproom", "proprietor",
    "planning", "closed"
]

private struct TypeFilterRow: View {
    @Binding var selected: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(allTypes, id: \.self) { type in
                    let isActive = selected == type
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.15)) { selected = type }
                    }) {
                        Text(type == "All" ? "All" : type.capitalized)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(isActive ? .white : Color.white.opacity(0.55))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(isActive ? Color.brewAmber : Color.brewMalt)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(
                                isActive ? Color.clear : Color.brewAmber.opacity(0.25),
                                lineWidth: 1
                            ))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }
}

// MARK: - Country picker sheet

private struct CountryPickerSheet: View {
    @Binding var selected: Country?
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 36, height: 4)
                    .padding(.top, 12).padding(.bottom, 16)

                HStack {
                    Text("Browse by country")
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
                }
                .padding(.horizontal, 20).padding(.bottom, 16)

                ScrollView(showsIndicators: false) {
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                        spacing: 10
                    ) {
                        Button(action: { selected = nil; dismiss() }) {
                            HStack(spacing: 10) {
                                Text("🌍").font(.title2)
                                Text("All")
                                    .font(.subheadline).fontWeight(.semibold)
                                    .foregroundColor(.white)
                                Spacer()
                            }
                            .padding(14)
                            .background(selected == nil ? Color.brewAmber.opacity(0.25) : Color.brewMalt)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(selected == nil ? Color.brewAmber : Color.brewAmber.opacity(0.2), lineWidth: 1))
                        }
                        .buttonStyle(PlainButtonStyle())

                        ForEach(Country.all) { country in
                            Button(action: { selected = country; dismiss() }) {
                                HStack(spacing: 10) {
                                    Text(country.flag).font(.title2)
                                    Text(country.name)
                                        .font(.subheadline).fontWeight(.semibold)
                                        .foregroundColor(.white).lineLimit(1)
                                    Spacer()
                                }
                                .padding(14)
                                .background(selected?.id == country.id ? Color.brewAmber.opacity(0.25) : Color.brewMalt)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(selected?.id == country.id ? Color.brewAmber : Color.brewAmber.opacity(0.2), lineWidth: 1))
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 40)
                }
            }
        }
    }
}

// MARK: - Legend sheet

private struct LegendSheet: View {
    @Environment(\.dismiss) var dismiss

    private let legendItems: [(type: String, desc: LocalizedStringKey)] = [
        ("micro", "micro_description"), ("nano", "nano_description"),
        ("regional", "regional_description"), ("brewpub", "brewpub_description"),
        ("large", "large_description"), ("bar", "bar_description"),
        ("contract", "contract_description"), ("taproom", "bar_description"),
        ("proprietor", "proprietor_description"), ("planning", "planning_description"),
        ("closed", "closed_description"),
    ]

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 36, height: 4)
                    .padding(.top, 12).padding(.bottom, 16)
                HStack {
                    Text("Legend").font(.title3).fontWeight(.semibold).foregroundColor(.white)
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.6))
                            .frame(width: 28, height: 28)
                            .background(Color.brewMalt).clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 8) {
                        ForEach(legendItems, id: \.type) { item in
                            let style = brewTypeStyle(for: item.type)
                            HStack(spacing: 14) {
                                Image(systemName: style.iconName)
                                    .font(.system(size: 18)).foregroundColor(style.tint)
                                    .frame(width: 44, height: 44)
                                    .background(style.tint.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.type.capitalized)
                                        .font(.subheadline).fontWeight(.semibold).foregroundColor(.white)
                                    Text(item.desc).font(.caption)
                                        .foregroundColor(Color.white.opacity(0.45))
                                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                            }
                            .padding(12).background(Color.brewMalt)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color.brewAmber.opacity(0.2), lineWidth: 1))
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 40)
                }
            }
        }
    }
}

// MARK: - BreweryListView

struct BreweryListView: View {
    @EnvironmentObject var tabSelection: TabSelection
    @EnvironmentObject var favoritesStore: FavoritesStore

    var initialType: String     = "All"
    var initialCountry: Country? = nil

    @State private var breweries:     [Brewery] = []
    @State private var allLoaded:     [Brewery] = []
    @State private var page           = 1
    @State private var hasMore        = true
    @State private var isLoading      = false
    @State private var loadError:     String?   = nil
    @State private var searchText     = ""
    @State private var isSearching    = false
    @State private var searchResults: [Brewery] = []
    @State private var activeType:    String    = "All"
    @State private var activeCountry: Country?  = nil
    @State private var showLegend     = false
    @State private var showCountry    = false

    private let service = BreweryService()

    private var displayed: [Brewery] {
        let base = isSearching ? searchResults : breweries
        guard activeType != "All" else { return base }
        return base.filter { $0.breweryType == activeType }
    }

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                // Nav
                BrewNavBar(
                    title: "Breweries",
                    trailingIcon: "info.circle",
                    onTrailing: { showLegend = true }
                )

                // Search
                BrewSearchBar(text: $searchText, onSubmit: {
                    Task { await runSearch() }
                })
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                // Type pills
                TypeFilterRow(selected: $activeType)
                    .padding(.bottom, 8)

                // Country + count bar
                HStack(spacing: 8) {
                    Button(action: { showCountry = true }) {
                        HStack(spacing: 5) {
                            if let c = activeCountry {
                                Text(c.flag)
                                Text(c.name)
                                    .font(.caption).fontWeight(.semibold)
                                    .foregroundColor(Color.brewGold)
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(Color.brewGold.opacity(0.7))
                            } else {
                                Image(systemName: "globe").font(.caption)
                                Text("All countries")
                                    .font(.caption).fontWeight(.medium)
                                    .foregroundColor(Color.white.opacity(0.5))
                            }
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(activeCountry != nil ? Color.brewGold.opacity(0.12) : Color.brewMalt)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(
                            activeCountry != nil ? Color.brewGold.opacity(0.4) : Color.brewAmber.opacity(0.2),
                            lineWidth: 1
                        ))
                    }
                    .buttonStyle(PlainButtonStyle())
                    Spacer()
                    if !displayed.isEmpty {
                        Text("\(displayed.count) breweries")
                            .font(.caption)
                            .foregroundColor(Color.white.opacity(0.3))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                // List — using List for reliable scrolling inside NavigationStack
                List {
                    if isLoading && displayed.isEmpty {
                        ForEach(0..<8, id: \.self) { _ in
                            BrewLoadingRow()
                                .listRowBackground(Color.brewDark)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        }
                    } else if let error = loadError {
                        BrewEmptyState(
                            icon: "wifi.slash",
                            title: "Couldn't load breweries",
                            message: LocalizedStringKey(error)
                        )
                        .listRowBackground(Color.brewDark)
                        .listRowSeparator(.hidden)
                    } else if displayed.isEmpty && !isLoading {
                        BrewEmptyState(
                            icon: "magnifyingglass",
                            title: "No breweries found",
                            message: "Try adjusting your search or filters"
                        )
                        .listRowBackground(Color.brewDark)
                        .listRowSeparator(.hidden)
                    } else {
                        ForEach(displayed) { brewery in
                            NavigationLink(value: NavDestination.breweryDetail(id: brewery.id)) {
                                BrewRow(
                                    name: brewery.name,
                                    type: brewery.breweryType,
                                    city: brewery.city,
                                    stateProvince: brewery.stateProvince
                                )
                            }
                            .listRowBackground(Color.brewDark)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        }

                        // Pagination trigger
                        if !isSearching && hasMore && activeType == "All" {
                            Color.clear.frame(height: 1)
                                .listRowBackground(Color.brewDark)
                                .listRowSeparator(.hidden)
                                .onAppear { Task { await load() } }
                        }

                        if isLoading && !displayed.isEmpty {
                            HStack(spacing: 10) {
                                ProgressView().tint(Color.brewAmber)
                                Text("Loading more…")
                                    .font(.caption)
                                    .foregroundColor(Color.white.opacity(0.4))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .listRowBackground(Color.brewDark)
                            .listRowSeparator(.hidden)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(Color.brewDark)

                // Tab bar
                BrewTabBar(selected: Binding(
                    get: { tabSelection.activeTab },
                    set: { tabSelection.select($0) }
                ))
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showLegend) { LegendSheet() }
        .sheet(isPresented: $showCountry) {
            CountryPickerSheet(selected: $activeCountry)
        }
        .onAppear {
            activeType    = initialType
            activeCountry = initialCountry
            if breweries.isEmpty { Task { await load() } }
        }
        .onChange(of: activeType)    { _ in if !isSearching { filterLocally() } }
        .onChange(of: activeCountry) { _ in reload() }
        .onChange(of: searchText)    { newVal in if newVal.isEmpty { stopSearch() } }
    }

    // MARK: - Data

    private func load() async {
        guard hasMore, !isLoading else { return }
        isLoading = true
        loadError = nil
        do {
            let results = try await service.fetchBreweries(
                page: page,
                country: activeCountry?.apiValue
            )
            if results.isEmpty {
                hasMore = false
            } else {
                allLoaded.append(contentsOf: results)
                breweries = allLoaded
                page += 1
            }
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func runSearch() async {
        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isLoading   = true
        isSearching = true
        loadError   = nil
        do {
            searchResults = try await service.search(query: searchText)
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func stopSearch() {
        isSearching   = false
        searchResults = []
        breweries     = allLoaded
    }

    private func filterLocally() {
        breweries = allLoaded
    }

    private func reload() {
        allLoaded  = []
        breweries  = []
        page       = 1
        hasMore    = true
        activeType = "All"   // reset type filter so country results aren't hidden
        Task { await load() }
    }
}

#Preview {
    NavigationStack {
        BreweryListView()
            .environmentObject(TabSelection())
            .environmentObject(FavoritesStore())
    }
}
