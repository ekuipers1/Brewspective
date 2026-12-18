# Brewspective

Are you a craft beer enthusiast always on the lookout for new and exciting breweries? Look no further! Introducing Brewspective, the ultimate app for discovering breweries worldwide. With Brewspective, you can explore a wide range of breweries, filter them by type or country, view them on a map, and even mark your favorites. Let’s dive into what makes Brewspective the go-to app for brewery exploration.

Explore a World of Breweries
Brewspective leverages data from the Open Brewery DB API, providing you with an extensive and up-to-date list of breweries. Whether you’re a fan of microbreweries, nano breweries, brewpubs, or regional breweries, Brewspective has something for everyone. Our easy-to-navigate list ensures that you can find the perfect brewery to visit, no matter where you are.

Tailored to Your Preferences
With Brewspective, finding the right brewery has never been easier. Use our advanced filters to sort breweries by type or country, allowing you to quickly locate breweries that match your specific preferences. Whether you’re planning a trip abroad or just looking for local options, Brewspective helps you discover breweries that suit your taste.

Interactive Map Feature
Want to see which breweries are around you? Brewspective’s interactive map feature displays breweries near your current location, making it simple to plan your next brewery visit. Just open the map, and you’ll see pins representing various breweries in your vicinity. Tap on any pin to get more details about the brewery, including its address, contact information, and website.

Favorite Your Top Picks
Found a brewery you love? With Brewspective, you can easily favorite breweries, so you can quickly access them later. This feature is perfect for keeping track of breweries you want to revisit or recommend to friends. Your favorite breweries are stored in a dedicated section, making it simple to keep all your top picks in one place.

Get Started with Brewspective Today!
Brewspective is designed to enhance your brewery exploration experience. Whether you’re a seasoned craft beer aficionado or just starting your journey into the world of breweries, our app is the perfect companion. Download Brewspective today and start discovering the best breweries around the globe!

## How to build and run

**Requirements:** Xcode 15.2 or later, iOS 17.2 or later (iPhone only). There are no package dependencies.

1. Open `Brewspective.xcodeproj` in Xcode.
2. Pick the **Brewspective** scheme and an iPhone simulator.
3. Press **Run** (⌘R).

To run on a real iPhone, choose your own team under *Signing & Capabilities*.

From the command line:

```bash
xcodebuild -project Brewspective.xcodeproj -scheme Brewspective -destination 'platform=iOS Simulator,name=iPhone 17' build
```

### Tests

The `BrewspectiveTests` target uses Swift Testing. It covers:

- decoding Open Brewery DB records
- addresses, phone and website links
- the favorites and recently viewed lists
- saving and deleting photos

The tests use their own UserDefaults suite and a temporary folder, so they never touch your real favorites or photos. Run them with **Test** (⌘U), or:

```bash
xcodebuild test -project Brewspective.xcodeproj -scheme Brewspective -destination 'platform=iOS Simulator,name=iPhone 17'
```

### Project layout

| Folder | Contents |
|---|---|
| `Brewspective/Data` | API client (`BreweryService`), models, favorites and recents stores |
| `Brewspective/Brewery` | Brewery list, detail screen, photos and geocoding |
| `Brewspective/Map` | Map tab |
| `Brewspective/Favorites` | Favorites tab |
| `Brewspective/Settings` | Settings, privacy policy and the add/update forms |
| `Brewspective/Helpers` | Design system, photo storage, string catalog |
| `BrewspectiveTests` | Unit tests |

Brewery data comes from the free [Open Brewery DB](https://www.openbrewerydb.org) API, which needs no key.
