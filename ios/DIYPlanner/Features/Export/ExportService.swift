import Foundation
import PDFKit
import UIKit

/// Produces shareable artifacts from a project + BoM.
///
/// Phase 2 will produce a fully baked USDZ (with assigned materials applied
/// and exported to a single file). Phase 1 only ships the PDF quote.
public final class ExportService {

    public init() {}

    public func exportPDF(
        project: Project,
        room: Room,
        bill: BillOfMaterials
    ) throws -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)  // US Letter
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(project.name.replacingOccurrences(of: "/", with: "-"))
            .appendingPathExtension("pdf")
        try renderer.writePDF(to: url) { ctx in
            ctx.beginPage()
            draw(project: project, room: room, bill: bill, in: pageRect)
        }
        return url
    }

    private func draw(project: Project, room: Room, bill: BillOfMaterials, in rect: CGRect) {
        let title = NSAttributedString(
            string: project.name,
            attributes: [
                .font: UIFont.systemFont(ofSize: 22, weight: .bold)
            ]
        )
        title.draw(at: CGPoint(x: 36, y: 36))

        let subtitle = NSAttributedString(
            string: "Floor area: \(Format.area(room.floorAreaMeters2, units: project.units))   \u{2022}   \(Int((project.wasteFactor * 100).rounded()))% waste",
            attributes: [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.darkGray
            ]
        )
        subtitle.draw(at: CGPoint(x: 36, y: 70))

        var y: CGFloat = 110
        for line in bill.lines {
            let body = "\(line.materialDisplayName)  \u{2014}  \(line.quantity) \(line.unitName)"
            (body as NSString).draw(
                at: CGPoint(x: 36, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 12)]
            )
            (Format.currency(line.subtotalUSD) as NSString).draw(
                at: CGPoint(x: rect.width - 100, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 12)]
            )
            y += 22
        }

        let total = "Total: \(Format.currency(bill.totalUSD))"
        (total as NSString).draw(
            at: CGPoint(x: 36, y: y + 20),
            withAttributes: [.font: UIFont.systemFont(ofSize: 14, weight: .bold)]
        )
    }
}
