import Foundation
import RoomPlan
import simd

/// Converts RoomPlan's `CapturedRoom` into our domain `Room`.
/// Surface areas come from the RoomPlan parametric dimensions.
enum RoomMapper {

    static func toDomainRoom(captured: CapturedRoom, projectId: UUID) -> Room {

        // Bounding dimensions from the floor surfaces.
        var totalFloorArea: Double = 0
        for floor in captured.floors {
            let dim = floor.dimensions   // simd_float3 (width, depth, _)
            totalFloorArea += Double(dim.x * dim.y)
        }
        // Crude width/length estimate: square root, room may not be rectangular.
        let approxSide = totalFloorArea > 0 ? sqrt(totalFloorArea) : 0
        let width = approxSide
        let length = approxSide

        var height: Double = 2.4 // sensible default if we have no walls
        if let firstWall = captured.walls.first {
            height = Double(firstWall.dimensions.y)
        }

        var surfaces: [Surface] = []

        for wall in captured.walls {
            let area = Double(wall.dimensions.x * wall.dimensions.y)
            surfaces.append(Surface(kind: .wall, areaMeters2: area, normal: normal(of: wall)))
        }
        for floor in captured.floors {
            let area = Double(floor.dimensions.x * floor.dimensions.y)
            surfaces.append(Surface(kind: .floor, areaMeters2: area, normal: Point3(0, 1, 0)))
        }

        var fixtures: [Fixture] = []
        for object in captured.objects {
            fixtures.append(
                Fixture(
                    kind: fixtureKind(for: object.category),
                    sizeMeters: Point3(
                        Double(object.dimensions.x),
                        Double(object.dimensions.y),
                        Double(object.dimensions.z)
                    ),
                    centerMeters: Point3(
                        Double(object.transform.columns.3.x),
                        Double(object.transform.columns.3.y),
                        Double(object.transform.columns.3.z)
                    )
                )
            )
        }
        for opening in captured.openings {
            fixtures.append(
                Fixture(
                    kind: .other,
                    sizeMeters: Point3(
                        Double(opening.dimensions.x),
                        Double(opening.dimensions.y),
                        Double(opening.dimensions.z)
                    ),
                    centerMeters: Point3(
                        Double(opening.transform.columns.3.x),
                        Double(opening.transform.columns.3.y),
                        Double(opening.transform.columns.3.z)
                    )
                )
            )
        }
        for door in captured.doors {
            fixtures.append(
                Fixture(
                    kind: .door,
                    sizeMeters: Point3(
                        Double(door.dimensions.x),
                        Double(door.dimensions.y),
                        Double(door.dimensions.z)
                    ),
                    centerMeters: Point3(
                        Double(door.transform.columns.3.x),
                        Double(door.transform.columns.3.y),
                        Double(door.transform.columns.3.z)
                    )
                )
            )
        }
        for window in captured.windows {
            fixtures.append(
                Fixture(
                    kind: .window,
                    sizeMeters: Point3(
                        Double(window.dimensions.x),
                        Double(window.dimensions.y),
                        Double(window.dimensions.z)
                    ),
                    centerMeters: Point3(
                        Double(window.transform.columns.3.x),
                        Double(window.transform.columns.3.y),
                        Double(window.transform.columns.3.z)
                    )
                )
            )
        }

        return Room(
            projectId: projectId,
            widthMeters: width,
            lengthMeters: length,
            heightMeters: height,
            surfaces: surfaces,
            fixtures: fixtures
        )
    }

    private static func normal(of wall: CapturedRoom.Surface) -> Point3 {
        // Wall transform's local +z axis points along the wall's outward normal in RoomPlan.
        let n = simd_normalize(wall.transform.columns.2)
        return Point3(Double(n.x), Double(n.y), Double(n.z))
    }

    private static func fixtureKind(for category: CapturedRoom.Object.Category) -> FixtureKind {
        switch category {
        case .toilet:           return .toilet
        case .sink:             return .sink
        case .bathtub:          return .bathtub
        case .storage:          return .storage
        case .washerDryer:      return .other
        case .stove:            return .other
        case .refrigerator:     return .other
        case .oven:             return .other
        case .dishwasher:       return .other
        case .table:            return .other
        case .sofa:             return .other
        case .chair:            return .other
        case .fireplace:        return .other
        case .television:       return .other
        case .stairs:           return .other
        case .bed:              return .other
        @unknown default:       return .other
        }
    }
}
