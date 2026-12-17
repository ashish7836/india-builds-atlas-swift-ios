import SwiftUI

struct CTab: Identifiable {
    let label: String
    let test: (Project) -> Bool
    var id: String { label }
}

struct CollectionSpec: Identifiable {
    let id: String
    let title: String
    let blurb: String
    let c1: Color
    let c2: Color
    let tabs: [CTab]
}

private let allTab = CTab(label: "All") { _ in true }

let collections: [CollectionSpec] = [
    CollectionSpec(
        id: "defence", title: "Defence & deals",
        blurb: "Army, Navy and Air Force programmes, industry corridors and government-to-government deals.",
        c1: Color(hex: 0x7F1D1D), c2: Color(hex: 0xEF4444),
        tabs: [
            allTab,
            CTab(label: "Army") { $0.tags.contains("army") },
            CTab(label: "Navy") { $0.tags.contains("navy") },
            CTab(label: "Air Force") { $0.tags.contains("iaf") },
            CTab(label: "Industry") { $0.col.contains("def_ind") },
            CTab(label: "Deals") { $0.tags.contains("deal") }
        ]
    ),
    CollectionSpec(
        id: "startups", title: "Startups",
        blurb: "Early-stage companies building in space, drones, AI, chips and more.",
        c1: Color(hex: 0x78350F), c2: Color(hex: 0xF59E0B), tabs: [allTab]
    ),
    CollectionSpec(
        id: "labs", title: "Government labs",
        blurb: "National laboratories, research agencies and institutes.",
        c1: Color(hex: 0x134E4A), c2: Color(hex: 0x14B8A6), tabs: [allTab]
    ),
    CollectionSpec(
        id: "deep", title: "Deep-tech radar",
        blurb: "Semiconductors, AI, quantum, space and other frontier technology, by stage.",
        c1: Color(hex: 0x312E81), c2: Color(hex: 0x6366F1),
        tabs: [
            allTab,
            CTab(label: "Present") { $0.status == .op },
            CTab(label: "Being built") { $0.status == .uc || $0.status == .part },
            CTab(label: "Planned") { $0.status == .prop }
        ]
    ),
    CollectionSpec(
        id: "ev", title: "Electric vehicles",
        blurb: "EV plants, gigafactories, charging networks and e-bus fleets.",
        c1: Color(hex: 0x365314), c2: Color(hex: 0x84CC16), tabs: [allTab]
    ),
    CollectionSpec(
        id: "pipeline", title: "Infrastructure pipeline",
        blurb: "Airports, ports, rail, metros, expressways, bridges and new cities.",
        c1: Color(hex: 0x1E3A8A), c2: Color(hex: 0x3B82F6),
        tabs: [
            allTab,
            CTab(label: "Airports") { $0.fam == "airports" },
            CTab(label: "Ports") { $0.fam == "ports" },
            CTab(label: "Rail") { ["rail", "hsrail", "rrts"].contains($0.fam) },
            CTab(label: "Metro") { $0.fam == "metro" },
            CTab(label: "Cities") {
                ["cities", "industry", "smart"].contains($0.fam) || $0.tags.contains("redev")
            },
            CTab(label: "Roads") { ["roads", "bridges"].contains($0.fam) }
        ]
    )
]

struct ExploreTile: Identifiable {
    let route: String
    let title: String
    let blurb: String
    let c1: Color
    let c2: Color
    let count: Int
    var id: String { route }
}

func exploreTiles(atlas: Atlas) -> [ExploreTile] {
    var out: [ExploreTile] = []
    for c in collections {
        let n = atlas.items.filter { $0.col.contains(c.id) }.count
        if n > 0 {
            out.append(ExploreTile(route: "col:\(c.id)", title: c.title, blurb: c.blurb,
                                   c1: c.c1, c2: c.c2, count: n))
        }
    }
    if !atlas.partners.isEmpty {
        out.append(ExploreTile(route: "partners", title: "Global deals",
                               blurb: "Offers and partnerships from other countries, by country.",
                               c1: Color(hex: 0x831843), c2: Color(hex: 0xEC4899),
                               count: atlas.partners.count))
    }
    if !atlas.programmes.isEmpty {
        out.append(ExploreTile(route: "programmes", title: "National programmes",
                               blurb: "Flagship missions and schemes behind the projects.",
                               c1: Color(hex: 0x0F172A), c2: Color(hex: 0x64748B),
                               count: atlas.programmes.count))
    }
    return out
}
