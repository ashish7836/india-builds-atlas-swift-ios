import SwiftUI
import UIKit

// MARK: - detail sheet

struct DetailSheet: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c
    @Environment(\.atlasIsDark) private var dark

    let project: Project
    let onOpen: (Project) -> Void
    let onDismiss: () -> Void

    var body: some View {
        let sector = store.atlas?.sectorMap[project.sector]
        let accent = sector?.color ?? project.status.color
        let nearby = store.nearby(project)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // gradient header
                VStack(alignment: .leading, spacing: 0) {
                    Text((sector?.label ?? "").uppercased())
                        .font(AtlasFont.labelSmall())
                        .tracking(1.4)
                        .foregroundColor(accent)
                    Text(project.name)
                        .font(AtlasFont.headlineMedium())
                        .foregroundColor(c.onBackground)
                        .padding(.top, 6)
                    if !project.state.isEmpty {
                        Text(project.state)
                            .font(AtlasFont.bodyMedium())
                            .foregroundColor(c.onSurfaceVariant)
                            .padding(.top, 4)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            StatusPill(status: project.status)
                            ForEach(project.tags.compactMap { kindLabels[$0] }, id: \.self) { tag in
                                Pill(text: tag, color: c.primary)
                            }
                        }
                    }
                    .padding(.top, 12)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)
                .background(
                    LinearGradient(colors: [accent.opacity(0.34), .clear],
                                   startPoint: .top, endPoint: .bottom)
                )

                VStack(alignment: .leading, spacing: 0) {
                    MiniMap(project: project, accent: accent)

                    Text(project.description)
                        .font(AtlasFont.bodyLarge())
                        .foregroundColor(c.onBackground)
                        .padding(.top, 18)

                    if !project.facts.isEmpty {
                        Text("Key facts")
                            .font(AtlasFont.titleMedium())
                            .foregroundColor(c.onBackground)
                            .padding(.top, 22)
                            .padding(.bottom, 8)

                        ForEach(Array(project.facts.enumerated()), id: \.offset) { i, fact in
                            GlassCard(radius: 22) {
                                HStack(alignment: .top, spacing: 12) {
                                    Circle().fill(accent).frame(width: 7, height: 7).padding(.top, 7)
                                    Text(fact)
                                        .font(AtlasFont.bodyMedium())
                                        .foregroundColor(c.onSurface)
                                    Spacer(minLength: 0)
                                }
                                .padding(14)
                            }
                            .padding(.bottom, 8)
                            .entrance(i + 1)
                        }
                    }

                    HStack(spacing: 10) {
                        if let la = project.lat, let lo = project.lon {
                            Button {
                                openInMaps(lat: la, lon: lo, name: project.name)
                            } label: {
                                Text("Open in Maps")
                                    .font(AtlasFont.labelLarge())
                                    .foregroundColor(c.onPrimary)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 11)
                                    .background(c.primary, in: Capsule())
                            }
                            .buttonStyle(BounceButtonStyle())
                        }
                        ShareLink(item: "\(project.name) (\(project.status.label))\n\(project.state)\n\n\(project.description)") {
                            Text("Share")
                                .font(AtlasFont.labelLarge())
                                .foregroundColor(c.onBackground)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 11)
                                .overlay(Capsule().stroke(c.outline, lineWidth: 1))
                        }
                        .buttonStyle(BounceButtonStyle())
                    }
                    .padding(.top, 16)
                }
                .padding(.horizontal, 20)

                if !nearby.isEmpty {
                    Text("Nearby projects")
                        .font(AtlasFont.titleMedium())
                        .foregroundColor(c.onBackground)
                        .padding(.leading, 20)
                        .padding(.top, 26)
                        .padding(.bottom, 10)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(nearby) { p in
                                ProjectCard(store: store, project: p, onOpen: onOpen)
                                    .frame(width: 280)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }

                Spacer(minLength: 36)
            }
        }
        .background(c.background.ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }

    private func openInMaps(lat: Double, lon: Double, name: String) {
        let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "http://maps.apple.com/?ll=\(lat),\(lon)&q=\(encoded)") {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - mini map

struct MiniMap: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasIsDark) private var dark

    let project: Project
    let accent: Color

    @State private var pulse: CGFloat = 0

    var body: some View {
        let sea = dark ? Color(hex: 0x0A1018) : Color(hex: 0xD6E8F3)
        let landColor = dark ? Color(hex: 0x1F2836) : Color(hex: 0xFCFBF7)
        let edge = dark ? Color(hex: 0x3A475A) : Color(hex: 0xB9BFB5)

        Canvas { ctx, size in
            let s = min(size.width / CGFloat(Geo.worldW), size.height / CGFloat(Geo.worldH)) * 0.96
            let ox = (size.width - CGFloat(Geo.worldW) * s) / 2
            let oy = (size.height - CGFloat(Geo.worldH) * s) / 2

            var land = Path()
            for state in store.geo {
                for ring in state.rings {
                    var i = 0
                    var first = true
                    while i + 1 < ring.count {
                        let x = ox + CGFloat(Geo.worldX(Double(ring[i]))) * s
                        let y = oy + CGFloat(Geo.worldY(Double(ring[i + 1]))) * s
                        if first { land.move(to: CGPoint(x: x, y: y)); first = false }
                        else { land.addLine(to: CGPoint(x: x, y: y)) }
                        i += 2
                    }
                    land.closeSubpath()
                }
            }
            ctx.fill(land, with: .color(landColor))
            ctx.stroke(land, with: .color(edge), lineWidth: 0.9)

            if let route = project.path {
                var path = Path()
                for (i, point) in route.enumerated() {
                    let x = ox + CGFloat(Geo.worldX(point.x)) * s
                    let y = oy + CGFloat(Geo.worldY(point.y)) * s
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                ctx.stroke(path, with: .color(accent),
                           style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            }

            if let la = project.lat, let lo = project.lon {
                let x = ox + CGFloat(Geo.worldX(lo)) * s
                let y = oy + CGFloat(Geo.worldY(la)) * s
                let outer = 8 + 26 * pulse
                ctx.fill(Path(ellipseIn: CGRect(x: x - outer, y: y - outer, width: outer * 2, height: outer * 2)),
                         with: .color(accent.opacity(Double(1 - pulse) * 0.45)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 11, y: y - 11, width: 22, height: 22)),
                         with: .color(accent.opacity(0.35)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 5.5, y: y - 5.5, width: 11, height: 11)),
                         with: .color(.white))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 3.8, y: y - 3.8, width: 7.6, height: 7.6)),
                         with: .color(accent))
            }
        }
        .frame(height: 190)
        .background(sea)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onAppear {
            withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) { pulse = 1 }
        }
    }
}

