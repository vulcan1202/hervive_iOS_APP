//
//  Finance.swift
//  Hervive_APP
//

import Foundation
import SwiftUI

public enum CashTransactionType: String, Codable, CaseIterable {
    case income = "income"
    case expense = "expense"
    
    public var title: String {
        switch self {
        case .income: return "收入"
        case .expense: return "支出"
        }
    }
    
    public var color: Color {
        switch self {
        case .income: return Theme.emerald
        case .expense: return Theme.danger
        }
    }
}

public struct CashTransaction: Codable, Identifiable, Equatable {
    public let id: Int?
    public var type: String
    public var category: String
    public var amount: Double
    public var payment_method: String
    public var user_id: Int?
    public var client_name: String?
    public var description: String?
    public var date: String
    public let created_at: String?
    
    public var parsedType: CashTransactionType {
        return CashTransactionType(rawValue: type) ?? .expense
    }
    
    public init(
        id: Int? = nil,
        type: String = "expense",
        category: String = "店面雜支",
        amount: Double = 0,
        payment_method: String = "Cash",
        user_id: Int? = nil,
        client_name: String? = nil,
        description: String? = nil,
        date: String = "",
        created_at: String? = nil
    ) {
        self.id = id
        self.type = type
        self.category = category
        self.amount = amount
        self.payment_method = payment_method
        self.user_id = user_id
        self.client_name = client_name
        self.description = description
        self.date = date
        self.created_at = created_at
    }
}

public struct RevenueRecognition: Codable, Identifiable, Equatable {
    public let id: Int?
    public let source_type: String
    public let amount: Double
    public let user_id: Int?
    public let appointment_id: Int?
    public let user_course_id: Int?
    public let description: String?
    public let date: String
    public let client_name: String?
    public let course_name: String?
    public let product_name: String?
    public let beautician_name: String?
    public let created_at: String?
    
    public var isCourse: Bool {
        return source_type == "course_usage"
    }
    
    public var displaySourceTitle: String {
        if isCourse {
            return course_name ?? "課程履約"
        } else {
            return product_name ?? "產品銷售"
        }
    }
}

public nonisolated struct FinancialSummary: Codable {
    public let revenue_recognition: RevenueRecognitionSummary?
    public let cash_flow: CashFlowSummary?
    
    public struct RevenueRecognitionSummary: Codable {
        public let total_recognized_revenue: Double?
        public let course_usage_revenue: Double?
        public let product_sale_revenue: Double?
        public let estimated_total_cost: Double?
        public let recognized_gross_profit: Double?
        public let gross_margin_percent: Double?
    }
    
    public struct CashFlowSummary: Codable {
        public let total_income: Double?
        public let total_expense: Double?
        public let net_cash_flow: Double?
        public let course_sales_cash: Double?
        public let product_sales_cash: Double?
        public let other_income: Double?
    }
}
