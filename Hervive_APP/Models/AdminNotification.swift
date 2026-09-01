//
//  AdminNotification.swift
//  Hervive_APP
//

import Foundation
import SwiftUI

public struct AdminNotification: Codable, Identifiable, Equatable {
    public let id: String
    public let type: String
    public let title: String
    public let message: String
    public let time: String
    public var read: Bool
    public let link: String?
    public let badgeText: String?
    public let badgeClass: String?
    public let icon: String?
    public let iconBg: String?
    
    public var isAppointment: Bool {
        return type == "appointment"
    }
    
    public var isFinancial: Bool {
        return type == "financial_weekly" || type == "financial_monthly"
    }
    
    public var systemIconName: String {
        switch type {
        case "appointment": return "calendar.badge.clock"
        case "financial_weekly": return "chart.bar.xaxis"
        case "financial_monthly": return "chart.pie.fill"
        default: return "bell.fill"
        }
    }
    
    public var iconColor: Color {
        switch type {
        case "appointment": return Theme.emerald
        case "financial_weekly": return Theme.pending
        case "financial_monthly": return Theme.warning
        default: return Theme.emerald
        }
    }
}

public struct NotificationProbeResponse: Codable {
    public let success: Bool
    public let has_new: Bool?
    public let unread_count: Int?
}
