//
//  SettingsView.swift
//  Brewspective
//
//  Redesigned by Erik Kuipers
//
//  Replaces: BrewerySettingsView.swift, AddEstablishmentView.swift,
//            UpdateEstablishmentView.swift
//
//  Presented as a .sheet from HomeView's gear button.
//  All sub-views are nested here — no separate navigation pushes.
//
//  Sections:
//    1. App Icon picker
//    2. Quick actions  (What's New · Language · Privacy Policy)
//    3. Community      (Add Establishment · Update Establishment)
//    4. Credits        (Open Brewery DB · ECKO Design · version)

import SwiftUI
import MessageUI
import CoreLocation

// MARK: - Settings section header

private struct SettingsSectionHeader: View {
    let title: LocalizedStringKey
    var body: some View {
        Text(title)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(Color.white.opacity(0.35))
            .textCase(.uppercase)
            .tracking(1.2)
            .padding(.top, 4)
    }
}

// MARK: - Settings row
// Designed to sit inside a SettingsGroupCard — no individual card background.

private struct SettingsRow: View {
    let icon: String
    let tint: Color
    let label: LocalizedStringKey
    var chevron: Bool = true
    var externalLink: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(tint)
                    .frame(width: 34, height: 34)
                    .background(tint.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                Text(label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                Spacer()

                if externalLink {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.2))
                } else if chevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.2))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())   // whole row is tappable, not only the icon and text
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Settings group card
// Wraps multiple SettingsRow in one card with dividers between them.

private struct SettingsGroupCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(Color.brewSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.brewAmber.opacity(0.18), lineWidth: 1)
        )
    }
}

// Divider used between rows inside a SettingsGroupCard
private struct RowDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.brewAmber.opacity(0.1))
            .frame(height: 0.5)
            .padding(.leading, 62)
    }
}

// MARK: - App icon picker

private struct IconPickerSection: View {
    private let iconOptions: [(name: String, asset: String)] = [
        (name: "Brewspective", asset: "Brewspective"),
        (name: "Hop",          asset: "Hop"),
        (name: "Beer Map",     asset: "Beer Map"),
        (name: "Beer Mugs",    asset: "Beer Mugs"),
        (name: "Night Pint",   asset: "Night Pint"),
        (name: "Hop Cone",     asset: "Hop Cone"),
        (name: "Bubbles",      asset: "Bubbles"),
        (name: "Cheers",       asset: "Cheers"),
    ]
    @State private var current: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingsSectionHeader(title: "App icon")

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                spacing: 10
            ) {
                ForEach(iconOptions, id: \.name) { option in
                    let isSelected = current == option.asset ||
                        (current == nil && option.asset == "Brewspective")

                    Button(action: { setIcon(option.asset) }) {
                        VStack(spacing: 6) {
                            Image(uiImage: UIImage(named: option.asset) ?? UIImage())
                                .resizable()
                                .scaledToFit()
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(isSelected ? Color.brewGold : Color.clear, lineWidth: 2.5)
                                )

                            Text(option.name)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(isSelected ? Color.brewGold : Color.white.opacity(0.45))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 4)
                        .background(isSelected ? Color.brewGold.opacity(0.1) : Color.brewSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(
                                    isSelected ? Color.brewGold.opacity(0.5) : Color.brewAmber.opacity(0.15),
                                    lineWidth: 1
                                )
                        )
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
        }
    }

    private func setIcon(_ name: String) {
        let iconName: String? = name == "Brewspective" ? nil : name
        UIApplication.shared.setAlternateIconName(iconName) { error in
            if error == nil { current = iconName }
        }
    }
}

// MARK: - What's New sheet

private struct WhatsNewSheet: View {
    @Environment(\.dismiss) var dismiss

