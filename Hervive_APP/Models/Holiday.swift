//
//  Holiday.swift
//  Hervive_APP
//

import Foundation

public enum HolidayType: String, Codable, CaseIterable {
    case fullDay = "full_day"
    case timeRange = "time_range"
    case weekly = "weekly"
    
    public var title: String {
        switch self {
        case .fullDay: return "全天公休"
        case .timeRange: return "特定時段公休"
        case .weekly: return "每週固定公休"
        }
    }
}

public struct Holiday: Codable, Identifiable, Equatable {
    public let id: Int
    public let type: String
    public let date: String?
    public let start_time: String?
    public let end_time: String?
    public let day_of_week: Int?
    public let reason: String?
    
    public var parsedType: HolidayType {
        return HolidayType(rawValue: type) ?? .fullDay
    }
    
    public var displayReason: String {
        if let r = reason, !r.isEmpty {
            return r
        }
        return parsedType.title
    }
    
    public var displayDateOrTime: String {
        switch parsedType {
        case .fullDay:
            return date ?? "全天"
        case .timeRange:
            let d = date ?? ""
            let s = start_time ?? ""
            let e = end_time ?? ""
            return "\(d) \(s) ~ \(e)"
        case .weekly:
            let days = ["週日", "週一", "週二", "週三", "週四", "週五", "週六"]
            if let dow = day_of_week, dow >= 0 && dow < days.count {
                return "每週 \(days[dow])"
            }
            return "固定公休"
        }
    }
}
