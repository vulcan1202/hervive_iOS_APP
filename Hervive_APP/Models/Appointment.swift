//
//  Appointment.swift
//  Hervive_APP
//

import Foundation
import SwiftUI

public enum AppointmentStatus: String, Codable, CaseIterable {
    case pending = "pending"
    case confirmed = "confirmed"
    case complete = "complete"
    case cancelled = "cancelled"
    
    public var title: String {
        switch self {
        case .pending: return "待審核"
        case .confirmed: return "已確認"
        case .complete: return "已完成"
        case .cancelled: return "已取消"
        }
    }
    
    public var badgeColor: Color {
        switch self {
        case .pending: return Theme.pending
        case .confirmed: return Theme.emerald
        case .complete: return Theme.success
        case .cancelled: return Theme.danger
        }
    }
    
    public var badgeBgColor: Color {
        switch self {
        case .pending: return Theme.pendingBg
        case .confirmed: return Theme.emerald.opacity(0.1)
        case .complete: return Theme.successBg
        case .cancelled: return Theme.dangerBg
        }
    }
    
    public var iconName: String {
        switch self {
        case .pending: return "clock.badge.questionmark"
        case .confirmed: return "checkmark.seal.fill"
        case .complete: return "checkmark.circle.fill"
        case .cancelled: return "xmark.circle.fill"
        }
    }
}

public struct Appointment: Codable, Identifiable, Equatable {
    public let id: Int
    public let user_id: Int
    public let date: String
    public let start_time: String
    public let end_time: String?
    public let beautician_id: Int?
    public let beautician_name: String?
    public let appointment_code: String
    public let notes: String?
    public let user_notes: String?
    public let status: String
    public let created_at: String?
    
    // Joint client fields (from backend SQL JOIN)
    public let client_name: String?
    public let client_phone: String?
    public let client_email: String?
    public let client_gender: String?
    public let client_birthday: String?
    public let client_notes: String?
    public let client_is_ghost: Int?
    public let line_id: String?
    public let courses_summary: String?
    public let visit_count: Int?
    
    public var visitCount: Int {
        return visit_count ?? 0
    }
    
    public var isGhostClient: Bool {
        return client_is_ghost == 1
    }
    
    public var parsedStatus: AppointmentStatus {
        return AppointmentStatus(rawValue: status) ?? .pending
    }
    
    public var displayClientName: String {
        if let name = client_name, !name.trimmingCharacters(in: .whitespaces).isEmpty {
            return name
        }
        return "客戶 #\(user_id)"
    }
    
    public var displayBeauticianName: String {
        if let b = beautician_name, !b.isEmpty {
            return b
        }
        return "未指派"
    }
    
    public var displayItemsSummary: String {
        if let s = courses_summary, !s.isEmpty {
            return s
        }
        return "一般預約項目"
    }
    
    enum CodingKeys: String, CodingKey {
        case id, user_id, date, start_time, end_time, beautician_id, beautician_name
        case appointment_code, notes, user_notes, status, created_at
        case client_name, client_phone, client_email, client_gender, client_birthday, client_notes, client_is_ghost, line_id, courses_summary, visit_count
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        self.user_id = try container.decodeIfPresent(Int.self, forKey: .user_id) ?? 0
        self.date = try container.decodeIfPresent(String.self, forKey: .date) ?? ""
        self.start_time = try container.decodeIfPresent(String.self, forKey: .start_time) ?? ""
        self.end_time = try container.decodeIfPresent(String.self, forKey: .end_time)
        self.beautician_id = try container.decodeIfPresent(Int.self, forKey: .beautician_id)
        self.beautician_name = try container.decodeIfPresent(String.self, forKey: .beautician_name)
        self.appointment_code = try container.decodeIfPresent(String.self, forKey: .appointment_code) ?? "APPT-\(self.id)"
        self.notes = try container.decodeIfPresent(String.self, forKey: .notes)
        self.user_notes = try container.decodeIfPresent(String.self, forKey: .user_notes)
        self.status = try container.decodeIfPresent(String.self, forKey: .status) ?? "pending"
        self.created_at = try container.decodeIfPresent(String.self, forKey: .created_at)
        self.client_name = try container.decodeIfPresent(String.self, forKey: .client_name)
        self.client_phone = try container.decodeIfPresent(String.self, forKey: .client_phone)
        self.client_email = try container.decodeIfPresent(String.self, forKey: .client_email)
        self.client_gender = try container.decodeIfPresent(String.self, forKey: .client_gender)
        self.client_birthday = try container.decodeIfPresent(String.self, forKey: .client_birthday)
        self.client_notes = try container.decodeIfPresent(String.self, forKey: .client_notes)
        self.client_is_ghost = try container.decodeIfPresent(Int.self, forKey: .client_is_ghost)
        self.line_id = try container.decodeIfPresent(String.self, forKey: .line_id)
        self.courses_summary = try container.decodeIfPresent(String.self, forKey: .courses_summary)
        self.visit_count = try container.decodeIfPresent(Int.self, forKey: .visit_count)
    }
}

