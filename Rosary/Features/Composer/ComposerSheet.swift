//
//  ComposerSheet.swift
//  Rosary
//
//  Create / edit flow for custom prayers. Presented as a sheet:
//    type picker (or template) → editor → save.
//  Guards against losing work: swipe-to-dismiss is blocked while there are
//  unsaved changes, and Cancel asks before discarding.
//

import SwiftUI
import SwiftData

enum ComposerStart: Identifiable {
    case new(DraftKind?)
    case template(DraftTemplate)
    case edit(PrayerDraft)

    var id: String {
        switch self {
        case .new(let k): return "new-\(k?.rawValue ?? "any")"
        case .template(let t): return "template-\(t.id)"
        case .edit(let d): return "edit-\(d.id)"
        }
    }
}

struct ComposerSheet: View {
    let start: ComposerStart
    var onSaved: (PrayerDraft) -> Void = { _ in }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var draft: PrayerDraft
    @State private var original: PrayerDraft?
    @State private var showEditor: Bool
    @State private var showProblems = false
    @State private var confirmDiscard = false
    @State private var saveError: String?
    @State private var saveTick = 0
    @State private var errorTick = 0

    init(start: ComposerStart, onSaved: @escaping (PrayerDraft) -> Void = { _ in }) {
        self.start = start
        self.onSaved = onSaved
        switch start {
        case .new(let kind):
            _draft = State(initialValue: PrayerDraft(kind: kind ?? .single))
            _showEditor = State(initialValue: kind != nil)
        case .template(let t):
            _draft = State(initialValue: t.make())
            _showEditor = State(initialValue: true)
        case .edit(let d):
            _draft = State(initialValue: d)
            _original = State(initialValue: d)
            _showEditor = State(initialValue: true)
        }
    }

    private var isDirty: Bool {
        if let original { return draft != original }
        if case .template = start { return true }
        return draft.hasContent
    }

    private var startsInEditor: Bool {
        if case .new(nil) = start { return false }
        return true
    }

    var body: some View {
        NavigationStack {
            Group {
                if startsInEditor {
                    editor
                } else {
                    KindPickerView { kind in
                        if draft.kind != kind {
                            let title = draft.title
                            draft = PrayerDraft(kind: kind, title: title)
                        }
                        showProblems = false
                        showEditor = true
                    } onTemplate: { t in
                        draft = t.make()
                        showEditor = true
                    }
                    .toolbar { cancelItem }
                    .navigationDestination(isPresented: $showEditor) { editor }
                }
            }
        }
        .tint(Color.ink)
        .interactiveDismissDisabled(isDirty)
        .confirmationDialog(
            draft.isExisting ? "Discard your changes?" : "Discard this prayer?",
            isPresented: $confirmDiscard,
            titleVisibility: .visible
        ) {
            Button(draft.isExisting ? "Discard changes" : "Discard prayer", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        } message: {
            Text("Anything you haven't saved will be lost.")
        }
        .alert("Couldn't save", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
        .sensoryFeedback(.success, trigger: saveTick)
        .sensoryFeedback(.error, trigger: errorTick)
    }

    @ViewBuilder private var editor: some View {
        Group {
            if draft.kind == .single {
                SingleEditor(draft: $draft, showProblems: showProblems)
            } else {
                SequenceEditor(draft: $draft, showProblems: showProblems)
            }
        }
        .navigationBarBackButtonHidden(startsInEditor)
        .toolbar {
            if startsInEditor { cancelItem }
            ToolbarItem(placement: .confirmationAction) {
                Button(draft.isExisting ? "Save" : "Create") { save() }
                    .fontWeight(.semibold)
                    .disabled(!draft.hasContent)
            }
        }
    }

    private var cancelItem: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") {
                if isDirty { confirmDiscard = true } else { dismiss() }
            }
        }
    }

    private func save() {
        guard draft.isValid else {
            withAnimation(.snappy) { showProblems = true }
            errorTick += 1
            return
        }
        do {
            try PrayerStore.save(draft, in: context)
            saveTick += 1
            onSaved(draft)
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }
}

/// Inline validation hint.
struct ProblemHint: View {
    let text: String
    var body: some View {
        Label(text, systemImage: "exclamationmark.circle.fill")
            .font(.footnote.weight(.medium))
            .foregroundStyle(Color.red)
            .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

// MARK: - Kind picker

struct KindPickerView: View {
    var onPick: (DraftKind) -> Void
    var onTemplate: (DraftTemplate) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("New prayer").kickerStyle()
                Text("What would you like to create?")
                    .font(.serif(32, relativeTo: .largeTitle))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)

                VStack(spacing: 14) {
                    KindCard(kind: .single, art: .dots,
                             blurb: "Write your own words: an intention, a family blessing, a novena prayer.") { onPick(.single) }
                    KindCard(kind: .series, art: .hatch,
                             blurb: "Chain prayers into a routine you can pray from start to finish.") { onPick(.series) }
                    KindCard(kind: .rosary, art: .cloud,
                             blurb: "Count prayers on beads: decades, chaplets, or a rosary with your own closing.") { onPick(.rosary) }
                }
                .padding(.top, 28)

                SectionHeading(title: "Start from a template", kicker: "Or")
                    .padding(.top, 40)

                VStack(spacing: 0) {
                    ForEach(DraftTemplate.all) { t in
                        Button { onTemplate(t) } label: {
                            HStack(alignment: .top, spacing: 14) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(t.title).font(.serif(19, relativeTo: .headline)).foregroundStyle(Color.ink)
                                    Text(t.summary).font(.subheadline).foregroundStyle(Color.inkSecondary)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.right").font(.footnote.weight(.semibold))
                                    .foregroundStyle(Color.ink).padding(.top, 4)
                            }
                            .padding(.vertical, 16)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Rectangle().fill(Color.hairline).frame(height: 1)
                    }
                }
                .padding(.top, 8)
            }
            .pageMargin()
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(Color.paper)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct KindCard: View {
    let kind: DraftKind
    let art: ArtStyle
    let blurb: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                EditorialArt(style: art)
                    .frame(width: 84, height: 84)
                    .background(Color.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                VStack(alignment: .leading, spacing: 6) {
                    Text(kind.title).font(.serif(21, relativeTo: .title3)).foregroundStyle(Color.ink)
                    Text(blurb).font(.footnote).foregroundStyle(Color.inkSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous)
                    .strokeBorder(Color.hairline, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
    }
}

struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
