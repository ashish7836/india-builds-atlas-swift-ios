import SwiftUI

// MARK: - Status

enum ProjectStatus: String, CaseIterable, Codable {
    case op, part, uc, prop

    var label: String {
        switch self {
        case .op: return "Operational"
        case .part: return "Partly operational"
        case .uc: return "Under construction"
        case .prop: return "Proposed / approved"
        }
    }

    /// Declaration order, used for sorting lists by status.
    var sortIndex: Int { ProjectStatus.allCases.firstIndex(of: self) ?? 0 }

    var color: Color {
        switch self {
        case .op: return Color(hex: 0x34D399)
        case .part: return Color(hex: 0x2DD4BF)
        case .uc: return Color(hex: 0xFBBF24)
        case .prop: return Color(hex: 0x818CF8)
        }
    }
}

let kindOrder = ["startup", "deal", "lab", "army", "navy", "iaf", "redev"]
let kindLabels: [String: String] = [
    "startup": "Startup", "deal": "Deal", "lab": "Gov lab",
    "army": "Army", "navy": "Navy", "iaf": "Air Force", "redev": "Redevelopment"
]

// MARK: - Model

struct Sector: Identifiable, Hashable {
    let key: String
    let label: String
    let group: String
    let color: Color
    var id: String { key }
}

struct Project: Identifiable, Hashable {
    let id: String
    let name: String
    let sector: String
    let fam: String
    let status: ProjectStatus
    let state: String
    let lat: Double?
    let lon: Double?
    let description: String
    let facts: [String]
    let tags: [String]
    let col: Set<String>
    let path: [CGPoint]?      // x = longitude, y = latitude
    let haystack: String
}

struct Programme: Identifiable, Hashable {
    let name: String
    let category: String
    let description: String
    let facts: [String]
    var id: String { name }
}

struct Partner: Identifiable, Hashable {
    let country: String
    let org: String
    let area: String
    let status: ProjectStatus
    let sector: String
    let description: String
    let facts: [String]
    var id: String { org + area }
}

struct Place: Identifiable, Hashable {
    let name: String
    let state: String
    let lat: Double
    let lon: Double
    let kind: String
    let prio: Int
    var id: String { name + state }
}

struct GeoState {
    let name: String
    let rings: [[Float]]      // flat lon,lat pairs
    let cx: Float
    let cy: Float
    let area: Float
    let bbox: (Float, Float, Float, Float)
}

struct Atlas {
    let name: String
    let asOf: String
    let sectors: [Sector]
    let items: [Project]
    let programmes: [Programme]
    let partners: [Partner]

    var sectorMap: [String: Sector] { Dictionary(uniqueKeysWithValues: sectors.map { ($0.key, $0) }) }
    var states: [String] { Array(Set(items.map(\.state).filter { !$0.isEmpty })).sorted() }
    var kinds: [String] { kindOrder.filter { k in items.contains { $0.tags.contains(k) } } }
}

// MARK: - Projection (same maths as the Compose app)

enum Geo {
    static let lon0: Double = 67.5
    static let lat1: Double = 37.5
    static let lonK: Double = 0.93
    static var worldW: Float { Float((98.0 - lon0) * lonK) }
    static var worldH: Float { Float(lat1 - 6.0) }

    static func worldX(_ lon: Double) -> Float { Float((lon - lon0) * lonK) }
    static func worldY(_ lat: Double) -> Float { Float(lat1 - lat) }

    static func distKm(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
        let r = 6371.0
        let p1 = lat1 * .pi / 180
        let p2 = lat2 * .pi / 180
        let dp = (lat2 - lat1) * .pi / 180
        let dl = (lon2 - lon1) * .pi / 180
        let a = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return 2 * r * atan2(sqrt(a), sqrt(1 - a))
    }

    /// Even-odd ray casting across all rings of a state.
    static func pointInState(_ s: GeoState, lon: Double, lat: Double) -> Bool {
        let (x0, y0, x1, y1) = s.bbox
        if lon < Double(x0) || lon > Double(x1) || lat < Double(y0) || lat > Double(y1) { return false }
        var inside = false
        for r in s.rings {
            var j = r.count - 2
            var i = 0
            while i + 1 < r.count {
                let xi = Double(r[i]), yi = Double(r[i + 1])
                let xj = Double(r[j]), yj = Double(r[j + 1])
                if (yi > lat) != (yj > lat) && lon < (xj - xi) * (lat - yi) / (yj - yi) + xi {
                    inside.toggle()
                }
                j = i
                i += 2
            }
        }
        return inside
    }
}

// MARK: - Colour helper

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    init(cssHex string: String) {
        let h = string.hasPrefix("#") ? String(string.dropFirst()) : string
        let value = UInt32(h, radix: 16) ?? 0x9E9E9E
        self.init(hex: value)
    }
}
