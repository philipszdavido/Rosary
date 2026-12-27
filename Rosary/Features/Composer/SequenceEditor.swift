//
//  SequenceEditor.swift
//  Rosary
//
//  Builder for prayer series and custom rosaries.
//  - Hold & drag to reorder, swipe to duplicate/delete (with Undo).
//  - Rosary mode: per-step bead toggle and one-tap decades with mysteries.
//

import SwiftUI

struct SequenceEditor: View {
    @Binding var draft: PrayerDraft
    var showProblems: Bool

    @State private var showPicker = false
    @State private var editingStep: DraftStep?
    @State private var writingNew = false
    @State private var preview: IdentifiedSession?
    @State private var toast: ToastMessage?
    @State private var lastAddedID: DraftStep.ID?
    @FocusState private var titleFocused: Bool

    private var isRosary: Bool { draft.kind == .rosary }

    private var minutes: Int {
        let words = draft.steps.reduce(0) { $0 + $1.text.wordCount }
        return max(1, Int((Double(words) / 130).rounded(.up)))
    }

    var body: some View {
        ScrollViewReader { proxy in
            List {
                header
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 8, leading: Metrics.page, bottom: 8, trailing: Metrics.page))

                Section {
                    if draft.steps.isEmpty {
                        emptyState
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 8, leading: Metrics.page, bottom: 8, trailing: Metrics.page))
                    }
                    ForEach(Array(draft.steps.enumerated()), id: \.element.id) { offset, step in
                        StepRow(number: offset + 1, step: step, showsBead: isRosary,
                                isNew: step.id == lastAddedID)
                            .contentShape(Rectangle())
                            .onTapGesture { editingStep = step }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) { delete(ids: [step.id]) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button { duplicate(step) } label: {
                                    Label("Duplicate", systemImage: "plus.square.on.square")
                                }
                                .tint(.gray)
                                if isRosary {
                                    Button { toggleBead(step) } label: {
                                        Label(step.isBead ? "Not a bead" : "Bead", systemImage: step.isBead ? "circle" : "circle.fill")
                                    }
                                    .tint(.black)
                                }
                            }
                            .contextMenu { contextMenu(for: step, at: offset) }
                            .listRowInsets(EdgeInsets(top: 0, leading: Metrics.page, bottom: 0, trailing: Metrics.page))
                            .listRowBackground(Color.paper)
                            .listRowSeparatorTint(Color.hairline)
                    }
                    .onMove { from, to in draft.steps.move(fromOffsets: from, toOffset: to) }
                    .onDelete { offsets in delete(ids: offsets.map { draft.steps[$0].id }) }
                } header: {
                    if !draft.steps.isEmpty {
                        HStack {
                            Text("\(draft.steps.count) steps").kickerStyle()
                            Spacer()
                            Text("Hold to reorder · swipe for more")
                                .font(.caption2)
                                .foregroundStyle(Color.inkTertiary)
                        }
                        .textCase(nil)
                        .padding(.horizontal, Metrics.page - 20)
                    }
                }

                Color.clear.frame(height: 8).id("bottom").listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.paper)
            .safeAreaInset(edge: .bottom) { addBar }
            .onChange(of: draft.steps.count) { old, new in
                if new > old { withAnimation { proxy.scrollTo("bottom", anchor: .bottom) } }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Button {
                    preview = IdentifiedSession(session: ReaderSession(
                        title: draft.trimmedTitle.isEmpty ? "Untitled" : draft.trimmedTitle,
                        kicker: "Preview", steps: draft.playableSteps, favoriteKey: "preview"))
                } label: {
                    Label("Preview", systemImage: "play.circle")
                        .labelStyle(.titleAndIcon)
                        .font(.subheadline.weight(.medium))
                }
                .disabled(draft.steps.isEmpty)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { titleFocused = false }.fontWeight(.semibold)
            }
        }
        .sheet(isPresented: $showPicker) {
            PrayerPickerSheet(isRosary: isRosary) { add($0) }
        }
        .sheet(item: $editingStep) { step in
            StepEditorSheet(step: step, isRosary: isRosary, isNew: false) { updated in
                if let i = draft.steps.firstIndex(where: { $0.id == updated.id }) { draft.steps[i] = updated }
            } onDelete: {
                delete(ids: [step.id])
            }
        }
        .sheet(isPresented: $writingNew) {
            StepEditorSheet(step: DraftStep(name: "", text: ""), isRosary: isRosary, isNew: true) { add([$0]) }
        }
        .fullScreenCover(item: $preview) { ReaderView(session: $0.session) }
        .toast($toast)
        .onAppear { if draft.trimmedTitle.isEmpty && draft.steps.isEmpty { titleFocused = true } }
        .sensoryFeedback(.impact(weight: .light), trigger: draft.steps.count)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(draft.isExisting ? "Edit \(draft.kind.shortTitle.lowercased())" : draft.kind.title).kickerStyle()
            TextField(isRosary ? "Name your rosary" : "Name your series", text: $draft.title, axis: .vertical)
                .font(.serif(30, relativeTo: .largeTitle))
                .foregroundStyle(Color.ink)
                .lineLimit(1...3)
                .focused($titleFocused)
                .onChange(of: draft.title) { _, new in
                    if new.contains("\n") {
                        draft.title = new.replacingOccurrences(of: "\n", with: "")
                        titleFocused = false
                    }
                }
                .accessibilityLabel("Title")
            if showProblems, draft.trimmedTitle.isEmpty {
                ProblemHint(text: "Give it a title")
            }

            Picker("Type", selection: Binding(
                get: { draft.kind },
                set: { new in withAnimation(.snappy) { switchKind(to: new) } }
            )) {
                Text("Series").tag(DraftKind.series)
                Text("Rosary").tag(DraftKind.rosary)
            }
            .pickerStyle(.segmented)
            .padding(.top, 4)

            Text(summaryLine)
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .padding(.bottom, 8)
    }

    private var summaryLine: String {
        if draft.steps.isEmpty {
            return isRosary ? "Prayers marked as beads are counted on the bead strip while you pray."
                            : "Prayers are prayed in order, one step at a time."
        }
        var parts = ["\(draft.steps.count) \(draft.steps.count == 1 ? "step" : "steps")"]
        if isRosary { parts.append("\(draft.beadCount) beads") }
        parts.append("about \(minutes) min")
        return parts.joined(separator: " · ")
    }

    // MARK: Empty state

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 14) {
            EditorialArt(style: isRosary ? .cloud : .hatch).frame(height: 130)
            Text("No prayers yet").font(.serif(22, relativeTo: .title2)).foregroundStyle(Color.ink)
            Text(isRosary
                 ? "Add a whole decade in one tap, or pick prayers from the library and mark which ones are counted on beads."
                 : "Pick prayers from the library or write your own. You can reorder them any time.")
                .font(.callout)
                .foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if showProblems {
                ProblemHint(text: "Add at least one prayer")
            }
        }
        .padding(.vertical, 8)
    }

    // MARK: Add bar

    private var addBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    if isRosary {
                        decadeMenu
                        Button("+ Opening") { add(RosaryBuilder.opening().map(DraftStep.init)) }
                            .buttonStyle(.secondaryCompact)
                        Button("+ Closing") { add(RosaryBuilder.closing().map(DraftStep.init)) }
                            .buttonStyle(.secondaryCompact)
                    }
                    Button("+ Write your own") { writingNew = true }
                        .buttonStyle(.secondaryCompact)
                }
                .padding(.horizontal, Metrics.page)
            }
            .scrollIndicators(.hidden)

            Button { showPicker = true } label: {
                Label("Add prayers", systemImage: "plus")
            }
            .buttonStyle(.primary)
            .pageMargin()
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color.paper)
        .overlay(alignment: .top) { Rectangle().fill(Color.hairline).frame(height: 1) }
    }

    private var decadeMenu: some View {
        Menu {
            Button("Decade without mystery") { add(RosaryBuilder.decade().map(DraftStep.init)) }
            ForEach(MysterySet.allCases) { set in
                Menu(set.title) {
                    Button("All five decades") {
                        add((0..<5).flatMap { RosaryBuilder.decade(announcing: set.announcement($0)) }.map(DraftStep.init))
                    }
                    Divider()
                    ForEach(set.mysteries.indices, id: \.self) { i in
                        Button(set.mysteries[i].title) {
                            add(RosaryBuilder.decade(announcing: set.announcement(i)).map(DraftStep.init))
                        }
                    }
                }
            }
        } label: {
            Text("+ Decade")
        }
        .buttonStyle(.secondaryCompact)
    }

    // MARK: Context menu

    @ViewBuilder private func contextMenu(for step: DraftStep, at offset: Int) -> some View {
        Button { editingStep = step } label: { Label("Edit", systemImage: "pencil") }
        Button { duplicate(step) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
        if isRosary {
            Button { toggleBead(step) } label: {
                Label(step.isBead ? "Don't count on a bead" : "Count on a bead",
                      systemImage: step.isBead ? "circle" : "circle.fill")
            }
        }
        Divider()
        Button { move(step, to: 0) } label: { Label("Move to top", systemImage: "arrow.up.to.line") }
            .disabled(offset == 0)
        Button { move(step, to: draft.steps.count - 1) } label: { Label("Move to bottom", systemImage: "arrow.down.to.line") }
            .disabled(offset == draft.steps.count - 1)
        Divider()
        Button(role: .destructive) { delete(ids: [step.id]) } label: { Label("Delete", systemImage: "trash") }
    }

    // MARK: Mutations

    private func add(_ steps: [DraftStep]) {
        guard !steps.isEmpty else { return }
        withAnimation(.snappy) {
            draft.steps.append(contentsOf: steps)
            lastAddedID = steps.first?.id
        }
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation { lastAddedID = nil }
        }
    }

    private func duplicate(_ step: DraftStep) {
        guard let i = draft.steps.firstIndex(where: { $0.id == step.id }) else { return }
        withAnimation(.snappy) { draft.steps.insert(step.duplicated(), at: i + 1) }
    }

    private func toggleBead(_ step: DraftStep) {
        guard let i = draft.steps.firstIndex(where: { $0.id == step.id }) else { return }
        draft.steps[i].isBead.toggle()
    }

    private func move(_ step: DraftStep, to target: Int) {
        guard let i = draft.steps.firstIndex(where: { $0.id == step.id }) else { return }
        withAnimation(.snappy) {
            let s = draft.steps.remove(at: i)
            draft.steps.insert(s, at: min(target, draft.steps.count))
        }
    }

    private func delete(ids: [DraftStep.ID]) {
        let before = draft.steps
        let removed = before.filter { ids.contains($0.id) }
        guard !removed.isEmpty else { return }
        withAnimation(.snappy) { draft.steps.removeAll { ids.contains($0.id) } }
        let label = removed.count == 1 ? "Removed “\(removed[0].name)”" : "Removed \(removed.count) prayers"
        toast = ToastMessage(text: label, actionTitle: "Undo") {
            withAnimation(.snappy) { draft.steps = before }
        }
    }

    private func switchKind(to kind: DraftKind) {
        guard kind != draft.kind else { return }
        draft.kind = kind
        if kind == .rosary, draft.beadCount == 0 {
            // Sensible default: Our Fathers and Hail Marys go on the beads.
            for i in draft.steps.indices where ["Our Father", "Hail Mary"].contains(draft.steps[i].name) {
                draft.steps[i].isBead = true
            }
        }
    }
}

// MARK: - Row

private struct StepRow: View {
    let number: Int
    let step: DraftStep
    let showsBead: Bool
    let isNew: Bool

    var body: some View {
        HStack(spacing: 14) {
            Text("\(number)")
                .font(.serif(15, weight: .semibold, relativeTo: .subheadline))
                .monospacedDigit()
                .foregroundStyle(Color.inkSecondary)
                .frame(minWidth: 24, alignment: .trailing)

            VStack(alignment: .leading, spacing: 3) {
                Text(step.name.isEmpty ? "Untitled" : step.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                Text(step.text.firstLine)
                    .font(.footnote)
                    .foregroundStyle(Color.inkSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if showsBead {
                Circle()
                    .fill(step.isBead ? Color.ink : Color.clear)
                    .overlay(Circle().strokeBorder(step.isBead ? Color.ink : Color.inkTertiary, lineWidth: 1.2))
                    .frame(width: 12, height: 12)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 12)
        .background(isNew ? Color.mist : Color.clear)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(number), \(step.name)\(showsBead && step.isBead ? ", counted on a bead" : "")")
        .accessibilityHint("Double tap to edit")
    }
}
