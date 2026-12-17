import SwiftUI

struct ExploreView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c

    @Binding var route: String?
    let onOpen: (Project) -> Void

    var body: some View {
        ZStack {
            if let atlas = store.atlas {
                switch route {
                case .none:
                    tileList(atlas)
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                case "partners":
                    PartnersView(onBack: { route = nil })
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                case "programmes":
                    ProgrammesView(onBack: { route = nil })
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                case let r? where r.hasPrefix("col:"):
                    CollectionDetailView(
                        id: String(r.dropFirst(4)),
                        onBack: { route = nil },
                        onOpen: onOpen
                    )
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                default:
                    EmptyView()
                }
            }
        }
        .animation(.easeInOut(duration: 0.28), value: route)
    }

    private func tileList(_ atlas: Atlas) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(Array(exploreTiles(atlas: atlas).enumerated()), id: \.element.id) { i, t in
                    Button { route = t.route } label: {
                        ZStack(alignment: .topTrailing) {
                            LinearGradient(colors: [t.c1, t.c2], startPoint: .topLeading, endPoint: .bottomTrailing)
                            GeometryReader { geo in
                                ZStack {
                                    Circle().fill(Color.white.opacity(0.10))
                                        .frame(width: geo.size.height * 0.9)
                                        .position(x: geo.size.width, y: 0)
                                    Circle().fill(Color.white.opacity(0.06))
                                        .frame(width: geo.size.height * 0.6)
                                        .position(x: geo.size.width * 0.78, y: geo.size.height)
                                }
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Spacer()
                                Text(t.title)
                                    .font(AtlasFont.titleLarge())
                                    .foregroundColor(.white)
                                Text(t.blurb)
                                    .font(AtlasFont.bodySmall())
                                    .foregroundColor(.white.opacity(0.85))
                                    .lineLimit(2)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(22)

                            Text(fmt(t.count))
                                .font(AtlasFont.displayMedium())
                                .foregroundColor(.white.opacity(0.95))
                                .padding(22)
                        }
                        .frame(height: 156)
                        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    }
                    .buttonStyle(BounceButtonStyle())
                    .entrance(i)
                }
            }
            .padding(16)
        }
    }
}

// MARK: - shared header

struct BackHeader: View {
    let title: String
    let blurb: String
    let c1: Color
    let c2: Color
    let count: Int
    let onBack: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [c1, c2], startPoint: .topLeading, endPoint: .bottomTrailing)
            GeometryReader { geo in
                Circle().fill(Color.white.opacity(0.10))
                    .frame(width: geo.size.height * 0.9)
                    .position(x: geo.size.width, y: 0)
            }
            VStack(alignment: .leading, spacing: 0) {
                Button(action: onBack) {
                    Text("←  All collections")
                        .font(AtlasFont.labelLarge())
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.22), in: Capsule())
                }
                .buttonStyle(BounceButtonStyle())

                Text(title)
                    .font(AtlasFont.headlineMedium())
                    .foregroundColor(.white)
                    .padding(.top, 14)
                Text(blurb)
                    .font(AtlasFont.bodySmall())
                    .foregroundColor(.white.opacity(0.85))
                    .padding(.top, 4)
                Text("\(fmt(count)) entries")
                    .font(AtlasFont.labelMedium())
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.top, 10)
            }
            .padding(22)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

// MARK: - collection detail

struct CollectionDetailView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c

    let id: String
    let onBack: () -> Void
    let onOpen: (Project) -> Void

    @State private var tabIndex = 0
    @State private var chip: String?
    @State private var statuses: Set<ProjectStatus> = []

    var body: some View {
        if let atlas = store.atlas, let spec = collections.first(where: { $0.id == id }) {
            let base = atlas.items.filter { $0.col.contains(id) }
            let tab = min(max(tabIndex, 0), spec.tabs.count - 1)
            let byTab = base.filter { spec.tabs[tab].test($0) }
            let sectorCounts = Dictionary(grouping: byTab, by: \.sector).mapValues(\.count)
            let activeChip = (chip != nil && sectorCounts[chip!] != nil) ? chip : nil
            let list = byTab
                .filter { (activeChip == nil || $0.sector == activeChip)
                    && (statuses.isEmpty || statuses.contains($0.status)) }
                .sorted {
                    $0.status.sortIndex == $1.status.sortIndex
                        ? $0.name < $1.name
                        : $0.status.sortIndex < $1.status.sortIndex
                }

            ScrollView {
                VStack(spacing: 10) {
                    BackHeader(title: spec.title, blurb: spec.blurb, c1: spec.c1, c2: spec.c2,
                               count: base.count, onBack: onBack)

                    if spec.tabs.count > 1 {
                        horizontalPills {
                            ForEach(Array(spec.tabs.enumerated()), id: \.offset) { i, t in
                                let n = base.filter { t.test($0) }.count
                                FilterPill(label: "\(t.label) · \(n)", selected: tab == i) {
                                    tabIndex = i; chip = nil
                                }
                            }
                        }
                    }

                    if sectorCounts.count > 1 {
                        horizontalPills {
                            FilterPill(label: "All fields", selected: activeChip == nil) { chip = nil }
                            ForEach(sectorCounts.sorted { $0.value > $1.value }.map(\.key), id: \.self) { k in
                                let s = atlas.sectorMap[k]
                                FilterPill(label: "\(s?.label ?? k) · \(sectorCounts[k] ?? 0)",
                                           selected: activeChip == k,
                                           color: s?.color) {
                                    chip = (activeChip == k) ? nil : k
                                }
                            }
                        }
                    }

                    horizontalPills {
                        ForEach(ProjectStatus.allCases, id: \.self) { s in
                            FilterPill(label: s.label, selected: statuses.contains(s), color: s.color) {
                                if statuses.contains(s) { statuses.remove(s) } else { statuses.insert(s) }
                            }
                        }
                    }

                    Text("\(list.count) shown")
                        .font(AtlasFont.labelMedium())
                        .foregroundColor(c.onSurfaceVariant)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)

                    if list.isEmpty {
                        EmptyNote(text: "Nothing here with these filters.")
                    } else {
                        ForEach(Array(list.enumerated()), id: \.element.id) { i, p in
                            ProjectCard(store: store, project: p, index: i, onOpen: onOpen)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        } else {
            EmptyView()
        }
    }

    private func horizontalPills<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) { content() }
        }
    }
}

