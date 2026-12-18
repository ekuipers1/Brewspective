//
//  HomeView.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//

import SwiftUI

// MARK: - Greeting

private func greeting() -> LocalizedStringKey {
    switch Calendar.current.component(.hour, from: Date()) {
    case 5..<12:  return "Good morning"
    case 12..<17: return "Good afternoon"
    default:      return "Good evening"
    }
}

// MARK: - Hero card

private struct HeroCard: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                // Decorative circle
                Circle()
                    .fill(Color.brewAmber.opacity(0.10))
                    .frame(width: 140, height: 140)
                    .offset(x: 28, y: -28)

                VStack(alignment: .leading, spacing: 8) {
                    // Badge
                    Label("Explore", systemImage: "building.2")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.brewAmber)
                        .clipShape(Capsule())

                    Text("Breweries")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Text("Search 12,000+ breweries worldwide")
                        .font(.subheadline)
                        .foregroundColor(Color.white.opacity(0.55))
                        .padding(.bottom, 4)

                    // CTA pill
                    HStack(spacing: 5) {
                        Text("Browse now")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Image(systemName: "arrow.right")
                            .font(.subheadline)
                    }
                    .foregroundColor(Color.brewDark)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Color.brewGold)
                    .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
            }
            .background(Color.brewMalt)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.brewAmber.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Quick access card

private struct QuickCard: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(tint)
                    .frame(width: 42, height: 42)
                    .background(tint.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(Color.white.opacity(0.45))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color.brewMalt)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.brewAmber.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Recent row

private struct RecentRow: View {
    let entry: RecentEntry
    @EnvironmentObject var tabSelection: TabSelection

    var locationText: String {
        [entry.city, entry.stateProvince]
            .compactMap { $0 }.filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    var body: some View {
        NavigationLink(value: NavDestination.breweryDetail(id: entry.id)) {
            HStack(spacing: 12) {
                let style = brewTypeStyle(for: entry.breweryType)
                Image(systemName: style.iconName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(style.tint)
                    .frame(width: 40, height: 40)
                    .background(style.tint.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .lineLimit(1)

                    HStack(spacing: 5) {
                        TypeBadge(type: entry.breweryType, small: true)
                        if !locationText.isEmpty {
                            Text(locationText)
                                .font(.caption)
                                .foregroundColor(Color.white.opacity(0.4))
                                .lineLimit(1)
                        }
                    }
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.2))
            }
            .padding(12)
            .background(Color.brewMalt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.brewAmber.opacity(0.18), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - HomeView

struct HomeView: View {
    @EnvironmentObject var tabSelection: TabSelection
    @EnvironmentObject var favoritesStore: FavoritesStore
    @EnvironmentObject var recentsStore: RecentBreweriesStore

    @State private var showSettings = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.brewDark.ignoresSafeArea()

            VStack(spacing: 0) {
                navBar
                scrollContent
                BrewTabBar(selected: Binding(
                    get: { tabSelection.activeTab },
                    set: { tabSelection.select($0) }
                ))
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    // MARK: Nav bar

    private var navBar: some View {
        HStack(spacing: 10) {
            // App logo + wordmark
            HStack(spacing: 9) {
                Image(systemName: "mug")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.brewAmber)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                Text("Brewspective")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            // Read the logo + wordmark as one heading, not "mug" then "Brewspective"
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Brewspective")
            .accessibilityAddTraits(.isHeader)

            Spacer()

            Button(action: { showSettings = true }) {
                Image(systemName: "gearshape")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.7))
                    .frame(width: 36, height: 36)
                    .background(Color.brewMalt)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.brewAmber.opacity(0.3), lineWidth: 1))
            }
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    // MARK: Scroll content

    private var scrollContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                greeting
                    .padding(.horizontal, 18)
                    .padding(.bottom, 18)

                HeroCard { tabSelection.select(.breweries) }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 16)

                quickAccessGrid
                    .padding(.bottom, 18)

                if !recentsStore.recents.isEmpty {
                    recentSection
                        .padding(.bottom, 18)
                }

                // Bottom padding for tab bar
                Color.clear.frame(height: 90)
            }
        }
    }

