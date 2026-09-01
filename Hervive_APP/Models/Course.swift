//
//  Course.swift
//  Hervive_APP
//

import Foundation

public struct Course: Codable, Identifiable, Equatable, Hashable {
    public let id: Int?
    public var name: String
    public var description: String?
    public var price: Double
    public var cost: Double?
    public let created_at: String?
    
    public init(
        id: Int? = nil,
        name: String,
        description: String? = nil,
        price: Double,
        cost: Double? = 0,
        created_at: String? = nil
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.price = price
        self.cost = cost
        self.created_at = created_at
    }
}

public struct UserCourse: Codable, Identifiable, Equatable {
    public let id: Int
    public let user_id: Int
    public let course_id: Int
    public var amount: Int
    public var remaining_count: Int
    public var custom_total_price: Double?
    public var course_price: Double?
    public var course_cost: Double? // 🌟 課程預估耗材成本
    public var linked_cash_amount: Double? // 🌟 連結 cash_transactions 的實際購買收入
    public var payment_method: String?
    public var client_name: String?
    public var client_phone: String?
    public var course_name: String?
    public var purchase_date: String?
    public let created_at: String?
    
    public var displayCreatedAt: String {
        if let p = purchase_date, !p.isEmpty { return String(p.prefix(10)) }
        if let c = created_at, !c.isEmpty { return String(c.prefix(10)) }
        return "未記錄"
    }
    
    /// 實際購買總金額 (優先使用 cash_transactions 連結金額，其次 custom_total_price，最後為定價)
    public var totalPrice: Double {
        if let linked = linked_cash_amount, linked > 0 {
            return linked
        }
        if let custom = custom_total_price, custom > 0 {
            return custom
        }
        if let cp = course_price, cp > 0 {
            return cp * Double(amount)
        }
        return 0
    }
    
    /// 實際購買單堂均價 (實際總金額 / 總堂數)
    public var unitPrice: Double {
        if amount > 0 {
            let total = totalPrice
            if total > 0 {
                return total / Double(amount)
            }
        }
        if let cp = course_price, cp > 0 {
            return cp
        }
        return 0
    }
    
    /// 單堂預估成本 (耗材成本)
    public var unitCost: Double {
        return course_cost ?? 0
    }
    
    /// 預估單堂毛利
    public var unitMargin: Double {
        return max(0, unitPrice - unitCost)
    }
    
    public var isFinished: Bool {
        return remaining_count <= 0
    }
    
    enum CodingKeys: String, CodingKey {
        case id, user_id, course_id, amount, remaining_count, custom_total_price, course_price, course_cost, linked_cash_amount
        case payment_method, client_name, client_phone, course_name, purchase_date, created_at
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        self.user_id = try container.decodeIfPresent(Int.self, forKey: .user_id) ?? 0
        self.course_id = try container.decodeIfPresent(Int.self, forKey: .course_id) ?? 0
        self.amount = try container.decodeIfPresent(Int.self, forKey: .amount) ?? 1
        self.remaining_count = try container.decodeIfPresent(Int.self, forKey: .remaining_count) ?? self.amount
        
        // Resiliently decode custom_total_price (number or string)
        if let num = try? container.decodeIfPresent(Double.self, forKey: .custom_total_price) {
            self.custom_total_price = num
        } else if let str = try? container.decodeIfPresent(String.self, forKey: .custom_total_price), let num = Double(str) {
            self.custom_total_price = num
        } else {
            self.custom_total_price = nil
        }
        
        // Resiliently decode course_price
        if let num = try? container.decodeIfPresent(Double.self, forKey: .course_price) {
            self.course_price = num
        } else if let str = try? container.decodeIfPresent(String.self, forKey: .course_price), let num = Double(str) {
            self.course_price = num
        } else {
            self.course_price = nil
        }
        
        // Resiliently decode course_cost
        if let num = try? container.decodeIfPresent(Double.self, forKey: .course_cost) {
            self.course_cost = num
        } else if let str = try? container.decodeIfPresent(String.self, forKey: .course_cost), let num = Double(str) {
            self.course_cost = num
        } else {
            self.course_cost = nil
        }
        
        // Resiliently decode linked_cash_amount
        if let num = try? container.decodeIfPresent(Double.self, forKey: .linked_cash_amount) {
            self.linked_cash_amount = num
        } else if let str = try? container.decodeIfPresent(String.self, forKey: .linked_cash_amount), let num = Double(str) {
            self.linked_cash_amount = num
        } else {
            self.linked_cash_amount = nil
        }
        
        self.payment_method = try container.decodeIfPresent(String.self, forKey: .payment_method)
        self.client_name = try container.decodeIfPresent(String.self, forKey: .client_name)
        self.client_phone = try container.decodeIfPresent(String.self, forKey: .client_phone)
        self.course_name = try container.decodeIfPresent(String.self, forKey: .course_name)
        self.purchase_date = try container.decodeIfPresent(String.self, forKey: .purchase_date)
        self.created_at = try container.decodeIfPresent(String.self, forKey: .created_at)
    }
}

public struct UserCourseHistory: Codable, Identifiable, Equatable {
    public let id: Int?
    public let user_course_id: Int?
    public let appointment_id: Int?
    public let action_type: String?
    public let amount_change: Int?
    public let notes: String?
    public let created_at: String?
    public let appointment_date: String?
    public let client_name: String?
    public let course_name: String?
    
    public var displayAction: String {
        switch action_type {
        case "purchase": return "購買包套"
        case "use": return "預約扣堂"
        case "refund": return "包套退款"
        case "adjust": return "管理員調整"
        default: return action_type ?? "異動"
        }
    }
}
