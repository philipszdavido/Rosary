//
//  Components.swift
//  Rosary
//
//  Reusable building blocks for the editorial design language.
//

import SwiftUI

// MARK: - Buttons

/// Full-width solid ink button ("NEXT STEP").
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, weight: .semibold))
            .textCase(.uppercase)
            .tracking(1)
            .foregroundStyle(Color.paper)
            .frame(maxWidth: .infinity, minHeight: Metrics.buttonHeight)
            .background(
                RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous)
                    .fill(Color.ink.opacity(isEnabled ? 1 : 0.25))
            )
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Outlined ink button.
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(compact ? .footnote : .subheadline, weight: .semibold))
            .textCase(.uppercase)
            .tracking(0.8)
            .foregroundStyle(Color.ink.opacity(isEnabled ? 1 : 0.3))
            .padding(.horizontal, compact ? 12 : 16)
            .frame(minHeight: compact ? 36 : Metrics.buttonHeight)
            .frame(maxWidth: compact ? nil : .infinity)
            .background(
                RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous)
                    .strokeBorder(Color.ink.opacity(isEnabled ? 1 : 0.3), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
    static var secondaryCompact: SecondaryButtonStyle { SecondaryButtonStyle(compact: true) }
}

/// Black circle with a glyph (the "play" button in the design).
struct CircleIconButton: View {
    let systemImage: String
    var size: CGFloat = 44
    var filled = true
    var accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(filled ? Color.paper : Color.ink)
                .frame(width: size, height: size)
                .background {
                    if filled {
                        Circle().fill(Color.ink)
                    } else {
                        Circle().strokeBorder(Color.ink, lineWidth: 1)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Square checkbox

/// Black square checkbox from the design. Optionally shows a number (selection order).
struct SquareCheck: View {
    var isOn: Bool
    var number: Int? = nil
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(isOn ? Color.ink : Color.clear)
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .strokeBorder(isOn ? Color.ink : Color.inkTertiary, lineWidth: 1.2)
            if isOn {
                if let number {
                    Text("\(number)")
                        .font(.system(size: size * 0.45, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.paper)
                } else {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.42, weight: .medium))
                        .foregroundStyle(Color.paper)
                }
            }
        }
        .frame(width: size, height: size)
        .animation(.snappy(duration: 0.18), value: isOn)
        .accessibilityHidden(true)
    }
}

// MARK: - Header

/// Top bar used by full-screen readers: back · "STEP 1/12" · bookmark · menu.
struct ReaderHeader<MenuContent: View>: View {
    var title: String
    var isBookmarked: Bool
    var onBack: () -> Void
    var onBookmark: () -> Void
    @ViewBuilder var menu: () -> MenuContent

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .regular))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Back")

            Spacer(minLength: 0)

            Text(title)
                .font(.system(.footnote))
                .foregroundStyle(Color.inkSecondary)
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)

            Spacer(minLength: 0)

            Button(action: onBookmark) {
                Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 17, weight: .regular))
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel(isBookmarked ? "Remove from saved" : "Save prayer")
            .sensoryFeedback(.selection, trigger: isBookmarked)

            Menu {
                menu()
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 17, weight: .regular))
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Options")
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 8)
    }
}

// MARK: - Headings

/// Section heading: serif title with an optional trailing action.
struct SectionHeading<Trailing: View>: View {
    var title: String
    var kicker: String? = nil
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                if let kicker { Text(kicker).kickerStyle() }
                Text(title).font(.serif(24, relativeTo: .title2)).foregroundStyle(Color.ink)
            }
            Spacer()
            trailing()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

extension SectionHeading where Trailing == EmptyView {
    init(title: String, kicker: String? = nil) {
        self.init(title: title, kicker: kicker, trailing: { EmptyView() })
    }
}

// MARK: - Chips

struct Chip: View {
    var title: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(.footnote, weight: .medium))
                .foregroundStyle(isSelected ? Color.paper : Color.ink)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(
                    Capsule().fill(isSelected ? Color.ink : Color.clear)
                )
                .overlay(
                    Capsule().strokeBorder(isSelected ? Color.ink : Color.hairline, lineWidth: 1)
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Empty state

struct EditorialEmptyState<Actions: View>: View {
    var title: String
    var message: String
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(.serif(28, relativeTo: .title)).foregroundStyle(Color.ink)
            Text(message).font(.callout).foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            actions().padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Kind symbol

/// A small outlined square with a symbol that says what kind of prayer it is.
struct KindSymbol: View {
    let kind: DraftKind
    var size: CGFloat = 42

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.system(size: size * 0.4, weight: .regular))
            .foregroundStyle(Color.ink)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.mist))
            .accessibilityHidden(true)
    }
}

// MARK: - Toast

struct ToastMessage: Equatable, Identifiable {
    let id = UUID()
    var text: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    static func == (l: ToastMessage, r: ToastMessage) -> Bool { l.id == r.id }
}

/// A small ink capsule at the bottom of the screen with an optional action (e.g. UNDO).
struct ToastOverlay: ViewModifier {
    @Binding var toast: ToastMessage?

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let toast {
                HStack(spacing: 16) {
                    Text(toast.text)
                        .font(.subheadline)
                        .foregroundStyle(Color.paper)
                        .lineLimit(2)
                    if let title = toast.actionTitle {
                        Spacer(minLength: 0)
                        Button(title) {
                            toast.action?()
                            self.toast = nil
                        }
                        .font(.system(.subheadline, weight: .bold))
                        .textCase(.uppercase)
                        .foregroundStyle(Color.paper)
                    }
                }
                .padding(.horizontal, 18)
                .frame(minHeight: 48)
                .background(RoundedRectangle(cornerRadius: Metrics.corner, style: .continuous).fill(Color.ink))
                .padding(.horizontal, Metrics.page)
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: toast.id) {
                    try? await Task.sleep(for: .seconds(4))
                    if !Task.isCancelled { withAnimation(.snappy) { self.toast = nil } }
                }
            }
        }
        .animation(.snappy, value: toast)
    }
}

extension View {
    func toast(_ toast: Binding<ToastMessage?>) -> some View {
        modifier(ToastOverlay(toast: toast))
    }
}
