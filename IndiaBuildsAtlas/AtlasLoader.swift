import Foundation

/// Decodes the bundled JSON exactly as the Compose app does.
enum AtlasLoader {

    private struct RawSector: Decodable {
        let key: String
        let label: String
        let group: String
        let color: String
    }

    private struct RawItem: Decodable {
        let id: String
        let n: String
        let s: String
        let st: String
        let stt: String?
        let d: String?
        let f: [String]?
        let t: [String]?
        let fam: String?
        let col: [String]?
        let lat: Double?
        let lon: Double?
        let path: [[Double]]?
    }

    private struct RawProgramme: Decodable {
        let n: String
        let c: String?
        let d: String?
        let f: [String]?
    }

    private struct RawPartner: Decodable {
        let co: String?
        let org: String?
        let area: String?
        let st: String?
        let s: String?
        let d: String?
        let f: [String]?
    }

    private struct RawAtlas: Decodable {
        let name: String
        let asOf: String
        let sectors: [RawSector]
        let items: [RawItem]
        let programmes: [RawProgramme]?
        let partners: [RawPartner]?
    }

    private struct RawPlace: Decodable {
        let n: String
        let st: String?
        let lat: Double
        let lon: Double
        let k: String?
        let p: Int?
    }

    private struct RawGeoState: Decodable {
        let n: String
        let c: [Double]
        let a: Double
        let r: [[Double]]
    }

    private struct RawGeo: Decodable {
        let states: [RawGeoState]
    }

    static func data(named name: String) throws -> Data {
        let base = (name as NSString).deletingPathExtension
        let ext = (name as NSString).pathExtension
        guard let url = Bundle.main.url(forResource: base, withExtension: ext) else {
            throw NSError(domain: "AtlasLoader", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "Missing bundled asset: \(name)"])
        }
        return try Data(contentsOf: url)
    }

    static func loadAtlas() throws -> Atlas {
        let raw = try JSONDecoder().decode(RawAtlas.self, from: data(named: "atlas_all.json"))

        let sectors = raw.sectors.map {
            Sector(key: $0.key, label: $0.label, group: $0.group, color: Color(cssHex: $0.color))
        }
        let labelOf = Dictionary(uniqueKeysWithValues: sectors.map { ($0.key, $0.label) })

        let items: [Project] = raw.items.map { r in
            let status = ProjectStatus(rawValue: r.st) ?? .prop
            let state = r.stt ?? ""
            let desc = r.d ?? ""
            let facts = r.f ?? []
            let tags = r.t ?? []
            let sectorLabel = labelOf[r.s] ?? ""
            let haystack = ([r.n, state, desc, sectorLabel] + tags + facts)
                .joined(separator: " ").lowercased()
            let path: [CGPoint]? = r.path.map { pts in
                pts.compactMap { pair in
                    pair.count >= 2 ? CGPoint(x: pair[1], y: pair[0]) : nil   // x = lon, y = lat
                }
            }
            return Project(
                id: r.id, name: r.n, sector: r.s, fam: r.fam ?? r.s, status: status,
                state: state, lat: r.lat, lon: r.lon, description: desc, facts: facts,
                tags: tags, col: Set(r.col ?? []), path: path, haystack: haystack
            )
        }

        let programmes = (raw.programmes ?? []).map {
            Programme(name: $0.n, category: $0.c ?? "", description: $0.d ?? "", facts: $0.f ?? [])
        }
        let partners = (raw.partners ?? []).map {
            Partner(
                country: $0.co ?? "", org: $0.org ?? "", area: $0.area ?? "",
                status: ProjectStatus(rawValue: $0.st ?? "prop") ?? .prop,
                sector: $0.s ?? "", description: $0.d ?? "", facts: $0.f ?? []
            )
        }

        return Atlas(
            name: raw.name, asOf: raw.asOf, sectors: sectors,
            items: items, programmes: programmes, partners: partners
        )
    }

    static func loadPlaces() throws -> [Place] {
        let raw = try JSONDecoder().decode([RawPlace].self, from: data(named: "places.json"))
        return raw.map {
            Place(name: $0.n, state: $0.st ?? "", lat: $0.lat, lon: $0.lon,
                  kind: $0.k ?? "", prio: $0.p ?? 1)
        }
    }

    static func loadGeo() throws -> [GeoState] {
        let raw = try JSONDecoder().decode(RawGeo.self, from: data(named: "india_geo.json"))
        return raw.states.map { s in
            let rings = s.r.map { ring in ring.map { Float($0) } }
            var x0 = Float.greatestFiniteMagnitude, y0 = Float.greatestFiniteMagnitude
            var x1 = -Float.greatestFiniteMagnitude, y1 = -Float.greatestFiniteMagnitude
            for r in rings {
                var i = 0
                while i + 1 < r.count {
                    x0 = min(x0, r[i]); x1 = max(x1, r[i])
                    y0 = min(y0, r[i + 1]); y1 = max(y1, r[i + 1])
                    i += 2
                }
            }
            return GeoState(
                name: s.n, rings: rings,
                cx: Float(s.c.first ?? 0), cy: Float(s.c.count > 1 ? s.c[1] : 0),
                area: Float(s.a), bbox: (x0, y0, x1, y1)
            )
        }
    }
}
