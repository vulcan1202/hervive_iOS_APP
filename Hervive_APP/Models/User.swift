//
//  User.swift
//  Hervive_APP
//

import Foundation

public struct User: Codable, Identifiable, Equatable {
    public let id: Int
    public let last_name: String?
    public let first_name: String?
    public let phone: String?
    public let date_of_birth: String?
    public let gender: String?
    public let location: String?
    public let email: String?
    public let notes: String?
    public let line_id: String?
    public let is_ghost: Int?
    public let visit_count: Int?
    public let created_at: String?
    
    public var visitCount: Int {
        return visit_count ?? 0
    }
    
    public var isGhost: Bool {
        return is_ghost == 1
    }
    
    public var fullName: String {
        let last = last_name ?? ""
        let first = first_name ?? ""
        let combined = "\(last)\(first)".trimmingCharacters(in: .whitespaces)
        return combined.isEmpty ? "會員 #\(id)" : combined
    }
    
    public var displayNameWithPhone: String {
        if let phone = phone, !phone.isEmpty {
            return "\(fullName) (\(phone))"
        }
        return fullName
    }
}
