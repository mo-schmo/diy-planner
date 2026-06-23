import Foundation
import GRDB

/// Lightweight SQLite index over the project folders managed by SceneStore.
/// Used to render the home screen (recent projects, search) without having
/// to read every `project.json` from disk.
public final class ProjectRepository {

    private let dbQueue: DatabaseQueue

    public init(fileManager: FileManager = .default) throws {
        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dbDir = appSupport.appendingPathComponent("DIYPlanner", isDirectory: true)
        try fileManager.createDirectory(at: dbDir, withIntermediateDirectories: true)
        let dbURL = dbDir.appendingPathComponent("index.sqlite")

        var config = Configuration()
        config.foreignKeysEnabled = true
        self.dbQueue = try DatabaseQueue(path: dbURL.path, configuration: config)
        try migrator.migrate(dbQueue)
    }

    private var migrator: DatabaseMigrator {
        var m = DatabaseMigrator()
        m.registerMigration("v1") { db in
            try db.create(table: "project_index") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("created_at", .datetime).notNull()
                t.column("updated_at", .datetime).notNull()
                t.column("thumbnail_path", .text)
            }
        }
        return m
    }

    public func upsert(_ entry: ProjectIndexEntry) throws {
        try dbQueue.write { db in
            try entry.save(db)
        }
    }

    public func delete(id: UUID) throws {
        _ = try dbQueue.write { db in
            try ProjectIndexEntry.deleteOne(db, id: id.uuidString)
        }
    }

    public func recent(limit: Int = 50) throws -> [ProjectIndexEntry] {
        try dbQueue.read { db in
            try ProjectIndexEntry
                .order(Column("updated_at").desc)
                .limit(limit)
                .fetchAll(db)
        }
    }
}

public struct ProjectIndexEntry: Codable, FetchableRecord, PersistableRecord, Identifiable {
    public static let databaseTableName = "project_index"

    public var id: String          // UUID string
    public var name: String
    public var createdAt: Date
    public var updatedAt: Date
    public var thumbnailPath: String?

    public init(id: String, name: String, createdAt: Date, updatedAt: Date, thumbnailPath: String? = nil) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.thumbnailPath = thumbnailPath
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case thumbnailPath = "thumbnail_path"
    }
}
