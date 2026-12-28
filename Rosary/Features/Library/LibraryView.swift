//
//  LibraryView.swift
//  Rosary
//
//  All built-in prayers, grouped by category, searchable by title and words.
//

import SwiftUI

struct LibraryView: View {
    @Environment(AppSettings.self) private var settings
    @State private var search = ""
    @State private var category: PrayerCategory?

    private var sections: [(PrayerCategory, [LibraryEntry])] {
        let q = search.trimmingCharacters(in: .whitespaces)
        return PrayerLibrary.byCategory.compactMap { cat, entries in
            if let category, category != cat { return nil }
            guard !q.isEmpty else { return (cat, entries) }
            let hits = entries.filter { e in
                e.title.localizedCaseInsensitiveContains(q) ||
                e.steps.contains { $0.data.localizedCaseInsensitiveContains(q) }
            }
            return hits.isEmpty ? nil : (cat, hits)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: []) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(PrayerLibrary.all.count) prayers").kickerStyle()
                        Text("Library").font(.serif(40, relativeTo: .largeTitle)).foregroundStyle(Color.ink)
                    }
                    .pageMargin()
                    .padding(.top, 8)

                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            Chip(title: "All", isSelected: category == nil) { withAnimation(.snappy) { category = nil } }
                            ForEach(PrayerCategory.allCases) { c in
                                Chip(title: c.rawValue, isSelected: category == c) {
                                    withAnimation(.snappy) { category = category == c ? nil : c }
                                }
                            }
                        }
                        .padding(.horizontal, Metrics.page)
                    }
                    .scrollIndicators(.hidden)
                    .padding(.top, 16)

                    if sections.isEmpty {
                        Text("No prayers match “\(search)”.")
                            .foregroundStyle(Color.inkSecondary)
                            .pageMargin()
                            .padding(.top, 40)
                    }

                    ForEach(sections, id: \.0) { cat, entries in
                        Text(cat.rawValue)
                            .font(.serif(22, relativeTo: .title2))
                            .foregroundStyle(Color.ink)
                            .accessibilityAddTraits(.isHeader)
                            .pageMargin()
                            .padding(.top, 36)
                            .padding(.bottom, 4)
                        ForEach(entries) { e in
                            NavigationLink(value: PrayerRoute.library(e.slug)) {
                                LibraryRow(entry: e, isSaved: settings.isFavorite(e.favoriteKey))
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    settings.toggleFavorite(e.favoriteKey)
                                } label: {
                                    settings.isFavorite(e.favoriteKey)
                                        ? Label("Remove from saved", systemImage: "bookmark.slash")
                                        : Label("Save", systemImage: "bookmark")
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 40)
                .readableWidth()
            }
            .background(Color.paper)
            .scrollDismissesKeyboard(.immediately)
            .searchable(text: $search, prompt: "Search titles or words")
            .macNavigationTitle("Library")
            .navigationDestination(for: PrayerRoute.self) { ReaderDestination(route: $0) }
            .inlineNavigationTitle()
        }
    }
}

private struct LibraryRow: View {
    let entry: LibraryEntry
    let isSaved: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(entry.title).font(.body.weight(.medium)).foregroundStyle(Color.ink)
                    if isSaved {
                        Image(systemName: "bookmark.fill").font(.caption2).foregroundStyle(Color.ink)
                            .accessibilityLabel("Saved")
                    }
                }
                Text(entry.preview).font(.footnote).foregroundStyle(Color.inkSecondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            if entry.isSeries {
                Text("Guided").kickerStyle()
            }
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Color.inkTertiary)
        }
        .padding(.vertical, 14)
        .pageMargin()
        .overlay(alignment: .bottom) { Rectangle().fill(Color.hairline).frame(height: 1).pageMargin() }
        .contentShape(Rectangle())
    }
}
