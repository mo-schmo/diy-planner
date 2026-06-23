import Foundation

/// On-disk persistence for projects. One folder per project under
/// `Application Support/DIYPlanner/projects/<projectId>/` containing:
///
///   - project.json        Project metadata
///   - room.json           Room geometry (decoded from RoomPlan)
///   - room.usdz           Mesh produced by RoomPlan (binary)
///   - assignments.json    [Assignment]
///   - thumbnail.png       (optional)
///
/// We keep the heavy stuff (USDZ, textures) on the filesystem and let SQLite
/// just index project metadata for the home screen.
public final class SceneStore {

    public enum StoreError: Error {
        case projectNotFound(UUID)
    }

    private let fileManager: FileManager
    private let rootURL: URL

    public init(fileManager: FileManager = .default) throws {
        self.fileManager = fileManager
        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        self.rootURL = appSupport.appendingPathComponent("DIYPlanner/projects", isDirectory: true)
        try fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
    }

    private func folderURL(for projectId: UUID) -> URL {
        rootURL.appendingPathComponent(projectId.uuidString, isDirectory: true)
    }

    public func createProject(_ project: Project, room: Room, usdzData: Data) throws {
        let folder = folderURL(for: project.id)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        try writeJSON(project, to: folder.appendingPathComponent("project.json"))
        try writeJSON(room, to: folder.appendingPathComponent("room.json"))
        try usdzData.write(to: folder.appendingPathComponent(room.usdzRelativePath), options: .atomic)
        try writeJSON([Assignment](), to: folder.appendingPathComponent("assignments.json"))
    }

    public func loadProject(id: UUID) throws -> (Project, Room, [Assignment]) {
        let folder = folderURL(for: id)
        guard fileManager.fileExists(atPath: folder.path) else {
            throw StoreError.projectNotFound(id)
        }
        let project: Project = try readJSON(from: folder.appendingPathComponent("project.json"))
        let room: Room = try readJSON(from: folder.appendingPathComponent("room.json"))
        let assignments: [Assignment] = try readJSON(from: folder.appendingPathComponent("assignments.json"))
        return (project, room, assignments)
    }

    public func saveAssignments(_ assignments: [Assignment], for projectId: UUID) throws {
        let url = folderURL(for: projectId).appendingPathComponent("assignments.json")
        try writeJSON(assignments, to: url)
    }

    public func usdzURL(for projectId: UUID, room: Room) -> URL {
        folderURL(for: projectId).appendingPathComponent(room.usdzRelativePath)
    }

    public func deleteProject(id: UUID) throws {
        try fileManager.removeItem(at: folderURL(for: id))
    }

    public func listProjectFolders() throws -> [URL] {
        let contents = try fileManager.contentsOfDirectory(
            at: rootURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        return contents.filter { url in
            (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
        }
    }

    private func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        try data.write(to: url, options: .atomic)
    }

    private func readJSON<T: Decodable>(from url: URL) throws -> T {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }
}
