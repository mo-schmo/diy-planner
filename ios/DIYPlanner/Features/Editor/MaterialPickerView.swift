import SwiftUI

struct MaterialPickerView: View {
    let surface: Surface
    let catalog: CatalogService
    let currentMaterialId: String?
    var onPick: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredMaterials) { material in
                    Button {
                        onPick(material.id)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(material.displayName).font(.headline)
                                if let brand = material.brand {
                                    Text(brand).font(.caption).foregroundStyle(.secondary)
                                }
                                Text(dimensionsLabel(material))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if material.id == currentMaterialId {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                    .foregroundStyle(.primary)
                }
            }
            .navigationTitle("Choose Material")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var filteredMaterials: [Material] {
        let allowed = allowedMaterialTypes(for: surface.kind)
        return catalog.materials.filter { allowed.contains($0.type) }
    }

    private func allowedMaterialTypes(for kind: SurfaceKind) -> Set<MaterialType> {
        switch kind {
        case .floor:
            return [.floorTile, .lvt, .naturalStone]
        case .wall, .ceiling:
            return [.wallTile, .paint, .naturalStone]
        case .countertop:
            return [.naturalStone]
        }
    }

    private func dimensionsLabel(_ m: Material) -> String {
        let w = Int(m.dimensionsMillimeters.width.rounded())
        let h = Int(m.dimensionsMillimeters.height.rounded())
        let area = String(format: "%.2f", m.coverage.perUnitMeters2)
        switch m.type {
        case .paint:
            return "\(area) m\u{00B2} per \(m.coverage.unitName) — \(Format.currency(m.pricing.pricePerUnitUSD))"
        default:
            return "\(w)×\(h) mm — \(area) m\u{00B2}/\(m.coverage.unitName) — \(Format.currency(m.pricing.pricePerUnitUSD))"
        }
    }
}
