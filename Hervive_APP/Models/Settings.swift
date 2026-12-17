//
//  Settings.swift
//  Hervive_APP
//

import Foundation

public nonisolated struct SystemSettings: Codable, Equatable {
    public var booking_advance_days: Int
    public var booking_enabled: Bool
    
    public init(booking_advance_days: Int = 60, booking_enabled: Bool = true) {
        self.booking_advance_days = booking_advance_days
        self.booking_enabled = booking_enabled
    }
    
    enum CodingKeys: String, CodingKey {
        case booking_advance_days
        case booking_enabled
    }
    
    public init(from decoder: Decoder) throws {
        let container = try? decoder.container(keyedBy: CodingKeys.self)
        self.booking_advance_days = (try? container?.decodeIfPresent(Int.self, forKey: .booking_advance_days)) ?? 60
        self.booking_enabled = (try? container?.decodeIfPresent(Bool.self, forKey: .booking_enabled)) ?? true
    }
}