    private let versions: [(version: String, items: [String])] = [
        ("2.0 — Full rebuild", [
            "New dark craft aesthetic throughout",
            "Tab bar navigation",
            "Instant-loading favorites (no more full API fetch)",
            "Redesigned map with pin detail cards",
            "Type and country filters in the brewery list",
            "Recently viewed on home screen",
            "Localization: FR, NL, IT, PT, PL, JA, KO",
        ]),
        ("1.0.1 (11)", [
            "Added share functionality",
            "Added image functionality",
            "Added route to brewery",
        ]),
    ]

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                sheetHandle
                HStack {
                    Text("What's new?")
                        .font(.title3).fontWeight(.semibold).foregroundColor(.white)
                    Spacer()
                    closeButton { dismiss() }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(versions, id: \.version) { release in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(release.version)
                                    .font(.headline)
                                    .foregroundColor(Color.brewGold)

                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(release.items, id: \.self) { item in
                                        HStack(alignment: .top, spacing: 10) {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 13))
                                                .foregroundColor(Color.brewHop)
                                                .padding(.top, 1)
                                            Text(item)
                                                .font(.subheadline)
                                                .foregroundColor(Color.white.opacity(0.75))
                                        }
                                    }
                                }
                                .padding(14)
                                .background(Color.brewMalt)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Color.brewAmber.opacity(0.2), lineWidth: 1)
                                )
                            }
                        }
                        Color.clear.frame(height: 40)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }
}

// MARK: - Privacy policy text

/// The privacy policy files use a small subset of Markdown: `###` headings
/// (sometimes closed with `###` too), blank-line paragraphs and inline `**bold**`.
/// This splits a file into blocks that the sheet draws as headings and paragraphs.
enum PolicyBlock: Equatable {
    case heading(String)
    case paragraph(String)

    static func parse(_ source: String) -> [PolicyBlock] {
        source
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { block in
                guard block.hasPrefix("#") else { return .paragraph(block) }
                let title = block.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
                return .heading(title)
            }
    }

    /// Inline Markdown (bold, links) with email addresses turned into mailto links.
    static func attributed(_ text: String) -> AttributedString {
        let linked = text.replacingOccurrences(
            of: #"([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,})"#,
            with: "[$1](mailto:$1)",
            options: .regularExpression
        )
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: linked, options: options)) ?? AttributedString(text)
    }
}

// MARK: - Privacy sheet

private struct PrivacySheet: View {
    @Environment(\.dismiss) var dismiss
    @State private var blocks: [PolicyBlock] = []
    @State private var failed = false

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                sheetHandle
                HStack {
                    Text("Privacy Policy")
                        .font(.title3).fontWeight(.semibold).foregroundColor(.white)
                    Spacer()
                    closeButton { dismiss() }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        if failed {
                            Text("Privacy policy file not found.")
                                .font(.subheadline)
                                .foregroundColor(Color.white.opacity(0.7))
                        }
                        ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                            switch block {
                            case .heading(let title):
                                Text(title)
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .padding(.top, index == 0 ? 0 : 12)
                                    .accessibilityAddTraits(.isHeader)
                            case .paragraph(let text):
                                Text(PolicyBlock.attributed(text))
                                    .font(.subheadline)
                                    .foregroundColor(Color.white.opacity(0.7))
                                    .lineSpacing(3)
                                    .tint(Color.brewAmber)
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .onAppear { loadPrivacy() }
    }

    private func loadPrivacy() {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        let fileMap = ["es": "PolíticadePrivacidad", "de": "Datenschutzrichtlinie"]
        let file = fileMap[code] ?? "PrivacyPolicy"
        if let url = Bundle.main.url(forResource: file, withExtension: "txt"),
           let content = try? String(contentsOf: url, encoding: .utf8) {
            blocks = PolicyBlock.parse(content)
        } else {
            failed = true
        }
    }
}

// MARK: - Establishment form (shared by Add and Update)

struct EstablishmentForm: View {
    let mode: Mode
    /// The brewery being corrected. Opened from a brewery's detail screen
    /// this prefills the form; from Settings it is nil and the form is blank.
    let brewery: Brewery?
    @Environment(\.dismiss) var dismiss

    enum Mode { case add, update }

