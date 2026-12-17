import SwiftUI
import Combine

/// Mirrors AtlasViewModel from the Compose app: loading, filters, search, density, theme.
@MainActor
final class AtlasStore: ObservableObject {

    @Published private(set) var ready = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var atlas: Atlas?
    @Published private(set) var places: [Place] = []
    @Published private(set) var geo: [GeoState] = []
    @Published private(set) var density: [Float] = []

    // filters
    @Published var query = ""
    @Published var sectors: Set<String> = []
    @Published var statuses: Set<ProjectStatus> = []
    @Published var states: Set<String> = []
    @Published var kinds: Set<String> = []
    @Published var area: Place?
    @Published var radiusKm = 75

    /// nil = dark (default look); true/false once the user picks
    @Published var darkOverride: Bool?

    var isDark: Bool { darkOverride ?? true }

    // MARK: loading

    func load() {
        guard !ready, atlas == nil else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let atlas = try AtlasLoader.loadAtlas()
                let geo = try AtlasLoader.loadGeo()
                let places = try AtlasLoader.loadPlaces()
                let density = Self.computeDensity(atlas: atlas, geo: geo)
                DispatchQueue.main.async {
                    self.atlas = atlas
                    self.geo = geo
                    self.places = places
                    self.density = density
                    self.ready = true
                }
            } catch {
                DispatchQueue.main.async { self.errorMessage = error.localizedDescription }
            }
        }
    }

    private static func computeDensity(atlas: Atlas, geo: [GeoState]) -> [Float] {
        var counts = [Int](repeating: 0, count: geo.count)
        for p in atlas.items {
            guard let la = p.lat, let lo = p.lon else { continue }
            var hit = -1
            for i in geo.indices where Geo.pointInState(geo[i], lon: lo, lat: la) { hit = i; break }
            if hit < 0 {
                // coastal points can fall just outside the simplified outline: use the nearest centre
                var best = 9.0
                for i in geo.indices {
                    let dx = Double(geo[i].cx) - lo
                    let dy = Double(geo[i].cy) - la
                    let d = dx * dx + dy * dy
                    if d < best { best = d; hit = i }
                }
            }
            if hit >= 0 { counts[hit] += 1 }
        }
        let maxCount = Float(max(counts.max() ?? 1, 1))
        return counts.map { sqrt(Float($0) / maxCount) }
    }

    // MARK: filtering

    var filtered: [Project] {
        guard let atlas else { return [] }
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return atlas.items.filter { p in
            (sectors.isEmpty || sectors.contains(p.sector))
                && (statuses.isEmpty || statuses.contains(p.status))
                && (states.isEmpty || states.contains(p.state))
                && (kinds.isEmpty || p.tags.contains { kinds.contains($0) })
                && (q.isEmpty || p.haystack.contains(q))
                && (area == nil || (p.lat != nil && p.lon != nil
                    && Geo.distKm(p.lat!, p.lon!, area!.lat, area!.lon) <= Double(radiusKm)))
        }.sorted { $0.name < $1.name }
    }

    var activeFilterCount: Int {
        (sectors.isEmpty ? 0 : 1) + (statuses.isEmpty ? 0 : 1) + (states.isEmpty ? 0 : 1)
            + (kinds.isEmpty ? 0 : 1) + (area == nil ? 0 : 1)
    }

    func clearFilters() {
        sectors = []; statuses = []; states = []; kinds = []
        area = nil; query = ""
    }

    func toggleSector(_ k: String) { if sectors.contains(k) { sectors.remove(k) } else { sectors.insert(k) } }
    func toggleStatus(_ s: ProjectStatus) { if statuses.contains(s) { statuses.remove(s) } else { statuses.insert(s) } }
    func toggleState(_ s: String) { if states.contains(s) { states.remove(s) } else { states.insert(s) } }
    func toggleKind(_ k: String) { if kinds.contains(k) { kinds.remove(k) } else { kinds.insert(k) } }

    func nearby(_ p: Project, km: Double = 150, limit: Int = 10) -> [Project] {
        guard let atlas, let la = p.lat, let lo = p.lon else { return [] }
        return atlas.items
            .filter { $0.id != p.id && $0.lat != nil && $0.lon != nil }
            .map { ($0, Geo.distKm(la, lo, $0.lat!, $0.lon!)) }
            .filter { $0.1 <= km }
            .sorted { $0.1 < $1.1 }
            .prefix(limit)
            .map { $0.0 }
    }
}