// MARK: - Manual Booking (Ghost & Existing Member) Request Models

public struct GhostUserPayload: Codable {
    public let last_name: String
    public let first_name: String
    public let phone: String
    public let notes: String?
    
    public init(last_name: String, first_name: String, phone: String, notes: String? = nil) {
        self.last_name = last_name
        self.first_name = first_name
        self.phone = phone
        self.notes = notes
    }
}

public struct ManualAppointmentCreateRequest: Codable {
    public let user_id: Int?
    public let ghost_user: GhostUserPayload?
    public let date: String
    public let start_time: String
    public let beautician_id: Int?
    public let status: String
    public let notes: String?
    
    public init(
        user_id: Int? = nil,
        ghost_user: GhostUserPayload? = nil,
        date: String,
        start_time: String,
        beautician_id: Int? = nil,
        status: String = "confirmed",
        notes: String? = nil
    ) {
        self.user_id = user_id
        self.ghost_user = ghost_user
        self.date = date
        self.start_time = start_time
        self.beautician_id = beautician_id
        self.status = status
        self.notes = notes
    }
}

// MARK: - Questionnaire Model

public struct Questionnaire: Codable, Equatable {
    public var user_id: Int
    public var how_to_know: String?
    public var history_of_treatments: String?
    public var allergies: String?
    public var medical_history: String?
    public var skin_type: String?
    public var concerns: String?
    public var Habit: String?
    public var notes: String?
    public var agreed_to_terms: Bool?
    public var agreed_at: String?
    
    enum CodingKeys: String, CodingKey {
        case user_id, how_to_know, history_of_treatments, allergies, medical_history
        case skin_type, concerns, Habit, notes, agreed_to_terms, agreed_at
    }
    
    public init(
        user_id: Int,
        how_to_know: String? = nil,
        history_of_treatments: String? = nil,
        allergies: String? = nil,
        medical_history: String? = nil,
        skin_type: String? = nil,
        concerns: String? = nil,
        Habit: String? = nil,
        notes: String? = nil,
        agreed_to_terms: Bool? = nil,
        agreed_at: String? = nil
    ) {
        self.user_id = user_id
        self.how_to_know = how_to_know
        self.history_of_treatments = history_of_treatments
        self.allergies = allergies
        self.medical_history = medical_history
        self.skin_type = skin_type
        self.concerns = concerns
        self.Habit = Habit
        self.notes = notes
        self.agreed_to_terms = agreed_to_terms
        self.agreed_at = agreed_at
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        user_id = try container.decodeIfPresent(Int.self, forKey: .user_id) ?? 0
        how_to_know = try container.decodeIfPresent(String.self, forKey: .how_to_know)
        history_of_treatments = try container.decodeIfPresent(String.self, forKey: .history_of_treatments)
        allergies = try container.decodeIfPresent(String.self, forKey: .allergies)
        medical_history = try container.decodeIfPresent(String.self, forKey: .medical_history)
        skin_type = try container.decodeIfPresent(String.self, forKey: .skin_type)
        concerns = try container.decodeIfPresent(String.self, forKey: .concerns)
        Habit = try container.decodeIfPresent(String.self, forKey: .Habit)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        agreed_at = try container.decodeIfPresent(String.self, forKey: .agreed_at)
        
        if let boolVal = try? container.decodeIfPresent(Bool.self, forKey: .agreed_to_terms) {
            agreed_to_terms = boolVal
        } else if let intVal = try? container.decodeIfPresent(Int.self, forKey: .agreed_to_terms) {
            agreed_to_terms = (intVal == 1)
        } else {
            agreed_to_terms = false
        }
    }
}

