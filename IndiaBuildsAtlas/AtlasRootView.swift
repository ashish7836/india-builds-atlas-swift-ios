import SwiftUI

private let titles = ["Overview", "Explore", "Projects", "Map", "More"]

struct AtlasRootView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var envColors

    @State private var tab = 0
    @State private var exploreRoute: String?
    @State private var selectedProject: Project?
    @State private var showFilters = false

    private var colors: AtlasColors { store.isDark ? .dark : .light }

    var body: some View {
        ZStack {
            colors.background.ignoresSafeArea()
            aurora

            if let message = store.errorMessage {
                VStack(spacing: 14) {
                    Text("Could not load the atlas").font(AtlasFont.titleMedium()).foregroundColor(colors.onBackground)
                    Text(message).font(AtlasFont.bodySmall()).foregroundColor(colors.onSurfaceVariant)
                        .multilineTextAlignment(.center).padding(.horizontal, 32)
                }
            } else if !store.ready {
                LoadingView()
            } else {
                VStack(spacing: 0) {
                    topBar
                    content
                    floatingNav
                }
            }
        }
        .environment(\.atlasColors, colors)
        .environment(\.atlasIsDark, store.isDark)
        .animation(.easeInOut(duration: 0.22), value: store.darkOverride)
        .sheet(item: $selectedProject) { project in
            DetailSheet(project: project, onOpen: { selectedProject = $0 }, onDismiss: { selectedProject = nil })
                .environmentObject(store)
                .environment(\.atlasColors, colors)
                .environment(\.atlasIsDark, store.isDark)
        }
        .sheet(isPresented: $showFilters) {
            FilterSheet(onDismiss: { showFilters = false })
                .environmentObject(store)
                .environment(\.atlasColors, colors)
                .environment(\.atlasIsDark, store.isDark)
        }
    }

    // MARK: aurora background

    private var aurora: some View {
        let glow = store.isDark ? 1.0 : 0.6
        return GeometryReader { geo in
            ZStack {
                RadialGradient(colors: [colors.primary.opacity(0.13 * glow), .clear],
                               center: UnitPoint(x: 0.05, y: 0.02), startRadius: 0,
                               endRadius: geo.size.width * 0.9)
                RadialGradient(colors: [Color(hex: 0x6366F1).opacity(0.14 * glow), .clear],
                               center: UnitPoint(x: 1.0, y: 0.35), startRadius: 0,
                               endRadius: geo.size.width * 0.95)
                RadialGradient(colors: [Color(hex: 0x34D399).opacity(0.07 * glow), .clear],
                               center: UnitPoint(x: 0.2, y: 1.0), startRadius: 0,
                               endRadius: geo.size.width * 0.9)
            }
        }
        .ignoresSafeArea()
    }

    // MARK: top bar

    private var topBar: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 3) {
                    Capsule().fill(Color(hex: 0xFF9933)).frame(width: 14, height: 3)
                    Capsule().fill(Color.white).frame(width: 14, height: 3)
                    Capsule().fill(Color(hex: 0x138808)).frame(width: 14, height: 3)
                    Text("INDIA BUILDS")
                        .font(AtlasFont.labelSmall())
                        .tracking(2)
                        .foregroundColor(colors.primary)
                        .padding(.leading, 4)
                }
                Text(titles[min(tab, titles.count - 1)])
                    .font(AtlasFont.headlineMedium())
                    .foregroundColor(colors.onBackground)
                    .contentTransition(.opacity)
            }
            Spacer()
            if tab == 2 || tab == 3 {
                FilterPill(
                    label: store.activeFilterCount > 0 ? "Filters · \(store.activeFilterCount)" : "Filters",
                    selected: store.activeFilterCount > 0
                ) { showFilters = true }
            } else {
                Text("As of \(store.atlas?.asOf ?? "")")
                    .font(AtlasFont.labelSmall())
                    .foregroundColor(colors.onSurfaceVariant)
            }
        }
        .padding(.leading, 20)
        .padding(.trailing, 14)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    // MARK: content

    private var content: some View {
        ZStack {
            switch tab {
            case 0:
                HomeView(
                    onSector: { key in store.clearFilters(); store.toggleSector(key); tab = 2 },
                    onStatus: { s in store.clearFilters(); store.toggleStatus(s); tab = 2 },
                    onTile: { route in exploreRoute = route; tab = 1 },
                    onSearch: { tab = 2 },
                    onOpen: { selectedProject = $0 }
                )
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            case 1:
                ExploreView(route: $exploreRoute, onOpen: { selectedProject = $0 })
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            case 2:
                ProjectsView(onOpen: { selectedProject = $0 })
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            case 3:
                MapView(onOpen: { selectedProject = $0 })
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            default:
                MoreView()
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.3), value: tab)
    }

    // MARK: floating nav

    private var floatingNav: some View {
        HStack(spacing: 2) {
            navItem("Home", "house.fill", 0)
            navItem("Explore", "star.fill", 1)
            navItem("Projects", "list.bullet", 2, badge: store.activeFilterCount)
            navItem("Map", "mappin.circle.fill", 3)
            navItem("More", "info.circle.fill", 4)
        }
        .padding(6)
        .background(
            Capsule().fill(colors.surface.opacity(0.97))
                .overlay(Capsule().stroke(colors.outline.opacity(0.5), lineWidth: 1))
                .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func navItem(_ label: String, _ symbol: String, _ index: Int, badge: Int = 0) -> some View {
        let selected = tab == index
        return Button {
            tab = index
            if index == 1 { exploreRoute = nil }
        } label: {
            HStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(selected ? colors.primary : colors.onSurfaceVariant)
                    if badge > 0 {
                        Text("\(badge)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(colors.onPrimary)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(colors.primary, in: Capsule())
                            .offset(x: 8, y: -7)
                    }
                }
                if selected {
                    Text(label)
                        .font(AtlasFont.labelLarge())
                        .foregroundColor(colors.primary)
                        .fixedSize()
                        .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .leading)))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                Capsule().fill(selected ? colors.primary.opacity(0.20) : .clear)
            )
        }
        .buttonStyle(BounceButtonStyle())
        .animation(.easeInOut(duration: 0.26), value: selected)
    }
}

/// Splash shown while the JSON loads — the Compose LoadingScreen.
struct LoadingView: View {
    @State private var rotate = false
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 22) {
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .trim(from: 0, to: 0.22)
                        .stroke([Color(hex: 0xFF9933), .white, Color(hex: 0x138808)][i].opacity(pulse ? 1 : 0.55),
                                style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(rotate ? 360 + Double(i) * 120 : Double(i) * 120))
                        .frame(width: 84, height: 84)
                }
            }
            Text("INDIA BUILDS")
                .font(AtlasFont.labelLarge())
                .tracking(4)
                .foregroundColor(.white.opacity(pulse ? 1 : 0.55))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0x07090D).ignoresSafeArea())
        .onAppear {
            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) { rotate = true }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}
