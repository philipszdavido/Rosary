//
//  MyPrayersView.swift
//  Rosary
//
//  The user's own prayers: pray, edit, duplicate, delete, and create new ones.
//

import SwiftUI
import SwiftData

private enum MyFilter: String, CaseIterable, Identifiable {
    case all = "All", single = "Single", series = "Series", rosary = "Rosary"
    var id: String { rawValue }
}

/// One row model over both storage shapes.
private struct MyPrayerRow: Identifiable {
    enum Source { case custom(CustomPrayer), single(PrayerSwiftDataItem) }
    let id: UUID
    let title: String
    let kind: DraftKind
    let detail: String
    let order: Int
    let source: Source

    var route: PrayerRoute {
        switch source {
        case .custom: return .customSeries(id)
        case .single: return .customSingle(id)
        }
    }
}

struct MyPrayersView: View {
    @Binding var composer: ComposerStart?

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings
    @Query(sort: \CustomPrayer.orderIndex, order: .reverse) private var customs: [CustomPrayer]
    @Query(filter: #Predicate<PrayerSwiftDataItem> { $0.customPrayer == nil },
           sort: \PrayerSwiftDataItem.orderIndex, order: .reverse) private var singles: [PrayerSwiftDataItem]

    @State private var filter: MyFilter = .all
    @State private var search = ""
    @State private var pendingDelete: MyPrayerRow?

    private var rows: [MyPrayerRow] {
        let c = customs.map { cp -> MyPrayerRow in
            let n = cp.prayerSwiftDataItems.count
            return MyPrayerRow(id: cp.id, title: cp.name, kind: cp.isRosary ? .rosary : .series,
                               detail: "\(n) \(n == 1 ? "step" : "steps")", order: cp.orderIndex, source: .custom(cp))
        }
        let s = singles.map {
            MyPrayerRow(id: $0.id, title: $0.name, kind: .single,
                        detail: $0.data.firstLine, order: $0.orderIndex, source: .single($0))
        }
        let q = search.trimmingCharacters(in: .whitespaces)
        return (c + s)
            .filter { row in
                switch filter {
                case .all: return true
                case .single: return row.kind == .single
                case .series: return row.kind == .series
                case .rosary: return row.kind == .rosary
                }
            }
            .filter { q.isEmpty || $0.title.localizedCaseInsensitiveContains(q) }
            .sorted { $0.order > $1.order }
    }

    private var total: Int { customs.count + singles.count }

    var body: some View {
        NavigationStack {
            List {
                VStack(alignment: .leading, spacing: 6) {
                    Text(total == 0 ? "Nothing here yet" : "\(total) composed").kickerStyle()
                    Text("My Prayers").font(.serif(40, relativeTo: .largeTitle)).foregroundStyle(Color.ink)
                }
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: Metrics.page, bottom: 8, trailing: Metrics.page))

                if total == 0 {
                    EditorialEmptyState(
                        title: "Compose your first prayer",
                        message: "Write a personal prayer, chain favourites into a morning routine, or build a rosary of your own. Everything you make lives here.",
                        art: .cloud
                    ) {
                        Button("Create a prayer") { composer = .new(nil) }.buttonStyle(.primary)
                    }
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 16, leading: Metrics.page, bottom: 16, trailing: Metrics.page))
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(MyFilter.allCases) { f in
                                Chip(title: f.rawValue, isSelected: filter == f) { withAnimation(.snappy) { filter = f } }
                            }
                        }
                        .padding(.horizontal, Metrics.page)
                    }
                    .scrollIndicators(.hidden)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))

                    if rows.isEmpty {
                        Text("No prayers match.")
                            .foregroundStyle(Color.inkSecondary)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 16, leading: Metrics.page, bottom: 16, trailing: Metrics.page))
                    }

                    ForEach(rows) { row in
                        NavigationLink(value: row.route) {
                            RowView(row: row, isSaved: settings.isFavorite(row.route.favoriteKey))
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: Metrics.page, bottom: 0, trailing: Metrics.page))
                        .listRowBackground(Color.paper)
                        .listRowSeparatorTint(Color.hairline)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) { pendingDelete = row } label: { Label("Delete", systemImage: "trash") }
                            Button { edit(row) } label: { Label("Edit", systemImage: "pencil") }.tint(.gray)
                        }
                        .contextMenu {
                            Button { edit(row) } label: { Label("Edit", systemImage: "pencil") }
                            Button { duplicate(row) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                            Button { settings.toggleFavorite(row.route.favoriteKey) } label: {
                                settings.isFavorite(row.route.favoriteKey)
                                    ? Label("Remove from saved", systemImage: "bookmark.slash")
                                    : Label("Save", systemImage: "bookmark")
                            }
                            Divider()
                            Button(role: .destructive) { pendingDelete = row } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.paper)
            .searchable(text: $search, prompt: "Search my prayers")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: PrayerRoute.self) { ReaderDestination(route: $0) }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { composer = .new(nil) } label: { Label("New prayer", systemImage: "plus") }
                }
            }
            .confirmationDialog(
                "Delete “\(pendingDelete?.title ?? "")”?",
                isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                titleVisibility: .visible,
                presenting: pendingDelete
            ) { row in
                Button("Delete", role: .destructive) { delete(row) }
            } message: { _ in
                Text("This can't be undone.")
            }
        }
    }

    private func edit(_ row: MyPrayerRow) {
        switch row.source {
        case .custom(let c): composer = .edit(PrayerStore.draft(from: c))
        case .single(let s): composer = .edit(PrayerStore.draft(from: s))
        }
    }

    private func duplicate(_ row: MyPrayerRow) {
        withAnimation {
            switch row.source {
            case .custom(let c): PrayerStore.duplicate(c, in: context)
            case .single(let s): PrayerStore.duplicate(s, in: context)
            }
        }
    }

    private func delete(_ row: MyPrayerRow) {
        settings.favorites.remove(row.route.favoriteKey)
        withAnimation {
            switch row.source {
            case .custom(let c): PrayerStore.delete(c, in: context)
            case .single(let s): PrayerStore.delete(s, in: context)
            }
        }
    }
}

private struct RowView: View {
    let row: MyPrayerRow
    let isSaved: Bool

    var body: some View {
        HStack(spacing: 14) {
            KindGlyph(kind: row.kind)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(row.title).font(.serif(18, relativeTo: .headline)).foregroundStyle(Color.ink).lineLimit(1)
                    if isSaved {
                        Image(systemName: "bookmark.fill").font(.caption2).foregroundStyle(Color.ink)
                    }
                }
                Text("\(row.kind.shortTitle) · \(row.detail)")
                    .font(.footnote).foregroundStyle(Color.inkSecondary).lineLimit(1)
            }
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

/// Tiny monochrome badge per kind.
private struct KindGlyph: View {
    let kind: DraftKind
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.mist)
            switch kind {
            case .single: DotGrid(spacing: 5, radius: 0.7, color: .inkSecondary).padding(6)
            case .series: Hatch(spacing: 7, length: 4, color: .inkSecondary).padding(5)
            case .rosary: Blob(variant: 1).fill(Color.ink).padding(9)
            }
        }
        .frame(width: 42, height: 42)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .accessibilityHidden(true)
    }
}