// MARK: - partners

struct PartnersView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c

    let onBack: () -> Void
    @State private var country: String?

    var body: some View {
        if let atlas = store.atlas {
            let counts = Dictionary(grouping: atlas.partners, by: \.country).mapValues(\.count)
            let ordered = counts.sorted { $0.value > $1.value }
            let list = atlas.partners.filter { country == nil || $0.country == country }

            ScrollView {
                VStack(spacing: 10) {
                    BackHeader(title: "Global deals",
                               blurb: "Offers and partnerships from other countries.",
                               c1: Color(hex: 0x831843), c2: Color(hex: 0xEC4899),
                               count: atlas.partners.count, onBack: onBack)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterPill(label: "All · \(atlas.partners.count)", selected: country == nil) {
                                country = nil
                            }
                            ForEach(ordered, id: \.key) { entry in
                                FilterPill(label: "\(entry.key) · \(entry.value)",
                                           selected: country == entry.key) {
                                    country = (country == entry.key) ? nil : entry.key
                                }
                            }
                        }
                    }

                    ForEach(Array(list.enumerated()), id: \.element.id) { i, p in
                        let sector = atlas.sectorMap[p.sector]
                        GlassCard {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("\(p.country)  ·  \(p.area)".uppercased())
                                    .font(AtlasFont.labelSmall())
                                    .foregroundColor(sector?.color ?? c.primary)
                                Text(p.org)
                                    .font(AtlasFont.titleMedium())
                                    .foregroundColor(c.onSurface)
                                    .padding(.top, 4)
                                Text(p.description)
                                    .font(AtlasFont.bodySmall())
                                    .foregroundColor(c.onSurfaceVariant)
                                    .padding(.top, 6)
                                ForEach(p.facts, id: \.self) { fact in
                                    Text("•  \(fact)")
                                        .font(AtlasFont.bodySmall())
                                        .foregroundColor(c.onSurface)
                                        .padding(.top, 4)
                                }
                                HStack(spacing: 8) {
                                    StatusPill(status: p.status)
                                    if let sector { Pill(text: sector.label, color: sector.color) }
                                }
                                .padding(.top, 10)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .entrance(i)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        } else {
            EmptyView()
        }
    }
}

// MARK: - programmes

struct ProgrammesView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c
    let onBack: () -> Void

    var body: some View {
        if let atlas = store.atlas {
            ScrollView {
                VStack(spacing: 10) {
                    BackHeader(title: "National programmes",
                               blurb: "Flagship missions and schemes behind the projects.",
                               c1: Color(hex: 0x0F172A), c2: Color(hex: 0x64748B),
                               count: atlas.programmes.count, onBack: onBack)

                    ForEach(Array(atlas.programmes.enumerated()), id: \.element.id) { i, p in
                        GlassCard {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(p.category.uppercased())
                                    .font(AtlasFont.labelSmall())
                                    .foregroundColor(c.primary)
                                Text(p.name)
                                    .font(AtlasFont.titleMedium())
                                    .foregroundColor(c.onSurface)
                                    .padding(.top, 4)
                                Text(p.description)
                                    .font(AtlasFont.bodySmall())
                                    .foregroundColor(c.onSurfaceVariant)
                                    .padding(.top, 6)
                                ForEach(p.facts, id: \.self) { fact in
                                    Text("•  \(fact)")
                                        .font(AtlasFont.bodySmall())
                                        .foregroundColor(c.onSurface)
                                        .padding(.top, 4)
                                }
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .entrance(i)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        } else {
            EmptyView()
        }
    }
}