// MARK: - filter sheet

struct FilterSheet: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c

    let onDismiss: () -> Void
    @State private var placeQuery = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    title("Status")
                    flow {
                        ForEach(ProjectStatus.allCases, id: \.self) { s in
                            FilterPill(label: s.label, selected: store.statuses.contains(s), color: s.color) {
                                store.toggleStatus(s)
                            }
                        }
                    }

                    if let kinds = store.atlas?.kinds, !kinds.isEmpty {
                        title("Type")
                        flow {
                            ForEach(kinds, id: \.self) { k in
                                FilterPill(label: kindLabels[k] ?? k, selected: store.kinds.contains(k)) {
                                    store.toggleKind(k)
                                }
                            }
                        }
                    }

                    title("Near a place")
                    if let area = store.area {
                        HStack {
                            Pill(text: "\(area.name), \(area.state)", color: c.primary)
                            Button("Remove") { store.area = nil }
                                .font(AtlasFont.labelLarge())
                                .foregroundColor(c.primary)
                        }
                        flow {
                            ForEach([25, 50, 75, 150, 300], id: \.self) { r in
                                FilterPill(label: "\(r) km", selected: store.radiusKm == r) {
                                    store.radiusKm = r
                                }
                            }
                        }
                    } else {
                        TextField("Search a city or district", text: $placeQuery)
                            .font(AtlasFont.bodyMedium())
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(c.surface, in: Capsule())
                            .overlay(Capsule().stroke(c.outline, lineWidth: 1))

                        ForEach(suggestions) { place in
                            Button {
                                store.area = place
                                placeQuery = ""
                            } label: {
                                Text("\(place.name)  ·  \(place.state)")
                                    .font(AtlasFont.bodyMedium())
                                    .foregroundColor(c.onBackground)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 8)
                            }
                        }
                    }

                    title("State or region")
                    flow {
                        ForEach(store.atlas?.states ?? [], id: \.self) { s in
                            FilterPill(label: s, selected: store.states.contains(s)) {
                                store.toggleState(s)
                            }
                        }
                    }

                    if let sectors = store.atlas?.sectors {
                        ForEach(Array(Dictionary(grouping: sectors, by: \.group).keys.sorted()), id: \.self) { group in
                            title(group)
                            flow {
                                ForEach(sectors.filter { $0.group == group }) { s in
                                    FilterPill(label: s.label, selected: store.sectors.contains(s.key),
                                               color: s.color) {
                                        store.toggleSector(s.key)
                                    }
                                }
                            }
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
            }
            .background(c.background.ignoresSafeArea())
            .navigationTitle("\(fmt(store.filtered.count)) results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear all") { store.clearFilters() }
                        .foregroundColor(c.primary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { onDismiss() }
                        .foregroundColor(c.primary)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var suggestions: [Place] {
        guard placeQuery.count >= 2 else { return [] }
        return store.places
            .filter { $0.name.localizedCaseInsensitiveContains(placeQuery) }
            .prefix(6)
            .map { $0 }
    }

    private func title(_ text: String) -> some View {
        Text(text.uppercased())
            .font(AtlasFont.labelSmall())
            .foregroundColor(c.onSurfaceVariant)
            .padding(.top, 20)
            .padding(.bottom, 8)
    }

    private func flow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        FlowLayout(spacing: 8) { content() }
    }
}

/// Simple wrapping row — the Compose FlowRow.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth == .infinity ? x : maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