    @State private var name:          String
    @State private var street:        String
    @State private var city:          String
    @State private var stateProvince: String
    @State private var postalCode:    String
    @State private var country:       String
    @State private var phone:         String
    @State private var website:       String
    @State private var selectedType:  String
    @State private var submitterType  = "Owner"
    @State private var hasPermission  = false
    @State private var showMail       = false
    @State private var mailResult: Result<MFMailComposeResult, Error>?

    init(mode: Mode, brewery: Brewery? = nil) {
        self.mode    = mode
        self.brewery = brewery
        _name          = State(initialValue: brewery?.name          ?? "")
        _street        = State(initialValue: brewery?.street        ?? "")
        _city          = State(initialValue: brewery?.city          ?? "")
        _stateProvince = State(initialValue: brewery?.stateProvince ?? "")
        _postalCode    = State(initialValue: brewery?.postalCode    ?? "")
        _country       = State(initialValue: brewery?.country       ?? "")
        _phone         = State(initialValue: brewery?.phone         ?? "")
        _website       = State(initialValue: brewery?.websiteUrl    ?? "")
        _selectedType  = State(initialValue: brewery?.breweryType   ?? "micro")
    }

    private static let baseTypes = [
        "micro", "nano", "regional", "brewpub", "large", "planning",
        "bar", "contract", "proprietor", "taproom", "beergarden", "cidery", "closed"
    ]

    // Keep the brewery's own type selectable even if it isn't in the list
    // (in case the API adds a new type).
    private var typeOptions: [String] {
        Self.baseTypes.contains(selectedType) ? Self.baseTypes : Self.baseTypes + [selectedType]
    }

