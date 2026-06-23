import Foundation
import SwiftUI

/// Single root for app-level services. Services are constructed lazily on
/// first access so unit tests can substitute their own.
@MainActor
public final class AppState: ObservableObject {

    @Published public var projects: [ProjectIndexEntry] = []
    @Published public var bootstrapError: String?

    public lazy var catalog: CatalogService = {
        let c = CatalogService()
        do { try c.loadBundled() } catch {
            bootstrapError = "Failed to load catalog: \(error.localizedDescription)"
        }
        return c
    }()

    public lazy var sceneStore: SceneStore? = {
        do { return try SceneStore() } catch {
            bootstrapError = "Failed to open scene store: \(error.localizedDescription)"
            return nil
        }
    }()

    public lazy var projectRepository: ProjectRepository? = {
        do { return try ProjectRepository() } catch {
            bootstrapError = "Failed to open project index: \(error.localizedDescription)"
            return nil
        }
    }()

    public let bom = BomCalculator()

    public init() {}

    public func bootstrap() async {
        // Touch lazy services so any errors surface up front.
        _ = catalog
        _ = sceneStore
        _ = projectRepository
        await reloadProjects()
    }

    public func reloadProjects() async {
        do {
            projects = (try projectRepository?.recent()) ?? []
        } catch {
            bootstrapError = "Failed to read projects: \(error.localizedDescription)"
        }
    }
}
