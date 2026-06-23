import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showCapture = false

    var body: some View {
        NavigationStack {
            Group {
                if appState.projects.isEmpty {
                    EmptyHomeView()
                } else {
                    List(appState.projects) { project in
                        NavigationLink {
                            ProjectDetailLoader(projectId: UUID(uuidString: project.id) ?? UUID())
                        } label: {
                            ProjectRow(entry: project)
                        }
                    }
                }
            }
            .navigationTitle("DIY Planner")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showCapture = true
                    } label: {
                        Label("New Project", systemImage: "plus")
                    }
                }
            }
            .fullScreenCover(isPresented: $showCapture) {
                CaptureView { _ in
                    Task { await appState.reloadProjects() }
                }
            }
            .alert(
                "Something went wrong",
                isPresented: .constant(appState.bootstrapError != nil),
                presenting: appState.bootstrapError
            ) { _ in
                Button("OK") { appState.bootstrapError = nil }
            } message: { error in
                Text(error)
            }
        }
    }
}

private struct EmptyHomeView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "scope")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
            Text("Scan your first room")
                .font(.title2.bold())
            Text("Walk slowly around your bathroom holding the phone at chest height. RoomPlan will build a metric 3D model you can edit.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ProjectRow: View {
    let entry: ProjectIndexEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.name).font(.headline)
            Text(entry.updatedAt, style: .relative)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct ProjectDetailLoader: View {
    let projectId: UUID
    @EnvironmentObject private var appState: AppState
    @State private var loaded: (Project, Room, [Assignment])?
    @State private var error: String?

    var body: some View {
        Group {
            if let loaded {
                EditorView(
                    project: loaded.0,
                    room: loaded.1,
                    initialAssignments: loaded.2
                )
            } else if let error {
                Text(error).foregroundStyle(.red).padding()
            } else {
                ProgressView().task { await load() }
            }
        }
    }

    private func load() async {
        do {
            guard let store = appState.sceneStore else { return }
            loaded = try store.loadProject(id: projectId)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
