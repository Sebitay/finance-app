import Foundation

struct SessionUser: Codable, Equatable {
    let id: UUID
    let rut: String
    let name: String
}

struct UserPublicResponse: Codable {
    let id: UUID
    let rut: String
    let name: String

    var asSessionUser: SessionUser {
        SessionUser(id: id, rut: rut, name: name)
    }
}
