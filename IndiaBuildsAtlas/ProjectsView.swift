import SwiftUI

struct ProjectsView: View {
    @EnvironmentObject private var store: AtlasStore
    @Environment(\.atlasColors) private var c

    let onOpen: (Project) -> Void

    var body: some View {
        let list = store.filtered
        ScrollView {
            LazyVStack(spacing: 10) {
                searchField
                    .padding(.bottom, 2)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ProjectStatus.allCases, id: \.self) { s in
                            FilterPill(label: s.label, selected: store.statuses.contains(s), color: s.color) {
                                store.toggleStatus(s)
                            }
                        }
                    }
                }

                if let kinds = store.atlas?.kinds, !kinds.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(kinds, id: \.self) { k in
                                FilterPill(label: kindLabels[k] ?? k, selected: store.kinds.contains(k)) {
                                    store.toggleKind(k)
                                }
                            }
                        }
                    }
                }

                Text(countLine(list))
                    .font(AtlasFont.labelMedium())
                    .foregroundColor(c.onSurfaceVariant)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)

                if list.isEmpty {
                    EmptyNote(text: "No projects match. Try clearing a filter.")
                } else {
                    ForEach(Array(list.enumerated()), id: \.element.id) { i, p in
                        ProjectCard(store: store, project: p, index: i, onOpen: onOpen)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 0) }
    }

    private func countLine(_ list: [Project]) -> String {
        var line = "\(fmt(list.count)) of \(fmt(store.atlas?.items.count ?? 0)) projects"
        if let area = store.area {
            line += "  ·  within \(store.radiusKm) km of \(area.name)"
        }
        return line
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(c.onSurfaceVariant)
            TextField("Search projects, states, sectors", text: $store.query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(AtlasFont.bodyMedium())
                .foregroundColor(c.onSurface)
            if !store.query.isEmpty {
                Button { store.query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(c.onSurfaceVariant)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(c.surface, in: Capsule())
        .overlay(Capsule().stroke(c.outline, lineWidth: 1))
        .padding(.top, 4)
    }
}
