import SwiftUI

struct Pet: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let color: Color

    var frameCount: Int { 91 }
}

enum PetCatalog {
    static let pets = [
        Pet(id: "louis", name: "Louis", symbol: "cat.fill", color: .purple)
    ]

    static let defaultPet = pets[0]

    static func pet(id: String) -> Pet {
        pets.first(where: { $0.id == id }) ?? defaultPet
    }
}
