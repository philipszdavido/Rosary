//
//  PrayerPickerSheet.swift
//  Rosary
//
//  Multi-select prayer picker. Checkboxes show the order prayers will be
//  added in (1, 2, 3…). Filter by category and search title + text.
//

import SwiftUI
import SwiftData

struct PickerItem: Identifiable, Hashable {
    let id: String
    let title: String
    let text: String
    let group: String
    var caption: String? = nil
    var preview: String { caption ?? text.firstLine }

    /// Built-in items never change, so they're computed once.
    static let builtIn: [PickerItem] = {
        let library = PrayerLibrary.composable.map {
            PickerItem(id: "lib:\($0.slug)", title: $0.title, text: $0.prayer?.data ?? "", group: $0.category.rawValue)
        }
        let mysteries = MysterySet.allCases.flatMap { set in
            set.mysteries.indices.map { i -> PickerItem in
                let p = set.announcement(i)
                return PickerItem(id: "mys:\(set.rawValue):\(i)", title: p.name, text: p.data, group: "Mysteries", caption: p.caption)
            }
        }
        return library + mysteries
    }()
}

struct PrayerPickerSheet: View {
    let isRosary: Bool
    var onAdd: ([DraftStep]) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<PrayerSwiftDataItem> { $0.customPrayer == nil },
           sort: \PrayerSwiftDataItem.orderIndex, order: .reverse)
    private var mine: [PrayerSwiftDataItem]

    @State private var search = ""
    @State private var group = "All"
    @State private var selection: [String] = []   // ordered
    @State private var writingNew = false

    private static let mineGroup = "Mine"

    private var items: [PickerItem] {
        let custom = mine.map {
            PickerItem(id: "own:\($0.id.uuidString)", title: $0.name, text: $0.data, group: Self.mineGroup)
        }
        return custom + PickerItem.builtIn
    }

    private var groups: [String] {
        var g = ["All"]
        if !mine.isEmpty { g.append(Self.mineGroup) }
        g += PrayerCategory.allCases.filter { c in PrayerLibrary.composable.contains { $0.category == c } }.map(\.rawValue)
        g.append("Mysteries")
        return g
    }

    private var filtered: [PickerItem] {
        let q = search.trimmingCharacters(in: .whitespaces)
        return items.filter { item in
            (group == "All" || item.group == group) &&
            (q.isEmpty || item.title.localizedCaseInsensitiveContains(q) || item.text.localizedCaseInsensitiveContains(q))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { writingNew = true } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "square.and.pencil")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(width: 30, height: 30)
                                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color.ink, lineWidth: 1.2))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Write a new prayer").font(.body.weight(.medium))
                                Text("Add your own words as a step").font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                        }
                        .foregroundStyle(Color.ink)
                    }
                    .listRowBackground(Color.paper)
                }

                Section {
                    if filtered.isEmpty {
                        Text("No prayers match “\(search)”.")
                            .foregroundStyle(Color.inkSecondary)
                            .listRowBackground(Color.paper)
                    }
                    ForEach(filtered) { item in
                        let order = selection.firstIndex(of: item.id)
                        Button { toggle(item) } label: {
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.title).font(.body.weight(.medium)).foregroundStyle(Color.ink)
                                    Text(item.preview).font(.footnote).foregroundStyle(Color.inkSecondary).lineLimit(1)
                                }
                                Spacer(minLength: 8)
                                SquareCheck(isOn: order != nil, number: order.map { $0 + 1 }, size: 28)
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.paper)
                        .accessibilityAddTraits(order != nil ? .isSelected : [])
                        .accessibilityValue(order.map { "Selected, number \($0 + 1)" } ?? "")
                    }
                } header: {
                    chips
                        .textCase(nil)
                        .listRowInsets(EdgeInsets())
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.paper)
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search prayers or words")
            .navigationTitle("Add prayers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                if !selection.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Clear") { withAnimation(.snappy) { selection.removeAll() } }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(addTitle) { commit() }
                    .buttonStyle(.primary)
                    .disabled(selection.isEmpty)
                    .pageMargin()
                    .padding(.vertical, 10)
                    .background(Color.paper)
                    .overlay(alignment: .top) { Rectangle().fill(Color.hairline).frame(height: 1) }
            }
            .sensoryFeedback(.selection, trigger: selection)
            .sheet(isPresented: $writingNew) {
                StepEditorSheet(step: DraftStep(name: "", text: ""), isRosary: isRosary, isNew: true) { step in
                    onAdd([step])
                    dismiss()
                }
            }
        }
        .tint(Color.ink)
    }

    private var addTitle: String {
        switch selection.count {
        case 0: return "Select prayers"
        case 1: return "Add 1 prayer"
        default: return "Add \(selection.count) prayers"
        }
    }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(groups, id: \.self) { g in
                    Chip(title: g, isSelected: group == g) { withAnimation(.snappy) { group = g } }
                }
            }
            .padding(.horizontal, Metrics.page)
            .padding(.vertical, 10)
        }
        .scrollIndicators(.hidden)
        .background(Color.paper)
    }

    private func toggle(_ item: PickerItem) {
        if let i = selection.firstIndex(of: item.id) {
            selection.remove(at: i)
        } else {
            selection.append(item.id)
        }
    }

    private func commit() {
        let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let steps = selection.compactMap { byID[$0] }.map { item in
            DraftStep(name: item.title, text: item.text,
                      isBead: isRosary && (item.title == "Our Father" || item.title == "Hail Mary"),
                      caption: item.caption)
        }
        onAdd(steps)
        dismiss()
    }
}
