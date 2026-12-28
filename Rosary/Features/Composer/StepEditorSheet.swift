//
//  StepEditorSheet.swift
//  Rosary
//
//  Edit one step of a series/rosary (or write a new one).
//  Edits a local copy; nothing changes until "Done".
//

import SwiftUI

struct StepEditorSheet: View {
    let isRosary: Bool
    let isNew: Bool
    var onSave: (DraftStep) -> Void
    var onDelete: (() -> Void)? = nil

    @State private var step: DraftStep
    @State private var showProblems = false
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss
    private enum Field { case name, text }
    @FocusState private var focus: Field?

    init(step: DraftStep, isRosary: Bool, isNew: Bool,
         onSave: @escaping (DraftStep) -> Void, onDelete: (() -> Void)? = nil) {
        _step = State(initialValue: step)
        self.isRosary = isRosary
        self.isNew = isNew
        self.onSave = onSave
        self.onDelete = onDelete
    }

    private var nameMissing: Bool { step.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var textMissing: Bool { step.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Title").kickerStyle()
                        TextField("e.g. Prayer for my family", text: $step.name)
                            .font(.serif(24, relativeTo: .title2))
                            .focused($focus, equals: .name)
                            .submitLabel(.next)
                            .onSubmit { focus = .text }
                        Rectangle().fill(Color.hairline).frame(height: 1)
                        if showProblems, nameMissing { ProblemHint(text: "Add a title") }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Words").kickerStyle()
                        ZStack(alignment: .topLeading) {
                            if step.text.isEmpty {
                                Text("What should be prayed at this step?")
                                    .foregroundStyle(Color.inkTertiary)
                                    .padding(.top, 8).padding(.leading, 5)
                                    .allowsHitTesting(false)
                            }
                            TextEditor(text: $step.text)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 200)
                                .focused($focus, equals: .text)
                        }
                        .font(.system(size: 17))
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: Metrics.corner).fill(Color.mist))
                        if showProblems, textMissing { ProblemHint(text: "Add the words to pray") }
                    }

                    if isRosary {
                        Toggle(isOn: $step.isBead) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Count on a bead").font(.body.weight(.medium))
                                Text("Shows on the bead strip while praying.")
                                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                        }
                        .tint(Color.ink)
                    }

                    if !isNew, onDelete != nil {
                        Button("Delete this step", role: .destructive) { confirmDelete = true }
                            .font(.body.weight(.medium))
                            .padding(.top, 8)
                    }
                }
                .pageMargin()
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.paper)
            .navigationTitle(isNew ? "New step" : "Edit step")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "Add" : "Done") { commit() }.fontWeight(.semibold)
                }
            }
            .confirmationDialog("Delete this step?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { onDelete?(); dismiss() }
            }
            .onAppear { if isNew { focus = .name } }
        }
        .tint(Color.ink)
        .presentationDetents([.large])
        .macSheetFrame(width: 520, height: 620)
    }

    private func commit() {
        guard !nameMissing, !textMissing else {
            withAnimation(.snappy) { showProblems = true }
            return
        }
        var s = step
        s.name = s.name.trimmingCharacters(in: .whitespacesAndNewlines)
        s.text = s.text.trimmingCharacters(in: .whitespacesAndNewlines)
        onSave(s)
        dismiss()
    }
}
