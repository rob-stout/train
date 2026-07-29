import Testing
import Foundation
import TrainCore
@testable import Train

struct StarterLibrarySeederTests {
    @Test func seedsSixStarterLayouts() throws {
        let library = try StarterLibrarySeeder.seedLibrary()
        let starterNames = Set(library.layouts.filter(\.isStarterTemplate).map(\.name))
        #expect(starterNames == ["Run", "Cycling", "Swim", "Lift", "HIIT", "Stacks"])
    }

    @Test func everyNamedCuratedTypeGetsADefaultAssignment() throws {
        let library = try StarterLibrarySeeder.seedLibrary()
        for type in CuratedWorkoutType.allIncludingTerminal {
            #expect(library.layout(for: type.id) != nil, "\(type.name) has no default layout")
        }
    }

    @Test func allOtherWorkoutsDefaultsToLift() throws {
        let library = try StarterLibrarySeeder.seedLibrary()
        #expect(library.layout(for: CuratedWorkoutType.allOtherWorkouts.id)?.name == "Lift")
    }
}
