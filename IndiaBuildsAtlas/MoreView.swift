import SwiftUI

struct MoreView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let atlas = store.atlas {
                    // dark theme toggle
                    GlassCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Dark theme")
                                    .font(AtlasFont.titleMedium())
                                    .foregroundColor(c.onSurface)
                                Text("Switch between dark and light")
                                    .font(AtlasFont.bodySmall())
                                    .foregroundColor(c.onSurfaceVariant)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { store.darkOverride ?? true },
                                set: { store.darkOverride = $0 }
                            ))
                            .labelsHidden()
                            .tint(c.primary)
                        }
                        .padding(18)
                    }

                    // what is inside
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("What is inside")
                                .font(AtlasFont.titleMedium())
                                .foregroundColor(c.onSurface)
                            Text("\(fmt(atlas.items.count)) entries from both atlases, merged with duplicate names removed: "
                                 + "\(atlas.items.filter { $0.path != nil }.count) route corridors, "
                                 + "\(atlas.programmes.count) national programmes, \(atlas.partners.count) global deals "
                                 + "and \(store.places.count) searchable places.")
                                .font(AtlasFont.bodySmall())
                                .foregroundColor(c.onSurfaceVariant)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // reading the map
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Reading the map")
                                .font(AtlasFont.titleMedium())
                                .foregroundColor(c.onSurface)
                            Text("Marker fill shows the sector and the outer ring shows the status. Numbered circles are "
                                 + "clusters: tap to zoom in. Solid route lines are operating, long dashes are under "
                                 + "construction and dots are proposed. Pinch or double-tap to zoom, drag to pan.")
                                .font(AtlasFont.bodySmall())
                                .foregroundColor(c.onSurfaceVariant)
                            HStack(spacing: 8) {
                                ForEach(ProjectStatus.allCases, id: \.self) { StatusPill(status: $0) }
                            }
                            .padding(.top, 4)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // about
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About")
                                .font(AtlasFont.titleMedium())
                                .foregroundColor(c.onSurface)
                            Text("Data is bundled offline and reflects the source atlases as of \(atlas.asOf). "
                                 + "Statuses, figures and dates can change; verify with official sources before relying on them.")
                                .font(AtlasFont.bodySmall())
                                .foregroundColor(c.onSurfaceVariant)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(16)
        }
    }
}
