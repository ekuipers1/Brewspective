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
    "large", "bar", "contract", "taproom", "beergarden", "cidery",
    "proprietor", "planning", "closed"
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
                    .accessibilityAddTraits(isActive ? .isSelected : [])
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
                    .accessibilityLabel("Close")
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
        ("contract", "contract_description"), ("taproom", "taproom_description"),
        ("beergarden", "beergarden_description"), ("cidery", "cidery_description"),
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
                    .accessibilityLabel("Close")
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
                                    .accessibilityHidden(true)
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

    @State private var breweries:     [Brewery] = []
    @State private var page           = 1
    @State private var hasMore        = true
    @State private var isLoading      = false
    @State private var loadError:     String?   = nil
    @State private var searchText     = ""
    @State private var isSearching    = false
    @State private var isSearchLoading = false
    @State private var searchResults: [Brewery] = []
    @State private var activeType:    String
    @State private var activeCountry: Country?
    @State private var showLegend     = false
    @State private var showCountry    = false
    @State private var didInitialLoad = false
    // Real number of breweries for the current type + country (from /meta).
    // nil while loading or if the request failed.
    @State private var totalCount:    Int?      = nil
    // Bumped on every reload so responses for an old filter are ignored.
    @State private var generation     = 0

    private let service = BreweryService()

    // Initial filters are applied once, here, so returning from a detail
    // screen (which re-fires onAppear) no longer resets the user's choice.
    init(initialType: String = "All", initialCountry: Country? = nil) {
        _activeType    = State(initialValue: initialType)
        _activeCountry = State(initialValue: initialCountry)
    }

    private var apiType: String? { activeType == "All" ? nil : activeType }

    private var isBusy: Bool { isSearching ? isSearchLoading : isLoading }

    // Browse results are filtered server-side. The search endpoint has no
    // type filter, so search results are filtered here instead.
    private var displayed: [Brewery] {
        guard isSearching else { return breweries }
        guard let type = apiType else { return searchResults }
        return searchResults.filter { $0.breweryType == type }
    }

    /// The count next to the country filter. Browsing shows the real total for
    /// the filters; searching shows how many results came back.
    private var shownCount: Int? {
        let count = isSearching ? displayed.count : totalCount
        // Nothing to count: the empty state already says so.
        return count == 0 ? nil : count
    }

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                // Nav
                BrewNavBar(
                    title: "Breweries",
                    trailingIcon: "info.circle",
                    trailingLabel: "Brewery types",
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
                    .accessibilityHint("Choose a country to filter by")
                    Spacer()
                    if let count = shownCount {
                        Text("\(count) breweries")
                            .font(.caption)
                            .foregroundColor(Color.white.opacity(0.3))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                // List — using List for reliable scrolling inside NavigationStack
                List {
                    if isBusy && displayed.isEmpty {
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

                        Button(action: {
                            if isSearching { Task { await runSearch() } } else { reload() }
                        }) {
                            Text("Retry")
                                .font(.subheadline).fontWeight(.semibold)
                                .foregroundColor(Color.brewDark)
                                .padding(.horizontal, 24).padding(.vertical, 10)
                                .background(Color.brewGold)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PlainButtonStyle())
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.brewDark)
                        .listRowSeparator(.hidden)
                    } else if displayed.isEmpty && !isBusy {
                        BrewEmptyState(
                            icon: "magnifyingglass",
                            title: "No breweries found",
                            message: "Try adjusting your search or filters"
                        )
                        .listRowBackground(Color.brewDark)
                        .listRowSeparator(.hidden)
                    } else {
                        ForEach(displayed) { brewery in
                            PlainNavigationRow(value: .breweryDetail(id: brewery.id)) {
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
                        if !isSearching && hasMore {
                            Color.clear.frame(height: 1)
                                .listRowBackground(Color.brewDark)
                                .listRowSeparator(.hidden)
                                .onAppear { Task { await load() } }
                        }

                        if !isSearching && isLoading && !displayed.isEmpty {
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
            guard !didInitialLoad else { return }
            didInitialLoad = true
            Task { await load() }
            Task { await loadTotal() }
        }
        .onChange(of: activeType)    { reload() }
        .onChange(of: activeCountry) { reload() }
        .onChange(of: searchText)    { _, newVal in if newVal.isEmpty { stopSearch() } }
    }

    // MARK: - Data

    private func load() async {
        guard hasMore, !isLoading else { return }
        let requestGeneration = generation
        isLoading = true
        loadError = nil
        do {
            let results = try await service.fetchBreweries(
                page: page,
                type: apiType,
                country: activeCountry?.apiValue
            )
            // A filter changed while this request was in flight: drop it.
            // The newer load owns isLoading now.
            guard requestGeneration == generation else { return }
            if results.isEmpty {
                hasMore = false
            } else {
                let known = Set(breweries.map(\.id))
                breweries.append(contentsOf: results.filter { !known.contains($0.id) })
                page += 1
            }
        } catch {
            guard requestGeneration == generation else { return }
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func loadTotal() async {
        let requestGeneration = generation
        let total = try? await service.fetchTotal(type: apiType, country: activeCountry?.apiValue)
        guard requestGeneration == generation else { return }
        totalCount = total
    }

    private func runSearch() async {
        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isSearchLoading = true
        isSearching     = true
        loadError       = nil
        do {
            searchResults = try await service.search(query: searchText)
        } catch {
            loadError = error.localizedDescription
        }
        isSearchLoading = false
    }

    private func stopSearch() {
        isSearching   = false
        searchResults = []
        loadError     = nil
    }

    private func reload() {
        generation += 1
        breweries  = []
        page       = 1
        hasMore    = true
        isLoading  = false
        loadError  = nil
        totalCount = nil
        Task { await load() }
        Task { await loadTotal() }
    }
}

#Preview {
    NavigationStack {
        BreweryListView()
            .environmentObject(TabSelection())
            .environmentObject(FavoritesStore())
    }
}
