//
//  Beautician.swift
//  Hervive_APP
//

import Foundation

public struct Beautician: Codable, Identifiable, Equatable, Hashable {
    public let id: Int
    public var name: String
    
    public init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}
