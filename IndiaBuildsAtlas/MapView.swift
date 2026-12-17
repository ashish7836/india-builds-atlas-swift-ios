import SwiftUI

private struct MapCluster {
    var x: CGFloat
    var y: CGFloat
    var items: [Project]
}

struct MapView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c
    @Environment(\.atlasIsDark) private var dark

    let onOpen: (Project) -> Void

    @State private var zoom: CGFloat = 0.8
    @State private var pan: CGSize = .zero
    @State private var panStart: CGSize = .zero
    @State private var zoomStart: CGFloat = 0.8
    @State private var picked: [Project] = []
    @State private var showRoutes = true
    @State private var showLabels = true
    @State private var clusterOn = true
    @State private var showDensity = true
    @State private var pulse: CGFloat = 0
    @State private var initialised = false

    private var sea: Color { dark ? Color(hex: 0x080D14) : Color(hex: 0xD6E8F3) }
    private var landColor: Color { dark ? Color(hex: 0x18202C) : Color(hex: 0xFCFBF7) }
    private var borderColor: Color { dark ? Color(hex: 0x3A475A) : Color(hex: 0xB9BFB5) }
    private var gridColor: Color { dark ? Color.white.opacity(0.07) : Color.black.opacity(0.13) }
    private var labelColor: Color { dark ? Color(hex: 0xC3CDDB) : Color(hex: 0x39424F) }
    private var haloColor: Color { dark ? Color(hex: 0x080D14) : .white }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let base = min(w / CGFloat(Geo.worldW), h / CGFloat(Geo.worldH)) * 0.97
            let list = store.filtered

            ZStack {
                sea.ignoresSafeArea()

                Canvas { ctx, size in
                    drawMap(ctx: &ctx, size: size, base: base, list: list)
                }
                .contentShape(Rectangle())
                .gesture(
                    SimultaneousGesture(
                        MagnificationGesture()
                            .onChanged { value in
                                zoom = min(max(zoomStart * value, 0.8), 40)
                            }
                            .onEnded { _ in zoomStart = zoom },
                        DragGesture()
                            .onChanged { value in
                                pan = CGSize(width: panStart.width + value.translation.width,
                                             height: panStart.height + value.translation.height)
                            }
                            .onEnded { _ in panStart = pan }
                    )
                )
                .onTapGesture(count: 2) { zoomBy(2.2, around: CGPoint(x: w / 2, y: h / 2), base: base) }
                .gesture(
                    SpatialTapGesture().onEnded { tap in
                        handleTap(at: tap.location, w: w, h: h, base: base, list: list)
                    }
                )

                // layer toggles
                VStack {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Text("\(fmt(list.count)) shown")
                                .font(AtlasFont.labelLarge())
                                .foregroundColor(c.onSurface)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(c.surface.opacity(0.96), in: Capsule())
                                .overlay(Capsule().stroke(c.outline.opacity(0.7), lineWidth: 1))
                            FilterPill(label: "Density", selected: showDensity) { showDensity.toggle() }
                            FilterPill(label: "Routes", selected: showRoutes) { showRoutes.toggle() }
                            FilterPill(label: "Labels", selected: showLabels) { showLabels.toggle() }
                            FilterPill(label: "Clusters", selected: clusterOn) { clusterOn.toggle() }
                            ForEach(ProjectStatus.allCases, id: \.self) { s in
                                FilterPill(label: s.label, selected: store.statuses.contains(s), color: s.color) {
                                    store.toggleStatus(s)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                    }
                    .padding(.top, 10)
                    Spacer()
                }

                // zoom controls
                HStack {
                    Spacer()
                    VStack(spacing: 10) {
                        glassButton("+") { zoomBy(1.8, around: CGPoint(x: w / 2, y: h / 2), base: base) }
                        glassButton("−") { zoomBy(1 / 1.8, around: CGPoint(x: w / 2, y: h / 2), base: base) }
                        glassButton("Fit") { fit(list: list, w: w, h: h, base: base) }
                        glassButton("1×") { reset(w: w, h: h, base: base) }
                    }
                    .padding(.trailing, 12)
                }

                // picked carousel / legend
                VStack {
                    Spacer()
                    if picked.isEmpty {
                        HStack {
                            Text("Fill = sector · Ring = status · Warm states = more projects")
                                .font(AtlasFont.labelSmall())
                                .foregroundColor(c.onSurfaceVariant)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(c.surface.opacity(0.94), in: Capsule())
                                .overlay(Capsule().stroke(c.outline.opacity(0.7), lineWidth: 1))
                                .padding(12)
                            Spacer()
                        }
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(picked) { p in
                                    let sector = store.atlas?.sectorMap[p.sector]
                                    GlassCard(radius: 24, action: { onOpen(p) }) {
                                        VStack(alignment: .leading, spacing: 0) {
                                            Text((sector?.label ?? "").uppercased())
                                                .font(AtlasFont.labelSmall())
                                                .foregroundColor(sector?.color ?? c.primary)
                                                .lineLimit(1)
                                            Text(p.name)
                                                .font(AtlasFont.titleMedium())
                                                .foregroundColor(c.onSurface)
                                                .lineLimit(2)
                                                .padding(.top, 3)
                                            Text(p.facts.first ?? p.description)
                                                .font(AtlasFont.bodySmall())
                                                .foregroundColor(c.onSurfaceVariant)
                                                .lineLimit(2)
                                                .padding(.top, 4)
                                            HStack(spacing: 6) {
                                                StatusPill(status: p.status)
                                                Text("   \(p.state)")
                                                    .font(AtlasFont.labelSmall())
                                                    .foregroundColor(c.onSurfaceVariant)
                                                    .lineLimit(1)
                                            }
                                            .padding(.top, 10)
                                        }
                                        .padding(16)
                                        .frame(width: 300, alignment: .leading)
                                    }
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.bottom, 12)
                        }
                    }
                }
            }
            .onAppear {
                pulse = 0
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) { pulse = 1 }
                if !initialised {
                    initialised = true
                    pan = centrePan(w: w, h: h, base: base, z: 0.8)
                    panStart = pan
                    reset(w: w, h: h, base: base)
                }
            }
        }
    }

    // MARK: geometry helpers

    private func centrePan(w: CGFloat, h: CGFloat, base: CGFloat, z: CGFloat) -> CGSize {
        CGSize(width: (w - CGFloat(Geo.worldW) * base * z) / 2,
               height: (h - CGFloat(Geo.worldH) * base * z) / 2)
    }

    private func sx(_ lon: Double, base: CGFloat) -> CGFloat { CGFloat(Geo.worldX(lon)) * base * zoom + pan.width }
    private func sy(_ lat: Double, base: CGFloat) -> CGFloat { CGFloat(Geo.worldY(lat)) * base * zoom + pan.height }

    private func zoomBy(_ factor: CGFloat, around point: CGPoint, base: CGFloat) {
        let newZoom = min(max(zoom * factor, 1), 40)
        let f = newZoom / zoom
        withAnimation(.easeInOut(duration: 0.35)) {
            pan = CGSize(width: point.x - (point.x - pan.width) * f,
                         height: point.y - (point.y - pan.height) * f)
            zoom = newZoom
        }
        panStart = pan
        zoomStart = zoom
    }

    private func reset(w: CGFloat, h: CGFloat, base: CGFloat) {
        withAnimation(.easeInOut(duration: 0.45)) {
            zoom = 1
            pan = centrePan(w: w, h: h, base: base, z: 1)
        }
        panStart = pan
        zoomStart = 1
    }

    private func fit(list: [Project], w: CGFloat, h: CGFloat, base: CGFloat) {
        let pts = list.filter { $0.lat != nil && $0.lon != nil }
        let lons = pts.compactMap(\.lon)
        let lats = pts.compactMap(\.lat)
        guard let minLon = lons.min(), let maxLon = lons.max(),
              let minLat = lats.min(), let maxLat = lats.max() else {
            reset(w: w, h: h, base: base)
            return
        }
        let bw = max(CGFloat((maxLon - minLon) * Geo.lonK), 1.2)
        let bh = max(CGFloat(maxLat - minLat), 1.2)
        let z = min(min(w * 0.78 / (bw * base), h * 0.62 / (bh * base)), 40)
        let cx = CGFloat(Geo.worldX((minLon + maxLon) / 2))
        let cy = CGFloat(Geo.worldY((minLat + maxLat) / 2))
        withAnimation(.easeInOut(duration: 0.5)) {
            zoom = max(z, 1)
            pan = CGSize(width: w / 2 - cx * base * zoom, height: h * 0.42 - cy * base * zoom)
        }
        panStart = pan
        zoomStart = zoom
    }

    private func buildClusters(cell: CGFloat, w: CGFloat, h: CGFloat, base: CGFloat, list: [Project]) -> [MapCluster] {
        var out: [MapCluster] = []
        var buckets: [Int64: Int] = [:]

        for p in list {
            guard let la = p.lat, let lo = p.lon else { continue }
            let x = sx(lo, base: base), y = sy(la, base: base)
            if x < -40 || y < -40 || x > w + 40 || y > h + 40 { continue }
            if cell <= 0 {
                out.append(MapCluster(x: x, y: y, items: [p]))
                continue
            }
            let cx = Int64(floor(x / cell)) + 1000
            let cy = Int64(floor(y / cell)) + 1000
            let key = cx * 100000 + cy
            if let idx = buckets[key] {
                let n = CGFloat(out[idx].items.count)
                out[idx].x = (out[idx].x * n + x) / (n + 1)
                out[idx].y = (out[idx].y * n + y) / (n + 1)
                out[idx].items.append(p)
            } else {
                buckets[key] = out.count
                out.append(MapCluster(x: x, y: y, items: [p]))
            }
        }
        return out
    }

    private func handleTap(at tap: CGPoint, w: CGFloat, h: CGFloat, base: CGFloat, list: [Project]) {
        let cell: CGFloat = (clusterOn && zoom < 6) ? 42 : 0
        let limit: CGFloat = 30
        var best: MapCluster?
        var bestDistance = limit * limit

        for cluster in buildClusters(cell: cell, w: w, h: h, base: base, list: list) {
            let dx = cluster.x - tap.x, dy = cluster.y - tap.y
            let d = dx * dx + dy * dy
            if d < bestDistance { bestDistance = d; best = cluster }
        }

        guard let b = best else { picked = []; return }
        if b.items.count > 1 && cell > 0 {
            zoomBy(2.6, around: CGPoint(x: b.x, y: b.y), base: base)
            picked = []
            return
        }
        let r2: CGFloat = 22 * 22
        let near = list.filter { p in
            guard let la = p.lat, let lo = p.lon else { return false }
            let dx = sx(lo, base: base) - b.x
            let dy = sy(la, base: base) - b.y
            return dx * dx + dy * dy <= r2
        }
        picked = near.isEmpty ? b.items : near
    }

    private func glassButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(AtlasFont.labelLarge())
                .foregroundColor(c.onSurface)
                .frame(width: 48, height: 48)
                .background(c.surface.opacity(0.96), in: Circle())
                .overlay(Circle().stroke(c.outline.opacity(0.6), lineWidth: 1))
                .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
        }
        .buttonStyle(BounceButtonStyle())
    }

    // MARK: drawing

    private func drawMap(ctx: inout GraphicsContext, size: CGSize, base: CGFloat, list: [Project]) {
        let k = base * zoom

        // vignette
        ctx.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                Gradient(colors: [.clear, .black.opacity(dark ? 0.45 : 0.08)]),
                center: CGPoint(x: size.width / 2, y: size.height / 2),
                startRadius: 0,
                endRadius: max(size.width, size.height) * 0.75
            )
        )

        // graticule
        var grid = Path()
        var lon = 70.0
        while lon <= 95 {
            let x = pan.width + CGFloat(Geo.worldX(lon)) * k
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: size.height))
            lon += 5
        }
        var lat = 10.0
        while lat <= 35 {
            let y = pan.height + CGFloat(Geo.worldY(lat)) * k
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
            lat += 5
        }
        ctx.stroke(grid, with: .color(gridColor), lineWidth: 0.8)

        // states + density
        let states = store.geo
        let density = store.density
        if !states.isEmpty && states.count == density.count {
            for (i, s) in states.enumerated() {
                let path = statePath(s, k: k)
                ctx.fill(path, with: .color(landColor))
                if showDensity {
                    ctx.fill(path, with: .color(Color(hex: 0xFF9F43).opacity(0.05 + 0.34 * Double(density[i]))))
                }
            }
            // coastline
            var coast = Path()
            for s in states { coast.addPath(statePath(s, k: k)) }
            ctx.stroke(coast, with: .color(borderColor), lineWidth: 1)
        }

        // routes
        if showRoutes {
            let pickedIds = Set(picked.map(\.id))
            for p in list where p.path != nil {
                guard let route = p.path else { continue }
                var path = Path()
                for (i, point) in route.enumerated() {
                    let x = pan.width + CGFloat(Geo.worldX(point.x)) * k
                    let y = pan.height + CGFloat(Geo.worldY(point.y)) * k
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                let color = store.atlas?.sectorMap[p.sector]?.color ?? p.status.color
                if pickedIds.contains(p.id) {
                    ctx.stroke(path, with: .color(.white),
                               style: StrokeStyle(lineWidth: 6.5, lineCap: .round, lineJoin: .round))
                }
                ctx.stroke(path, with: .color(haloColor.opacity(0.85)),
                           style: StrokeStyle(lineWidth: 4.8, lineCap: .round, lineJoin: .round))
                let dash: [CGFloat] = p.status == .uc ? [14, 8] : (p.status == .prop ? [3, 7] : [])
                ctx.stroke(path, with: .color(color),
                           style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round, dash: dash))
            }
        }

        // labels
        if showLabels {
            if zoom < 7 {
                for g in states {
                    let width = CGFloat(sqrt(Double(g.area))) * k * CGFloat(Geo.lonK)
                    if width < 46 { continue }
                    let x = sx(Double(g.cx), base: base)
                    let y = sy(Double(g.cy), base: base)
                    ctx.draw(
                        Text(g.name.uppercased())
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(labelColor.opacity(0.55)),
                        at: CGPoint(x: x, y: y),
                        anchor: .center
                    )
                }
            }
            if zoom >= 2.2 {
                var taken = Set<Int64>()
                let cw: CGFloat = 38, ch: CGFloat = 14
                for place in store.places {
                    if place.kind == "state" { continue }
                    if place.kind == "district" && zoom < 9 { continue }
                    if place.prio > 0 && zoom < 5 { continue }
                    let x = sx(place.lon, base: base)
                    let y = sy(place.lat, base: base)
                    if x < 0 || y < 0 || x > size.width || y > size.height { continue }
                    let row = Int64(floor(y / ch))
                    let keys = [x, x + cw, x + 2 * cw].map { Int64(floor($0 / cw)) * 100000 + row }
                    if keys.contains(where: { taken.contains($0) }) { continue }
                    keys.forEach { taken.insert($0) }

                    ctx.fill(Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)),
                             with: .color(labelColor))
                    ctx.draw(
                        Text(place.name)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(labelColor),
                        at: CGPoint(x: x + 6, y: y + 4),
                        anchor: .leading
                    )
                }
            }
        }

        // markers and clusters
        let cell: CGFloat = (clusterOn && zoom < 6) ? 42 : 0
        let r: CGFloat = 3.6 + min(zoom, 8) * 0.32
        let ring: CGFloat = 2
        let pickedIds = Set(picked.map(\.id))

        for cluster in buildClusters(cell: cell, w: size.width, h: size.height, base: base, list: list) {
            let center = CGPoint(x: cluster.x, y: cluster.y)
            if cluster.items.count == 1 {
                let p = cluster.items[0]
                let color = store.atlas?.sectorMap[p.sector]?.color ?? p.status.color
                if pickedIds.contains(p.id) {
                    ctx.fill(Path(ellipseIn: CGRect(x: center.x - r * 2.6, y: center.y - r * 2.6,
                                                    width: r * 5.2, height: r * 5.2)),
                             with: .color(.white.opacity(Double(1 - pulse) * 0.45)))
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r * 1.1, y: center.y - r * 1.1,
                                                      width: r * 2.2, height: r * 2.2)),
                               with: .color(.white), lineWidth: 1.6)
                }
                ctx.fill(Path(ellipseIn: CGRect(x: center.x - r - ring, y: center.y - r - ring,
                                                width: (r + ring) * 2, height: (r + ring) * 2)),
                         with: .color(p.status.color))
                ctx.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r,
                                                width: r * 2, height: r * 2)),
                         with: .color(color))
            } else {
                let n = cluster.items.count
                let cr = 11 + min(8, CGFloat(log(Double(n))) * 3)
                ctx.fill(Path(ellipseIn: CGRect(x: center.x - cr - 6, y: center.y - cr - 6,
                                                width: (cr + 6) * 2, height: (cr + 6) * 2)),
                         with: .color(Color(hex: 0xFF9F43).opacity(0.26)))
                ctx.fill(Path(ellipseIn: CGRect(x: center.x - cr, y: center.y - cr,
                                                width: cr * 2, height: cr * 2)),
                         with: .color(Color(hex: 0xFF9F43)))
                ctx.draw(
                    Text("\(n)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(hex: 0x1A1004)),
                    at: CGPoint(x: center.x, y: center.y + 4),
                    anchor: .center
                )
            }
        }
    }

    private func statePath(_ s: GeoState, k: CGFloat) -> Path {
        var path = Path()
        for ring in s.rings {
            var i = 0
            var first = true
            while i + 1 < ring.count {
                let x = pan.width + CGFloat(Geo.worldX(Double(ring[i]))) * k
                let y = pan.height + CGFloat(Geo.worldY(Double(ring[i + 1]))) * k
                if first { path.move(to: CGPoint(x: x, y: y)); first = false }
                else { path.addLine(to: CGPoint(x: x, y: y)) }
                i += 2
            }
            path.closeSubpath()
        }
        return path
    }
}
