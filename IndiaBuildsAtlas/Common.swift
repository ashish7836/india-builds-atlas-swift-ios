import SwiftUI

// MARK: - formatting

func fmt(_ n: Int) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.groupingSeparator = ","
    f.locale = Locale(identifier: "en_US_POSIX")
    return f.string(from: NSNumber(value: n)) ?? "\(n)"
}

// MARK: - animation helpers

/// Fade + rise on first appearance, staggered by index — the Compose `entrance()` modifier.
struct Entrance: ViewModifier {
    let index: Int
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 34)
            .onAppear {
                let delay = (index in 1...9) ? Double(index) * 0.055 : 0
                withAnimation(.easeOut(duration: 0.52).delay(delay)) { shown = true }
            }
    }
}

extension View {
    func entrance(_ index: Int = 0) -> some View { modifier(Entrance(index: index)) }
}

/// Springy press feedback — the Compose `bounceClick()` modifier.
struct BounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

/// Counts up to a target once — the Compose `rememberCountUp`.
struct CountUpText: View {
    let target: Int
    var millis: Int = 1300
    var font: Font = AtlasFont.headlineMedium()
    var color: Color? = nil

    @State private var value: Double = 0

    var body: some View {
        Text(fmt(Int(value.rounded())))
            .font(font)
            .foregroundColor(color)
            .onAppear {
                value = 0
                withAnimation(.easeOut(duration: Double(millis) / 1000)) { value = Double(target) }
            }
            .onChange(of: target) { newValue in
                withAnimation(.easeOut(duration: 0.4)) { value = Double(newValue) }
            }
    }
}

/// Animated 0 → target bar fraction — the Compose `rememberGrow`.
struct GrowBar: View {
    let fraction: Double
    var delayMs: Int = 0
    var height: CGFloat = 4
    var color: Color
    var track: Color

    @State private var shown: Double = 0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(color)
                    .frame(width: max(geo.size.width * shown, 2))
            }
        }
        .frame(height: height)
        .onAppear {
            withAnimation(.easeOut(duration: 0.9).delay(Double(delayMs) / 1000)) {
                shown = min(max(fraction, 0.04), 1)
            }
        }
    }
}

// MARK: - building blocks

struct Dot: View {
    let color: Color
    var size: CGFloat = 10

    var body: some View {
        Circle().fill(color).frame(width: size, height: size)
    }
}

struct Pill: View {
    let text: String
    let color: Color
    @Environment(\.atlasColors) private var c

    var body: some View {
        HStack(spacing: 6) {
            Dot(color: color, size: 7)
            Text(text)
                .font(AtlasFont.labelSmall())
                .foregroundColor(c.onSurface)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(color.opacity(0.16), in: Capsule())
    }
}

struct StatusPill: View {
    let status: ProjectStatus
    var body: some View { Pill(text: status.label, color: status.color) }
}

/// Soft rounded card: hairline border in dark, gentle shadow in light.
struct GlassCard<Content: View>: View {
    var radius: CGFloat = 26
    var action: (() -> Void)?
    @ViewBuilder var content: () -> Content

    @Environment(\.atlasColors) private var c
    @Environment(\.atlasIsDark) private var dark

    var body: some View {
        let card = content()
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(dark ? c.surface.opacity(0.94) : c.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(dark ? c.outline.opacity(0.55) : Color(hex: 0x1B2433, alpha: 0.06), lineWidth: 1)
            )
            .shadow(color: .black.opacity(dark ? 0 : 0.10), radius: dark ? 0 : 6, x: 0, y: 3)

        if let action {
            Button(action: action) { card }.buttonStyle(BounceButtonStyle())
        } else {
            card
        }
    }
}

/// Selectable pill used for filters and tabs; colours animate on selection.
struct FilterPill: View {
    let label: String
    let selected: Bool
    var color: Color? = nil
    let action: () -> Void

    @Environment(\.atlasColors) private var c

