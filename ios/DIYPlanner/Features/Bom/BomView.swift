import SwiftUI

struct BomView: View {
    let project: Project
    let room: Room
    let assignments: [Assignment]
    let catalog: CatalogService
    let bom: BomCalculator

    @Environment(\.dismiss) private var dismiss

    private var bill: BillOfMaterials {
        bom.compute(project: project, room: room, assignments: assignments, catalog: catalog.byId)
    }

    var body: some View {
        NavigationStack {
            List {
                if bill.lines.isEmpty {
                    Section {
                        Text("Pick a material for at least one surface to see your bill of materials.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section {
                        ForEach(bill.lines) { line in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(line.materialDisplayName).font(.headline)
                                    Spacer()
                                    Text(Format.currency(line.subtotalUSD))
                                }
                                HStack(spacing: 12) {
                                    Text("\(line.quantity) \(line.unitName)")
                                    if let pieces = line.pieces {
                                        Text("\(pieces) pcs")
                                    }
                                    Text(Format.area(line.coveredAreaMeters2, units: project.units))
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                Text("Net \(Format.area(line.waste.netMeters2, units: project.units)) + \(Int((line.waste.factor * 100).rounded()))% waste")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Section {
                        HStack {
                            Text("Total").font(.title3.bold())
                            Spacer()
                            Text(Format.currency(bill.totalUSD)).font(.title3.bold())
                        }
                    }

                    Section {
                        Text("Estimates only. Always confirm dimensions and pricing in person before purchasing.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Bill of Materials")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        // TODO: hook up Export module (PDF + USDZ).
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    .disabled(bill.lines.isEmpty)
                }
            }
        }
    }
}