    private var canSubmit: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()
            VStack(spacing: 0) {
                sheetHandle
                HStack {
                    Text(mode == .add ? "Add an establishment" : "Update establishment")
                        .font(.title3).fontWeight(.semibold).foregroundColor(.white)
                    Spacer()
                    closeButton { dismiss() }
                }
                .padding(.horizontal, 20).padding(.bottom, 8)

                formBody
            }
        }
        .sheet(isPresented: $showMail) {
            if MFMailComposeViewController.canSendMail() {
                MailView(
                    result: $mailResult,
                    subject: mode == .add
                        ? "New Establishment Information"
                        : "Update Establishment Information",
                    recipients: [mode == .add
                        ? "brew_new@eckodesign.eu"
                        : "brew_update@eckodesign.eu"],
                    messageBody: emailBody(),
                    onDismiss: { dismiss() }
                )
            } else {
                ZStack {
                    Color.brewDark.ignoresSafeArea()
                    BrewEmptyState(
                        icon: "envelope.badge.shield.half.filled",
                        title: "Can't send email",
                        message: "No mail account is configured on this device"
                    )
                }
            }
        }
    }

    private var formBody: some View {
        Form {
            if mode == .update && brewery == nil {
                Section {
                    Label("Tip: open a brewery and tap “Suggest an edit” to fill this in automatically.",
                          systemImage: "lightbulb")
                        .font(.footnote)
                        .foregroundColor(Color.white.opacity(0.7))
                }
            }

            Section {
                TextField("Name of the establishment", text: $name)
                TextField("Street", text: $street)
                TextField("City", text: $city)
                TextField("State / Province", text: $stateProvince)
                TextField("Postal Code", text: $postalCode)
                TextField("Country", text: $country)
                TextField("Phone number", text: $phone)
                    .keyboardType(.phonePad)
                TextField("Website", text: $website)
                    .keyboardType(.URL)
                    .autocapitalization(.none)
            } header: {
                Text("Establishment information")
            }

            Section {
                Picker("Type of establishment", selection: $selectedType) {
                    ForEach(typeOptions, id: \.self) { t in
                        Text(t.capitalized).tag(t)
                    }
                }
            }

            Section {
                Picker("Are you the owner?", selection: $submitterType) {
                    Text("Owner").tag("Owner")
                    Text("Individual").tag("Individual")
                }
                .pickerStyle(.segmented)

                if submitterType == "Individual" {
                    Toggle("Do you have permission from the owner?", isOn: $hasPermission)
                }
            } header: {
                Text("Submitter information")
            }

            Section {
                Button("Submit") { showMail = true }
                    .foregroundColor(canSubmit ? Color.brewAmber : Color.white.opacity(0.3))
                    .disabled(!canSubmit)
            } footer: {
                if !canSubmit {
                    Text("Enter the name of the establishment to submit.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.brewDark)
    }

    private func emailBody() -> String {
        // The Open Brewery DB id tells the maintainers exactly which record to fix.
        let idLine = brewery.map { "Brewery ID: \($0.id)\n" } ?? ""
        return """
        \(idLine)Name: \(name)
        Street: \(street)
        City: \(city)
        State/Province: \(stateProvince)
        Postal Code: \(postalCode)
        Country: \(country)
        Phone: \(phone)
        Website: \(website)
        Type: \(selectedType)
        Submitter: \(submitterType)
        Permission: \(submitterType == "Individual" ? (hasPermission ? "Yes" : "No") : "N/A")
        """
    }
}

// MARK: - SettingsView (main)

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss

    @State private var showWhatsNew  = false
    @State private var showPrivacy   = false
    @State private var showAddForm   = false
    @State private var showUpdateForm = false

    var body: some View {
        ZStack {
            Color.brewDark.ignoresSafeArea()

            VStack(spacing: 0) {
                sheetHandle

                // ── Header ──────────────────────────────────────────
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Settings")
                            .font(.title2).fontWeight(.bold).foregroundColor(.white)
                        Text("Brewspective preferences")
                            .font(.caption)
                            .foregroundColor(Color.white.opacity(0.4))
                    }
                    Spacer()
                    closeButton { dismiss() }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 14)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {

                        // ── Hero banner ──────────────────────────────
                        heroBanner

                        // ── App Icon ─────────────────────────────────
                        IconPickerSection()

                        // ── General ──────────────────────────────────
                        SettingsSectionHeader(title: "General")

                        SettingsGroupCard {
                            SettingsRow(
                                icon: "megaphone.fill",
                                tint: Color.brewAmber,
                                label: "What's new?"
                            ) { showWhatsNew = true }

                            RowDivider()

                            SettingsRow(
                                icon: "globe",
                                tint: Color(red: 0.216, green: 0.541, blue: 0.867),
                                label: "Language",
                                chevron: false,
                                externalLink: true
                            ) {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }

                            RowDivider()

                            SettingsRow(
                                icon: "lock.shield.fill",
                                tint: Color(red: 0.624, green: 0.478, blue: 0.918),
                                label: "Privacy Policy"
                            ) { showPrivacy = true }
                        }

                        // ── Community ────────────────────────────────
                        SettingsSectionHeader(title: "Community")
                        communityCard

                        // ── Credits ──────────────────────────────────
                        SettingsSectionHeader(title: "Credits")
                        creditsCard

                        Color.clear.frame(height: 40)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .sheet(isPresented: $showWhatsNew)   { WhatsNewSheet() }
        .sheet(isPresented: $showPrivacy)    { PrivacySheet() }
        .sheet(isPresented: $showAddForm)    { EstablishmentForm(mode: .add) }
        .sheet(isPresented: $showUpdateForm) { EstablishmentForm(mode: .update) }
    }

    // MARK: Hero banner

    private var heroBanner: some View {
        HStack(spacing: 14) {
            Image(systemName: "mug.fill")
                .font(.system(size: 26))
                .foregroundColor(.white)
                .frame(width: 56, height: 56)
                .background(Color.brewAmber)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text("Brewspective")
                    .font(.headline).fontWeight(.bold).foregroundColor(.white)
                Text("Your craft beer companion.\n12,000+ breweries worldwide.")
                    .font(.caption)
                    .foregroundColor(Color.white.opacity(0.5))
                    .lineSpacing(2)

                Text(getAppVersion())
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(Color.brewGold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.brewGold.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.brewGold.opacity(0.3), lineWidth: 1))
            }

            Spacer()
        }
        .padding(16)
        .background(Color.brewMalt)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.brewAmber.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: Community card

    private var communityCard: some View {
        VStack(spacing: 0) {
            // Header band
            HStack(spacing: 12) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 15))
                    .foregroundColor(Color.brewHop)
                    .frame(width: 34, height: 34)
                    .background(Color.brewHop.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Help us grow")
                        .font(.subheadline).fontWeight(.semibold).foregroundColor(.white)
                    Text("Know a missing brewery? Let us know.")
                        .font(.caption).foregroundColor(Color.white.opacity(0.45))
                }
                Spacer()
            }
            .padding(14)
            .background(Color.brewMalt)

            Rectangle()
                .fill(Color.brewAmber.opacity(0.15))
                .frame(height: 0.5)

            // Rows
            SettingsRow(
                icon: "plus.circle.fill",
                tint: Color.brewHop,
                label: "Add an establishment"
            ) { showAddForm = true }
            .background(Color.brewSurface)

            RowDivider()

            SettingsRow(
                icon: "pencil.circle.fill",
                tint: Color.brewAmber,
                label: "Update an establishment"
            ) { showUpdateForm = true }
            .background(Color.brewSurface)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.brewAmber.opacity(0.18), lineWidth: 1)
        )
    }

    // MARK: Credits card

    private var creditsCard: some View {
        VStack(spacing: 0) {
            creditRow(
                icon: "cylinder.split.1x2.fill",
                iconTint: Color.brewAmber,
                label: "Data provided by",
                linkText: "Open Brewery DB",
                url: "https://www.openbrewerydb.org"
            )

            RowDivider()

            creditRow(
                icon: "chevron.left.forwardslash.chevron.right",
                iconTint: Color.brewHop,
                label: "Development and design by",
                linkText: "ECKO Design",
                url: "https://eckodesign.eu/"
            )
        }
        .background(Color.brewSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.brewAmber.opacity(0.18), lineWidth: 1)
        )
    }

    private func creditRow(
        icon: String,
        iconTint: Color,
        label: LocalizedStringKey,
        linkText: LocalizedStringKey,
        url: String
    ) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(iconTint)
                    .frame(width: 34, height: 34)
                    .background(iconTint.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.caption)
                        .foregroundColor(Color.white.opacity(0.4))
                    Text(linkText)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(iconTint)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.2))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
    }
}

