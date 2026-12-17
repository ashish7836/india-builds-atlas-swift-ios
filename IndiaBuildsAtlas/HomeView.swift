import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c

    let onSector: (String) -> Void
    let onStatus: (ProjectStatus) -> Void
    let onTile: (String) -> Void
    let onSearch: () -> Void
    let onOpen: (Project) -> Void

    @State private var drift: CGFloat = 0

    var body: some View {
        let atlas = store.atlas
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let atlas {
                    hero(atlas)
                    searchRow(atlas)
                    highlightStats(atlas)
                    donutCard(atlas)
                    collectionsRail(atlas)
                    underConstruction(atlas)
                    sectorsSection(atlas)
                    statesSection(atlas)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { drift = 1 }
        }
    }

    // MARK: hero

    private func hero(_ atlas: Atlas) -> some View {
        let statusCounts = Dictionary(grouping: atlas.items, by: \.status).mapValues(\.count)
        return VStack(alignment: .leading, spacing: 0) {
            Text("INDIA BUILDS ATLAS")
                .font(AtlasFont.labelSmall())
                .tracking(2.5)
                .foregroundColor(.white.opacity(0.72))

            CountUpText(target: atlas.items.count, millis: 1500,
                        font: AtlasFont.displayLarge(), color: .white)
                .padding(.top, 6)

            Text("projects, corridors and deals tracked across India")
                .font(AtlasFont.bodyMedium())
                .foregroundColor(.white.opacity(0.8))

            HStack(alignment: .top) {
                ForEach([ProjectStatus.op, .uc, .prop], id: \.self) { s in
                    Button { onStatus(s) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            CountUpText(target: statusCounts[s] ?? 0,
                                        font: AtlasFont.headlineSmall(), color: .white)
                            HStack(spacing: 5) {
                                Dot(color: s.color, size: 7)
                                Text(s.label.components(separatedBy: " /").first ?? s.label)
                                    .font(AtlasFont.labelSmall())
                                    .foregroundColor(.white.opacity(0.78))
                            }
                        }
                    }
                    .buttonStyle(BounceButtonStyle())
                    if s != .prop { Spacer() }
                }
            }
            .padding(.top, 20)

            HStack(spacing: 0) {
                Rectangle().fill(Color(hex: 0xFF9933)).frame(height: 3)
                Rectangle().fill(Color.white).frame(height: 3)
                Rectangle().fill(Color(hex: 0x138808)).frame(height: 3)
            }
            .clipShape(Capsule())
            .padding(.top, 20)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: [Color(hex: 0x0F1A3D), Color(hex: 0x3A1E6B),
                             Color(hex: 0x8A3045), Color(hex: 0xB4591F)],
                    startPoint: .topLeading,
                    endPoint: UnitPoint(x: 0.25 + 0.55 * drift, y: 1.0 - 0.3 * drift)
                )
                GeometryReader { geo in
                    ZStack {
                        Circle().fill(Color.white.opacity(0.07))
                            .frame(width: geo.size.width * 0.45)
                            .position(x: geo.size.width * 0.95, y: geo.size.height * 0.05)
                        Circle().fill(Color.white.opacity(0.05))
                            .frame(width: geo.size.width * 0.3)
                            .position(x: geo.size.width * 0.1, y: geo.size.height * 1.05)
                    }
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .entrance(0)
    }

    // MARK: search

    private func searchRow(_ atlas: Atlas) -> some View {
        GlassCard(radius: 50, action: onSearch) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(AtlasFont.titleLarge())
                    .foregroundColor(c.primary)
                Text("Search \(fmt(atlas.items.count)) projects, cities, sectors…")
                    .font(AtlasFont.bodyMedium())
                    .foregroundColor(c.onSurfaceVariant)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .entrance(1)
    }

    // MARK: stat tiles

    private func highlightStats(_ atlas: Atlas) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                StatTile(value: atlas.items.filter { $0.path != nil }.count,
                         label: "Route corridors", color: Color(hex: 0x3B82F6))
                StatTile(value: atlas.items.filter { $0.col.contains("startups") }.count,
                         label: "Startups", color: Color(hex: 0xF59E0B)) { onTile("col:startups") }
                StatTile(value: atlas.items.filter { $0.col.contains("defence") }.count,
                         label: "Defence entries", color: Color(hex: 0xEF4444)) { onTile("col:defence") }
                StatTile(value: atlas.items.filter { $0.col.contains("labs") }.count,
                         label: "Government labs", color: Color(hex: 0x14B8A6)) { onTile("col:labs") }
                StatTile(value: atlas.partners.count,
                         label: "Global deals", color: Color(hex: 0xEC4899)) { onTile("partners") }
                StatTile(value: atlas.programmes.count,
                         label: "Programmes", color: Color(hex: 0x94A3B8)) { onTile("programmes") }
                StatTile(value: store.places.count,
                         label: "Places in search", color: Color(hex: 0x84CC16))
            }
            .padding(.vertical, 8)
        }
        .entrance(2)
    }

    // MARK: donut

    private func donutCard(_ atlas: Atlas) -> some View {
        let counts = Dictionary(grouping: atlas.items, by: \.status).mapValues(\.count)
        return GlassCard {
            HStack(spacing: 18) {
                Donut(parts: ProjectStatus.allCases.map { (Float(counts[$0] ?? 0), $0.color) },
                      stroke: 15) {
                    VStack(spacing: 2) {
                        Text(fmt(atlas.items.count))
                            .font(AtlasFont.titleLarge())
                            .foregroundColor(c.onSurface)
                        Text("total")
                            .font(AtlasFont.labelSmall())
                            .foregroundColor(c.onSurfaceVariant)
                    }
                }
                .frame(width: 136, height: 136)

                VStack(spacing: 0) {
                    ForEach(ProjectStatus.allCases, id: \.self) { s in
                        Button { onStatus(s) } label: {
                            HStack(spacing: 10) {
                                Dot(color: s.color, size: 10)
                                Text(s.label)
                                    .font(AtlasFont.bodySmall())
                                    .foregroundColor(c.onSurface)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                Text(fmt(counts[s] ?? 0))
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(c.onSurface)
                            }
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(BounceButtonStyle())
                    }
                }
            }
            .padding(20)
        }
        .entrance(3)
    }

    // MARK: collections

    private func collectionsRail(_ atlas: Atlas) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Explore collections",
                          subtitle: "Curated views across the whole atlas")
                .padding(.horizontal, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(exploreTiles(atlas: atlas)) { t in
                        Button { onTile(t.route) } label: {
                            VStack(alignment: .leading, spacing: 0) {
                                Spacer()
                                Text(fmt(t.count))
                                    .font(AtlasFont.headlineMedium())
                                    .foregroundColor(.white)
                                Text(t.title)
                                    .font(AtlasFont.titleSmall())
                                    .foregroundColor(.white.opacity(0.92))
                                    .lineLimit(1)
                            }
                            .frame(width: 224, height: 142, alignment: .bottomLeading)
                            .padding(18)
                            .background(
                                LinearGradient(colors: [t.c1, t.c2], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        }
                        .buttonStyle(BounceButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: under construction

    private func underConstruction(_ atlas: Atlas) -> some View {
        let building = atlas.items.filter { $0.status == .uc }.prefix(14)
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Under construction now", subtitle: "Being built right now")
                .padding(.horizontal, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(building)) { p in
                        ProjectCard(store: store, project: p, onOpen: onOpen)
                            .frame(width: 300)
                    }
                }
            }
        }
    }

    // MARK: sectors

    private func sectorsSection(_ atlas: Atlas) -> some View {
        let counts = Dictionary(grouping: atlas.items, by: \.sector).mapValues(\.count)
        let maxCount = Float(counts.values.max() ?? 1)
        let groups = Dictionary(grouping: atlas.sectors, by: \.group)

        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Sectors", subtitle: "\(atlas.sectors.count) sectors, grouped")
                .padding(.horizontal, 4)

            ForEach(Array(groups.keys.sorted()), id: \.self) { group in
                VStack(alignment: .leading, spacing: 10) {
                    Text(group.uppercased())
                        .font(AtlasFont.labelSmall())
                        .tracking(1.5)
                        .foregroundColor(c.onSurfaceVariant)
                        .padding(.leading, 4)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(groups[group] ?? []) { s in
                                let n = counts[s.key] ?? 0
                                GlassCard(radius: 24, action: { onSector(s.key) }) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Dot(color: s.color, size: 12)
                                        Text(s.label)
                                            .font(AtlasFont.titleSmall())
                                            .foregroundColor(c.onSurface)
                                            .lineLimit(2)
                                            .frame(height: 40, alignment: .topLeading)
                                            .padding(.top, 10)
                                        Text("\(n) projects")
                                            .font(AtlasFont.labelMedium())
                                            .foregroundColor(c.onSurfaceVariant)
                                        GrowBar(fraction: Double(Float(n) / max(maxCount, 1)),
                                                delayMs: 150, height: 4, color: s.color,
                                                track: c.surfaceVariant)
                                            .padding(.top, 8)
                                    }
                                    .padding(15)
                                    .frame(width: 172, alignment: .leading)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }

    // MARK: states

    private func statesSection(_ atlas: Atlas) -> some View {
        let topStates = Dictionary(grouping: atlas.items.filter { !$0.state.isEmpty }, by: \.state)
            .mapValues(\.count)
            .sorted { $0.value > $1.value }
            .prefix(10)
        let maxCount = Float(topStates.first?.value ?? 1)

        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Top states and regions", subtitle: "Where projects are concentrated")
                .padding(.horizontal, 4)

            GlassCard {
                VStack(spacing: 16) {
                    ForEach(Array(topStates.enumerated()), id: \.element.key) { i, entry in
                        VStack(spacing: 7) {
                            HStack {
                                Text("\(i + 1)")
                                    .font(AtlasFont.labelMedium())
                                    .foregroundColor(c.onSurfaceVariant)
                                    .frame(width: 24, alignment: .leading)
                                Text(entry.key)
                                    .font(AtlasFont.bodyMedium())
                                    .foregroundColor(c.onSurface)
                                Spacer()
                                Text("\(entry.value)")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(c.onSurface)
                            }
                            GrowBar(fraction: Double(Float(entry.value) / max(maxCount, 1)),
                                    delayMs: 80 * i, height: 7,
                                    color: c.primary, track: c.surfaceVariant)
                        }
                    }
                }
                .padding(20)
            }
        }
    }
}

struct StatTile: View {
    let value: Int
    let label: String
    let color: Color
    var action: (() -> Void)? = nil

    @Environment(\.atlasColors) private var c

    var body: some View {
        GlassCard(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 22, height: 4)
                CountUpText(target: value, font: AtlasFont.headlineMedium(), color: c.onSurface)
                    .padding(.top, 14)
                Text(label)
                    .font(AtlasFont.labelMedium())
                    .foregroundColor(c.onSurfaceVariant)
                    .lineLimit(1)
            }
            .padding(16)
            .frame(width: 138, alignment: .leading)
        }
    }
}