    // MARK: Greeting

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Brewspective.greeting())
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(Color.white.opacity(0.4))
                .textCase(.uppercase)
                .tracking(1.0)

            Text(headline)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
    }

    /// One translatable sentence; the **bold** part is drawn in gold. Splitting it
    /// into "Find your " + "next pint" lost the space and broke word order and
    /// grammar in other languages.
    private var headline: AttributedString {
        var text = AttributedString(localized: "Find your **next pint**")
        let highlighted = text.runs
            .filter { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true }
            .map(\.range)
        for range in highlighted {
            text[range].foregroundColor = Color.brewGold
        }
        return text
    }

    // MARK: Quick access grid

    private var quickAccessGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            BrewSectionHeader(title: "Quick access")
                .padding(.horizontal, 18)

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                spacing: 10
            ) {
                QuickCard(
                    title: "Favorites",
                    subtitle: "Your saved spots",
                    systemImage: "heart",
                    tint: Color.brewAmber
                ) { tabSelection.select(.favorites) }

                QuickCard(
                    title: "Map",
                    subtitle: "Breweries near you",
                    systemImage: "map",
                    tint: Color.brewHop
                ) { tabSelection.select(.map) }

                QuickCard(
                    title: "By type",
                    subtitle: "Micro, nano, brewpub…",
                    systemImage: "square.grid.2x2",
                    tint: Color.brewGold
                ) { tabSelection.select(.breweries) }

                QuickCard(
                    title: "By country",
                    subtitle: "Browse worldwide",
                    systemImage: "globe",
                    tint: Color(red: 0.624, green: 0.478, blue: 0.918)
                ) { tabSelection.select(.breweries) }
            }
            .padding(.horizontal, 14)
        }
    }

    // MARK: Recently viewed

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()
                .background(Color.brewAmber.opacity(0.2))
                .padding(.horizontal, 14)
                .padding(.bottom, 2)

            BrewSectionHeader(title: "Recently viewed")
                .padding(.horizontal, 18)

            VStack(spacing: 8) {
                ForEach(Array(recentsStore.recents.prefix(3))) { entry in
                    RecentRow(entry: entry)
                        .padding(.horizontal, 14)
                }
            }
        }
    }
}


// MARK: - Preview

#Preview {
    NavigationStack {
        HomeView()
            .environmentObject(TabSelection())
            .environmentObject(FavoritesStore())
            .environmentObject({
                let s = RecentBreweriesStore()
                // Seed a couple of fake recents so the section renders
                let b1 = Brewery(
                    id: "founders-brewing-grand-rapids-mi",
                    name: "Founders Brewing Co.",
                    breweryType: "micro",
                    street: "235 Grandville Ave SW",
                    address1: nil, address2: nil, address3: nil,
                    city: "Grand Rapids",
                    stateProvince: "MI",
                    postalCode: "49503",
                    country: "United States",
                    phone: "6163559819",
                    websiteUrl: "https://foundersbrewing.com",
                    latitude: 42.960536, longitude: -85.679502, state: nil, countyProvince: nil
                )
                let b2 = Brewery(
                    id: "dogfish-head-brewing-rehoboth-beach-de",
                    name: "Dogfish Head Brewing",
                    breweryType: "brewpub",
                    street: "320 Rehoboth Ave",
                    address1: nil, address2: nil, address3: nil,
                    city: "Rehoboth Beach",
                    stateProvince: "DE",
                    postalCode: "19971",
                    country: "United States",
                    phone: nil, websiteUrl: nil,
                    latitude: nil, longitude: nil, state: nil, countyProvince: nil
                )
                s.record(b1)
                s.record(b2)
                return s
            }())
    }
}