// MARK: - Shared sheet chrome helpers

private var sheetHandle: some View {
    RoundedRectangle(cornerRadius: 2.5)
        .fill(Color.white.opacity(0.2))
        .frame(width: 36, height: 4)
        .padding(.top, 12)
        .padding(.bottom, 16)
}

private func closeButton(action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Image(systemName: "xmark")
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.6))
            .frame(width: 28, height: 28)
            .background(Color.brewMalt)
            .clipShape(Circle())
    }
    .accessibilityLabel("Close")
}

// MARK: - MailView (UIKit bridge)

struct MailView: UIViewControllerRepresentable {
    @Environment(\.presentationMode) var presentationMode
    @Binding var result: Result<MFMailComposeResult, Error>?
    let subject:     String
    let recipients:  [String]
    let messageBody: String
    let onDismiss:   () -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.mailComposeDelegate = context.coordinator
        vc.setSubject(subject)
        vc.setToRecipients(recipients)
        vc.setMessageBody(messageBody, isHTML: false)
        return vc
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let parent: MailView
        init(_ parent: MailView) { self.parent = parent }

        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            parent.presentationMode.wrappedValue.dismiss()
            parent.result = Result<MFMailComposeResult, Error>.success(result)
            parent.onDismiss()
        }
    }
}

// MARK: - Wire SettingsView into HomeView
// In HomeView.swift, replace SettingsPlaceholder with SettingsView:
//
//   .sheet(isPresented: $showSettings) {
//       SettingsView()
//   }

#Preview {
    SettingsView()
}
