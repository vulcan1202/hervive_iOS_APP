//
//  AdminUser.swift
//  Hervive_APP
//

import Foundation

public struct AdminUser: Codable, Identifiable, Equatable {
    public let id: Int
    public let username: String
    public let role: String
    
    public init(id: Int, username: String, role: String) {
        self.id = id
        self.username = username
        self.role = role
    }
}

public struct AdminLoginResponse: Codable {
    public let success: Bool
    public let message: String?
    public let error: String?
    public let data: AdminLoginData?
    
    public struct AdminLoginData: Codable {
        public let token: String?
        public let admin: AdminUser?
    }
}

public struct AdminMeResponse: Codable {
    public let success: Bool
    public let message: String?
    public let data: AdminMeData?
    
    public struct AdminMeData: Codable {
        public let admin: AdminUser?
    }
}
