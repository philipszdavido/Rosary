//
//  HomeView.swift
//  Rosary
//
//  "Today": an editorial cover for today's rosary, then saved and quick prayers.
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Binding var composer: ComposerStart?
    @Environment(AppSettings.self) private var settings
    @Query(sort: \CustomPrayer.orderIndex, order: .reverse) private var customs: [CustomPrayer]
    @Query(filter: #Predicate<PrayerSwiftDataItem> { $0.customPrayer == nil },
           sort: \PrayerSwiftDataItem.orderIndex, order: .reverse) private var singles: [PrayerSwiftDataItem]

    @State private var today = MysterySet.forDate()

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Masthead()
                        .padding(.top, 8)

                    RosaryCover(set: today)
                        .padding(.top, 20)

                    MysteryChips(today: MysterySet.forDate())
                        .padding(.top, 28)

                    if !savedRoutes.isEmpty {
                        SectionHeading(title: "Saved", kicker: "Your bookmarks")
                            .pageMargin()
                            .padding(.top, 48)
                        PrayerCarousel(items: savedRoutes)
                            .padding(.top, 16)
                    }

                    SectionHeading(title: "Quick prayers", kicker: "For any moment")
                        .pageMargin()
                        .padding(.top, 48)
                    PrayerCarousel(items: PrayerLibrary.quick.map { CarouselItem(route: .library($0.slug), title: $0.title, subtitle: $0.category.rawValue, preview: $0.preview) })
                        .padding(.top, 16)

                    ComposeCallout { composer = .new(nil) }
                        .pageMargin()
                        .padding(.top, 48)
                        .padding(.bottom, 40)
                }
                .readableWidth()
            }
            .background(Color.paper)
            .scrollIndicators(.hidden)
            .navigationDestination(for: PrayerRoute.self) { ReaderDestination(route: $0) }
            .hidesNavigationBar()
            .macNavigationTitle("Today")
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                today = MysterySet.forDate()
            }
        }
    }

    /// Bookmarks resolved to routes, in a stable order.
    private var savedRoutes: [CarouselItem] {
        var items: [CarouselItem] = []
        for key in settings.favorites.sorted() {
            if key == "rosary" {
                items.append(CarouselItem(route: .rosary(today), title: "Holy Rosary", subtitle: "Rosary", preview: today.title))
            } else if key.hasPrefix("builtin:"), let e = PrayerLibrary.bySlug[String(key.dropFirst(8))] {
                items.append(CarouselItem(route: .library(e.slug), title: e.title, subtitle: e.category.rawValue, preview: e.preview))
            } else if key.hasPrefix("custom:"), let id = UUID(uuidString: String(key.dropFirst(7))) {
                if let c = customs.first(where: { $0.id == id }) {
                    items.append(CarouselItem(route: .customSeries(id), title: c.name, subtitle: c.isRosary ? "My rosary" : "My series",
                                                 preview: "\(c.prayerSwiftDataItems.count) steps"))
                } else if let s = singles.first(where: { $0.id == id }) {
                    items.append(CarouselItem(route: .customSingle(id), title: s.name, subtitle: "My prayer", preview: s.data.firstLine))
                }
            }
        }
        return items
    }
}

// MARK: - Masthead

private struct Masthead: View {
    var body: some View {
        VStack(spacing: 6) {
            Text("Rosary Companion")
                .font(.serif(22, weight: .heavy, relativeTo: .title3))
                .foregroundStyle(Color.ink)
            Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .kickerStyle()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Cover

private struct RosaryCover: View {
    let set: MysterySet
    static let numerals = ["I", "II", "III", "IV", "V"]

    var body: some View {
        NavigationLink(value: PrayerRoute.rosary(set)) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Today")
                    .kickerStyle()
                    .pageMargin()
                    .padding(.top, 12)
                Text(set.title)
                    .font(.serif(38, relativeTo: .largeTitle))
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .pageMargin()
                    .padding(.top, 6)
                Text("Five decades · about 20 minutes · prayed on \(set.prayedOn)")
                    .font(.footnote)
                    .foregroundStyle(Color.inkSecondary)
                    .pageMargin()
                    .padding(.top, 10)

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(set.mysteries.enumerated()), id: \.offset) { i, m in
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text(Self.numerals[i])
                                .font(.serif(15, weight: .semibold, relativeTo: .subheadline))
                                .foregroundStyle(Color.inkSecondary)
                                .frame(width: 28, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(m.title)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(Color.ink)
                                Text("\(m.fruit) · \(m.scripture)")
                                    .font(.footnote)
                                    .foregroundStyle(Color.inkSecondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 10)
                        .overlay(alignment: .bottom) {
                            if i < set.mysteries.count - 1 { Rectangle().fill(Color.hairline).frame(height: 1) }
                        }
                    }
                }
                .multilineTextAlignment(.leading)
                .pageMargin()
                .padding(.top, 20)

                Text("Pray the Rosary")
                    .font(.system(.subheadline, weight: .semibold))
                    .textCase(.uppercase)
                    .tracking(1)
                    .foregroundStyle(Color.paper)
                    .frame(maxWidth: .infinity, minHeight: Metrics.buttonHeight)
                    .background(RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).fill(Color.ink))
                    .pageMargin()
                    .padding(.top, 24)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityLabel("Pray the Rosary, \(set.title)")
    }
}

private struct MysteryChips: View {
    let today: MysterySet
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Or choose the mysteries").kickerStyle().pageMargin()
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(MysterySet.allCases) { set in
                        NavigationLink(value: PrayerRoute.rosary(set)) {
                            Text(set == today ? "\(set.rawValue) · today" : set.rawValue)
                                .font(.system(.footnote, weight: .medium))
                                .foregroundStyle(Color.ink)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .overlay(Capsule().strokeBorder(Color.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Metrics.page)
            }
            .scrollIndicators(.hidden)
        }
    }
}

// MARK: - Carousel

struct CarouselItem: Identifiable, Hashable {
    let route: PrayerRoute
    let title: String
    let subtitle: String
    var preview: String = ""
    var id: PrayerRoute { route }
}

private struct PrayerCarousel: View {
    let items: [CarouselItem]

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 14) {
                ForEach(items) { item in
                    NavigationLink(value: item.route) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.subtitle).kickerStyle()
                            Text(item.title)
                                .font(.serif(19, relativeTo: .headline))
                                .foregroundStyle(Color.ink)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Text(item.preview)
                                .font(.footnote)
                                .foregroundStyle(Color.inkSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(16)
                        .frame(width: 200, height: 150, alignment: .topLeading)
                        .background(
                            RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous)
                                .strokeBorder(Color.hairline, lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableCardStyle())
                }
            }
            .padding(.horizontal, Metrics.page)
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: - Compose callout

private struct ComposeCallout: View {
    var action: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Make it yours").kickerStyle()
            Text("Compose your own prayers, routines and rosaries.")
                .font(.serif(26, relativeTo: .title))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            Button("Create a prayer", action: action)
                .buttonStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).fill(Color.mist))
    }
}