// MARK: - Complete / Fulfillment Request & Response Models

public struct ExistingCourseUsageItem: Codable {
    public let user_course_id: Int
    public let use_count: Int
    
    public init(user_course_id: Int, use_count: Int = 1) {
        self.user_course_id = user_course_id
        self.use_count = use_count
    }
}

public struct NewCoursePurchaseItem: Codable {
    public let course_id: Int
    public let buy_amount: Int
    public let use_count: Int
    public let payment_method: String
    public let custom_total_price: Double?
    
    public init(course_id: Int, buy_amount: Int, use_count: Int = 1, payment_method: String = "Cash", custom_total_price: Double? = nil) {
        self.course_id = course_id
        self.buy_amount = buy_amount
        self.use_count = use_count
        self.payment_method = payment_method
        self.custom_total_price = custom_total_price
    }
}

public struct CompleteAppointmentRequest: Codable {
    public let appointment_id: Int
    public let courses_used: [ExistingCourseUsageItem]?
    public let new_courses_bought: [NewCoursePurchaseItem]?
    public let date: String?
    
    public init(
        appointment_id: Int,
        courses_used: [ExistingCourseUsageItem]? = nil,
        new_courses_bought: [NewCoursePurchaseItem]? = nil,
        date: String? = nil
    ) {
        self.appointment_id = appointment_id
        self.courses_used = courses_used
        self.new_courses_bought = new_courses_bought
        self.date = date
    }
}

public nonisolated struct AppointmentFulfillmentDetail: Codable {
    public let appointment: FulfillmentAppointmentSummary?
    public let courses_used: [FulfillmentCourseItem]?
    public let new_courses_bought: [FulfillmentNewCourseItem]?
    public let products_sold: [FulfillmentProductItem]?
    public let revenue_recognitions: [RevenueRecognition]?
    
    public struct FulfillmentAppointmentSummary: Codable, Identifiable {
        public let id: Int
        public let user_id: Int
        public let date: String?
        public let status: String?
        public let appointment_code: String?
        public let client_name: String?
        public let client_phone: String?
    }
    
    public struct FulfillmentCourseItem: Codable, Identifiable {
        public let id: Int?
        public let user_course_id: Int?
        public let use_count: Int?
        public let balance_after: Int?
        public let description: String?
        public let course_id: Int?
        public let course_name: String?
        public let default_price: Double?
        public let remaining_count: Int?
        
        public var displayId: String {
            if let i = id { return "course-\(i)" }
            if let uc = user_course_id { return "uc-\(uc)" }
            return UUID().uuidString
        }
    }
    
    public struct FulfillmentNewCourseItem: Codable, Identifiable {
        public let id: Int?
        public let amount: Double?
        public let payment_method: String?
        public let description: String?
        public let date: String?
        
        public var displayId: String {
            if let i = id { return "new-course-\(i)" }
            return UUID().uuidString
        }
    }
    
    public struct FulfillmentProductItem: Codable, Identifiable {
        public let id: Int?
        public let product_id: Int?
        public let quantity: Int?
        public let unit_price: Double?
        public let total_amount: Double?
        public let description: String?
        public let product_name: String?
        public let selling_price: Double?
        public let stock_quantity: Int?
        public let payment_method: String?
        
        public var displayId: String {
            if let i = id { return "prod-\(i)" }
            if let p = product_id { return "p-\(p)" }
            return UUID().uuidString
        }
    }
}
