import SwiftUI
import RealityKit

/// 3D editor for an existing project. Lists surfaces, lets the user pick a
/// material per surface, and shows a live BoM.
///
/// The 3D rendering itself is wired up minimally for now. Phase 2 of the
/// roadmap is "tap a surface in the AR/orbit view to select" — for the
/// scaffold, surfaces are listed in a sidebar instead.
struct EditorView: View {
    @EnvironmentObject private var appState: AppState

    @State private var project: Project
    @State private var room: Room
    @State private var assignments: [Assignment]
    @State private var selectedSurfaceId: UUID?
    @State private var showMaterialPicker = false
    @State private var showBoM = false
    @State private var saveError: String?

    init(project: Project, room: Room, initialAssignments: [Assignment]) {
        self._project = State(initialValue: project)
        self._room = State(initialValue: room)
        self._assignments = State(initialValue: initialAssignments)
    }

    var body: some View {
        VStack(spacing: 0) {
            RoomPreview(room: room, projectId: project.id)
                .frame(maxWidth: .infinity)
                .frame(height: 280)
                .background(Color.black)

            List {
                Section("Surfaces") {
                    ForEach(room.surfaces) { surface in
                        SurfaceRow(
                            surface: surface,
                            assignment: assignment(for: surface.id),
                            material: assignedMaterial(for: surface.id),
                            units: project.units
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedSurfaceId = surface.id
                            showMaterialPicker = true
                        }
                    }
                }

                Section("Project") {
                    Stepper(
                        "Waste factor: \(Int((project.wasteFactor * 100).rounded()))%",
                        value: $project.wasteFactor,
                        in: 0.05...0.30,
                        step: 0.01
                    )
                    Picker("Units", selection: $project.units) {
                        Text("Imperial").tag(Units.imperial)
                        Text("Metric").tag(Units.metric)
                    }
                }
            }
        }
        .navigationTitle(project.name)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    showBoM = true
                } label: {
                    Label("BoM", systemImage: "list.clipboard")
                }
            }
        }
        .sheet(isPresented: $showMaterialPicker) {
            if let id = selectedSurfaceId,
               let surface = room.surfaces.first(where: { $0.id == id }) {
                MaterialPickerView(
                    surface: surface,
                    catalog: appState.catalog,
                    currentMaterialId: assignment(for: id)?.materialId
                ) { newMaterialId in
                    apply(materialId: newMaterialId, to: id)
                    showMaterialPicker = false
                }
            }
        }
        .sheet(isPresented: $showBoM) {
            BomView(
                project: project,
                room: room,
                assignments: assignments,
                catalog: appState.catalog,
                bom: appState.bom
            )
        }
        .onChange(of: assignments) { _, newValue in
            saveAssignments(newValue)
        }
        .alert("Couldn't save", isPresented: .constant(saveError != nil), presenting: saveError) { _ in
            Button("OK") { saveError = nil }
        } message: { error in
            Text(error)
        }
    }

    private func assignment(for surfaceId: UUID) -> Assignment? {
        assignments.first(where: { $0.surfaceId == surfaceId })
    }

    private func assignedMaterial(for surfaceId: UUID) -> Material? {
        guard let id = assignment(for: surfaceId)?.materialId else { return nil }
        return appState.catalog.material(id: id)
    }

    private func apply(materialId: String, to surfaceId: UUID) {
        if let i = assignments.firstIndex(where: { $0.surfaceId == surfaceId }) {
            assignments[i].materialId = materialId
        } else {
            assignments.append(Assignment(surfaceId: surfaceId, materialId: materialId))
        }
    }

    private func saveAssignments(_ value: [Assignment]) {
        do {
            try appState.sceneStore?.saveAssignments(value, for: project.id)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

private struct SurfaceRow: View {
    let surface: Surface
    let assignment: Assignment?
    let material: Material?
    let units: Units

    var body: some View {
        HStack {
            Image(systemName: icon(for: surface.kind))
                .foregroundStyle(.tint)
                .frame(width: 24)
            VStack(alignment: .leading) {
                Text(label(for: surface.kind))
                Text(Format.area(surface.areaMeters2, units: units))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let material {
                Text(material.displayName).font(.caption)
            } else {
                Text("Tap to choose").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func icon(for kind: SurfaceKind) -> String {
        switch kind {
        case .floor:      return "square.fill"
        case .wall:       return "rectangle"
        case .ceiling:    return "rectangle.dashed"
        case .countertop: return "rectangle.bottomthird.inset.filled"
        }
    }

    private func label(for kind: SurfaceKind) -> String {
        kind.rawValue.capitalized
    }
}

/// Minimal RealityKit view that loads the project's USDZ. Touching/selecting
/// surfaces in 3D is a Phase 2 task; for the scaffold we just show the model.
private struct RoomPreview: UIViewRepresentable {
    let room: Room
    let projectId: UUID

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(.black)
        loadModel(into: view)
        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    private func loadModel(into view: ARView) {
        guard let store = try? SceneStore() else { return }
        let url = store.usdzURL(for: projectId, room: room)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        Task { @MainActor in
            do {
                let entity = try await Entity.init(contentsOf: url)
                let anchor = AnchorEntity(world: .zero)
                anchor.addChild(entity)
                view.scene.anchors.append(anchor)
            } catch {
                // TODO: surface error
            }
        }
    }
}
