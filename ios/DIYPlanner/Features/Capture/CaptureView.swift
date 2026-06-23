import SwiftUI
import RoomPlan

/// SwiftUI shell that hosts the UIKit-based RoomPlan capture view.
/// Presented as a full-screen cover from `HomeView`.
struct CaptureView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @StateObject private var coordinator = CaptureCoordinator()

    /// Called with the new project's id when capture completes successfully.
    var onSaved: (UUID) -> Void = { _ in }

    var body: some View {
        ZStack {
            RoomCaptureViewRepresentable(coordinator: coordinator)
                .ignoresSafeArea()

            VStack {
                HStack {
                    Button("Cancel") { dismiss() }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    Spacer()
                    Button {
                        Task { await finish() }
                    } label: {
                        if coordinator.isSaving {
                            ProgressView().tint(.white)
                        } else {
                            Text("Done")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(coordinator.isSaving)
                }
                .padding()
                Spacer()
                if let guidance = coordinator.guidance {
                    Text(guidance)
                        .padding(8)
                        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(.white)
                        .padding(.bottom, 24)
                }
            }
        }
    }

    private func finish() async {
        guard let store = appState.sceneStore else { return }
        do {
            let result = try await coordinator.stopAndExport()
            let project = Project(name: defaultProjectName())
            let room = result.room
            try store.createProject(project, room: room, usdzData: result.usdzData)
            try appState.projectRepository?.upsert(
                ProjectIndexEntry(
                    id: project.id.uuidString,
                    name: project.name,
                    createdAt: project.createdAt,
                    updatedAt: project.updatedAt
                )
            )
            onSaved(project.id)
            dismiss()
        } catch {
            coordinator.errorMessage = error.localizedDescription
        }
    }

    private func defaultProjectName() -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d 'at' h:mm a"
        return "Bathroom \u{2014} \(f.string(from: Date()))"
    }
}

/// SwiftUI bridge for `RoomCaptureView`.
private struct RoomCaptureViewRepresentable: UIViewRepresentable {
    let coordinator: CaptureCoordinator

    func makeUIView(context: Context) -> RoomCaptureView {
        let view = RoomCaptureView(frame: .zero)
        view.delegate = coordinator
        view.captureSession.delegate = coordinator
        coordinator.attach(view: view)
        view.captureSession.run(configuration: RoomCaptureSession.Configuration())
        return view
    }

    func updateUIView(_ uiView: RoomCaptureView, context: Context) {}
}
