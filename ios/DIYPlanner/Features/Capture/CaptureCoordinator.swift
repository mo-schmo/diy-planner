import Foundation
import RoomPlan
import SwiftUI

/// Bridges RoomPlan's UIKit + delegate API to a SwiftUI-friendly `ObservableObject`.
@MainActor
final class CaptureCoordinator: NSObject, ObservableObject,
    RoomCaptureViewDelegate,
    RoomCaptureSessionDelegate
{
    @Published var guidance: String? = "Walk slowly around the room. Aim at corners."
    @Published var isSaving = false
    @Published var errorMessage: String?

    private weak var captureView: RoomCaptureView?
    private var finalResult: CapturedRoom?

    func attach(view: RoomCaptureView) {
        self.captureView = view
    }

    struct ExportResult {
        let room: Room
        let usdzData: Data
    }

    func stopAndExport() async throws -> ExportResult {
        isSaving = true
        defer { isSaving = false }

        captureView?.captureSession.stop()

        // Wait briefly for the delegate to deliver the final CapturedRoom.
        // captureView(_:didPresent:error:) sets `finalResult`.
        let captured = try await waitForFinalRoom()

        // Export USDZ to a temp file and read its bytes.
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("usdz")
        try captured.export(to: tempURL, exportOptions: .parametric)
        let data = try Data(contentsOf: tempURL)
        try? FileManager.default.removeItem(at: tempURL)

        let room = RoomMapper.toDomainRoom(captured: captured, projectId: UUID())
        return ExportResult(room: room, usdzData: data)
    }

    private func waitForFinalRoom() async throws -> CapturedRoom {
        let start = Date()
        while finalResult == nil {
            if Date().timeIntervalSince(start) > 15 {
                throw NSError(
                    domain: "CaptureCoordinator", code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "Timed out waiting for RoomPlan to finish processing."]
                )
            }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        return finalResult!
    }

    // MARK: RoomCaptureViewDelegate

    func captureView(shouldPresent roomDataForProcessing: CapturedRoomData, error: Error?) -> Bool {
        if let error {
            self.errorMessage = error.localizedDescription
            return false
        }
        return true
    }

    func captureView(didPresent processedResult: CapturedRoom, error: Error?) {
        if let error {
            self.errorMessage = error.localizedDescription
        }
        self.finalResult = processedResult
    }

    // MARK: RoomCaptureSessionDelegate

    nonisolated func captureSession(_ session: RoomCaptureSession, didUpdate room: CapturedRoom) {
        // Live updates land here. Could feed coverage UI from this in the future.
    }

    nonisolated func captureSession(_ session: RoomCaptureSession, didProvide instruction: RoomCaptureSession.Instruction) {
        Task { @MainActor in
            self.guidance = instruction.localizedDescription
        }
    }
}

private extension RoomCaptureSession.Instruction {
    var localizedDescription: String {
        switch self {
        case .moveCloseToWall:        return "Move closer to the wall."
        case .moveAwayFromWall:       return "Move back from the wall."
        case .slowDown:               return "Slow down."
        case .turnOnLight:            return "Need more light."
        case .normal:                 return "Looking good — keep scanning."
        case .lowTexture:             return "Surface is too plain. Move on to a textured area."
        @unknown default:             return ""
        }
    }
}