    var body: some View {
        let accent = color ?? c.primary
        Button(action: action) {
            HStack(spacing: 7) {
                if let color { Dot(color: color, size: 8) }
                Text(label)
                    .font(AtlasFont.labelLarge())
                    .foregroundColor(selected ? c.onSurface : c.onSurfaceVariant)
                    .lineLimit(1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(selected ? accent.opacity(0.22) : c.surface.opacity(0.92))
            )
            .overlay(
                Capsule().stroke(selected ? accent : c.outline.opacity(0.7), lineWidth: 1)
            )
        }
        .buttonStyle(BounceButtonStyle())
        .animation(.easeInOut(duration: 0.22), value: selected)
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    @Environment(\.atlasColors) private var c

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [c.primary, Color(hex: 0xEC4899)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 4, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AtlasFont.titleLarge()).foregroundColor(c.onBackground)
                if let subtitle {
                    Text(subtitle).font(AtlasFont.bodySmall()).foregroundColor(c.onSurfaceVariant)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

/// Status donut with animated arcs.
struct Donut<Center: View>: View {
    let parts: [(Float, Color)]
    var stroke: CGFloat = 16
    @ViewBuilder var center: () -> Center

    @State private var progress: Double = 0

    var body: some View {
        ZStack {
            Canvas { ctx, size in
                let total = max(parts.reduce(0) { $0 + Double($1.0) }, 1)
                var start = -90.0
                for (value, color) in parts {
                    let sweep = 360 * Double(value) / total
                    let drawn = max(sweep - 3, 0.5) * progress
                    if sweep > 0 {
                        var path = Path()
                        path.addArc(center: CGPoint(x: size.width / 2, y: size.height / 2),
                                    radius: (min(size.width, size.height) - stroke) / 2,
                                    startAngle: .degrees(start),
                                    endAngle: .degrees(start + drawn),
                                    clockwise: false)
                        ctx.stroke(path, with: .color(color),
                                   style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                    }
                    start += sweep
                }
            }
            center()
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.3)) { progress = 1 }
        }
    }
}

struct EmptyNote: View {
    let text: String
    @Environment(\.atlasColors) private var c

    var body: some View {
        Text(text)
            .font(AtlasFont.bodyMedium())
            .foregroundColor(c.onSurfaceVariant)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
    }
}

/// The project card used in every list.
struct ProjectCard: View {
    @ObservedObject var store: AtlasStore
    let project: Project
    var index: Int = 0
    let onOpen: (Project) -> Void

    @Environment(\.atlasColors) private var c

    var body: some View {
        let sector = store.atlas?.sectorMap[project.sector]
        let accent = sector?.color ?? project.status.color

        GlassCard(action: { onOpen(project) }) {
            HStack(alignment: .top, spacing: 14) {
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(accent.opacity(0.16))
                        .frame(width: 46, height: 46)
                    Text(String((sector?.label ?? project.name).prefix(1)).uppercased())
                        .font(AtlasFont.titleLarge())
                        .foregroundColor(accent)
                        .frame(width: 46, height: 46)
                    Circle()
                        .fill(project.status.color)
                        .frame(width: 10, height: 10)
                        .padding(4)
                }

                VStack(alignment: .leading, spacing: 0) {
                    Text([sector?.label, project.state.isEmpty ? nil : project.state]
                        .compactMap { $0 }.joined(separator: "  ·  ").uppercased())
                        .font(AtlasFont.labelSmall())
                        .foregroundColor(accent)
                        .lineLimit(1)

                    Text(project.name)
                        .font(AtlasFont.titleMedium())
                        .foregroundColor(c.onSurface)
                        .lineLimit(2)
                        .padding(.top, 3)

                    Text(project.description)
                        .font(AtlasFont.bodySmall())
                        .foregroundColor(c.onSurfaceVariant)
                        .lineLimit(2)
                        .padding(.top, 4)

                    HStack(spacing: 6) {
                        StatusPill(status: project.status)
                        ForEach(project.tags.compactMap { kindLabels[$0] }.prefix(2), id: \.self) { tag in
                            Text(tag)
                                .font(AtlasFont.labelSmall())
                                .foregroundColor(c.onSurfaceVariant)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(c.surfaceVariant, in: Capsule())
                        }
                    }
                    .padding(.top, 10)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
        }
        .entrance(index)
    }
}
