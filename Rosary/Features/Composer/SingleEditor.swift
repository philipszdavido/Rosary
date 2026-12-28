//
//  SingleEditor.swift
//  Rosary
//
//  Distraction-free writing surface for a single prayer.
//

import SwiftUI

struct SingleEditor: View {
    @Binding var draft: PrayerDraft
    var showProblems: Bool

    private enum Field { case title, body }
    @FocusState private var focus: Field?
    @State private var preview: IdentifiedSession?

    private var words: Int { draft.text.wordCount }
    /// ~130 words per minute when prayed aloud.
    private var minutes: Int { max(1, Int((Double(words) / 130).rounded(.up))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text(draft.isExisting ? "Edit prayer" : "Single prayer").kickerStyle()
                TextField("Untitled prayer", text: $draft.title, axis: .vertical)
                    .font(.serif(30, relativeTo: .largeTitle))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1...3)
                    .focused($focus, equals: .title)
                    .submitLabel(.next)
                    .onChange(of: draft.title) { _, new in
                        // Return in a vertical field inserts a newline: treat it as "next".
                        if new.contains("\n") {
                            draft.title = new.replacingOccurrences(of: "\n", with: "")
                            focus = .body
                        }
                    }
                    .accessibilityLabel("Prayer title")
                if showProblems, draft.trimmedTitle.isEmpty {
                    ProblemHint(text: "Give your prayer a title")
                }
            }
            .pageMargin()
            .padding(.top, 8)
            .padding(.bottom, 16)

            Rectangle().fill(Color.hairline).frame(height: 1).pageMargin()

            ZStack(alignment: .topLeading) {
                if draft.text.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Begin your prayer…")
                            .font(.system(size: 18))
                            .foregroundStyle(Color.inkTertiary)
                        Text("Write it the way you'd say it aloud. It will be read back to you, word by word.")
                            .font(.footnote)
                            .foregroundStyle(Color.inkTertiary)
                    }
                    .padding(.top, 8)
                    .padding(.horizontal, 5)
                    .allowsHitTesting(false)
                }
                TextEditor(text: $draft.text)
                    .font(.system(size: 18))
                    .lineSpacing(6)
                    .foregroundStyle(Color.ink)
                    .scrollContentBackground(.hidden)
                    .focused($focus, equals: .body)
                    .accessibilityLabel("Prayer text")
            }
            .padding(.horizontal, Metrics.page - 5)
            .padding(.top, 12)

            if showProblems, draft.trimmedText.isEmpty {
                ProblemHint(text: "Write the words of your prayer").pageMargin().padding(.bottom, 8)
            }
        }
        .background(Color.paper)
        .inlineNavigationTitle()
        .safeAreaInset(edge: .bottom) { footer }
        .toolbar {
            #if os(iOS)
            ToolbarItemGroup(placement: .keyboard) {
                if focus == .body {
                    Button("+ Amen") { append("Amen.") }
                    Button("+ Glory Be") { append(PrayerText.gloryBe) }
                }
                Spacer()
                Button("Done") { focus = nil }.fontWeight(.semibold)
            }
            #else
            ToolbarItemGroup(placement: .secondaryAction) {
                Button("Insert Amen") { append("Amen.") }
                Button("Insert Glory Be") { append(PrayerText.gloryBe) }
            }
            #endif
        }
        .onAppear {
            if draft.trimmedTitle.isEmpty { focus = .title }
        }
        .readerCover(item: $preview) { item in
            ReaderView(session: item.session)
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text(words == 0 ? "No words yet" : "\(words) \(words == 1 ? "word" : "words") · about \(minutes) min")
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(Color.inkSecondary)
                .contentTransition(.numericText())
            Spacer()
            Button {
                focus = nil
                preview = IdentifiedSession(session: ReaderSession(
                    title: draft.trimmedTitle.isEmpty ? "Untitled prayer" : draft.trimmedTitle,
                    kicker: "Preview", steps: draft.playableSteps, favoriteKey: "preview"))
            } label: {
                Label("Preview", systemImage: "play.fill")
            }
            .buttonStyle(.secondaryCompact)
            .disabled(draft.trimmedText.isEmpty)
        }
        .pageMargin()
        .padding(.vertical, 10)
        .background(Color.paper)
        .overlay(alignment: .top) { Rectangle().fill(Color.hairline).frame(height: 1) }
    }

    private func append(_ text: String) {
        let trimmed = draft.text.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.text = trimmed.isEmpty ? text : trimmed + "\n" + text
    }
}

/// Wraps a session for `fullScreenCover(item:)`.
struct IdentifiedSession: Identifiable {
    let id = UUID()
    let session: ReaderSession
}
