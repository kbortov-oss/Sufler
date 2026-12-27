import SwiftUI

/// Focus ring: 2 px in the text colour with a 2 px gap.
private struct FocusRing: ViewModifier {
    let on: Bool
    @Environment(\.palette) private var p
    func body(content: Content) -> some View {
        content.overlay { Rectangle().strokeBorder(p.fg, lineWidth: 2).padding(-4).opacity(on ? 1 : 0) }
    }
}

extension View {
    func focusRing(_ on: Bool) -> some View { modifier(FocusRing(on: on)) }
}

/// Main button: filled with the text colour. Hover, pressed, focused and disabled states.
struct PrimaryStyle: ButtonStyle {
    @Environment(\.palette) private var p
    @Environment(\.isEnabled) private var enabled
    @Environment(\.isFocused) private var focused
    @State private var hover = false

    func makeBody(configuration: Configuration) -> some View {
        let fill = !enabled ? p.line : configuration.isPressed ? p.primaryPress : hover ? p.primaryHover : p.primaryBg
        let ink = !enabled ? p.fgMute : p.primaryFg
        return configuration.label
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
            .background(fill)
            .contentShape(Rectangle())
            .focusRing(focused)
            .animation(.easeOut(duration: 0.12), value: hover)
            .onHover { hover = $0 }
    }
}

/// Main button label: the word and its shortcut.
struct PrimaryLabel: View {
    let title: String
    var keys = ""
    var body: some View {
        HStack(spacing: 12) {
            Text(title).style(.button)
            if !keys.isEmpty { Text(keys).style(.label).opacity(0.6) }
        }
    }
}

/// A 28×28 icon button in the header.
struct IconButton: View {
    let glyph: Glyph
    let help: String
    let action: () -> Void
    var body: some View {
        Button(action: action) { Icon(glyph: glyph, color: .clear) }
            .buttonStyle(IconStyle(glyph: glyph))
            .help(help).accessibilityLabel(help)
    }
}

private struct IconStyle: ButtonStyle {
    let glyph: Glyph
    @Environment(\.palette) private var p
    @Environment(\.isEnabled) private var enabled
    @Environment(\.isFocused) private var focused
    @State private var hover = false

    func makeBody(configuration: Configuration) -> some View {
        let tint = !enabled ? p.fgMute.opacity(0.6) : hover || configuration.isPressed ? p.fg : p.fgSoft
        return Icon(glyph: glyph, color: tint)
            .frame(width: 28, height: 28)
            .background(p.fg.opacity(configuration.isPressed ? p.shade * 1.6 : hover ? p.shade : 0))
            .contentShape(Rectangle())
            .focusRing(focused)
            .onHover { hover = $0 }
    }
}

/// A list row (topic, group): fill on hover and press.
struct RowStyle: ButtonStyle {
    @Environment(\.palette) private var p
    @Environment(\.isFocused) private var focused
    @State private var hover = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(p.fg.opacity(configuration.isPressed ? p.shade * 1.4 : hover ? p.shade * 0.7 : 0))
            .contentShape(Rectangle())
            .focusRing(focused)
            .onHover { hover = $0 }
    }
}

/// Topic search: strong border, text-coloured when focused.
struct SearchField: View {
    @Binding var query: String
    var focus: FocusState<Bool>.Binding
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 8) {
            Icon(glyph: .search, color: p.fgMute)
            ZStack(alignment: .leading) {
                if query.isEmpty { Text(S.searchPlaceholder).style(.body).foregroundStyle(p.fgMute).allowsHitTesting(false) }
                TextField("", text: $query).textFieldStyle(.plain).style(.body).foregroundStyle(p.fg).focused(focus)
                    .accessibilityLabel(S.searchLabel)
            }
            Text("⌘K").style(.label).foregroundStyle(p.fgMute)
        }
        .padding(.horizontal, 10).frame(height: 36)
        .overlay { Rectangle().strokeBorder(focus.wrappedValue ? p.fg : p.lineStrong, lineWidth: focus.wrappedValue ? 1.5 : 1) }
        .contentShape(Rectangle())
        .onTapGesture { focus.wrappedValue = true }
    }
}

/// Small category caption (Exo 2, upper case).
struct Kicker: View {
    let text: String
    var tag = ""
    var color: Color? = nil
    @Environment(\.palette) private var p
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(text).style(.kicker).foregroundStyle(color ?? p.fgMute).frame(maxWidth: .infinity, alignment: .leading)
            if !tag.isEmpty { Text(tag).style(.label).foregroundStyle(p.fgMute) }
        }
    }
}
