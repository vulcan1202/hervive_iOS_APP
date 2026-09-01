//
//  Product.swift
//  Hervive_APP
//

import Foundation
import SwiftUI

public struct Product: Codable, Identifiable, Equatable {
    public let id: Int?
    public var name: String
    public var cost_price: Double
    public var selling_price: Double
    public var stock_quantity: Int
    public let created_at: String?
    
    public init(
        id: Int? = nil,
        name: String,
        cost_price: Double,
        selling_price: Double,
        stock_quantity: Int = 0,
        created_at: String? = nil
    ) {
        self.id = id
        self.name = name
        self.cost_price = cost_price
        self.selling_price = selling_price
        self.stock_quantity = stock_quantity
        self.created_at = created_at
    }
}

public enum InventoryTransactionType: String, Codable, CaseIterable {
    case purchase = "purchase"
    case sale = "sale"
    case usage = "usage"
    case adjustment = "adjustment"
    
    public var title: String {
        switch self {
        case .purchase: return "進貨"
        case .sale: return "銷售"
        case .usage: return "門市耗用"
        case .adjustment: return "盤點調整"
        }
    }
    
    public var color: Color {
        switch self {
        case .purchase: return Theme.emerald
        case .sale: return Theme.success
        case .usage: return Theme.warning
        case .adjustment: return Theme.pending
        }
    }
    
    public var isPositiveChange: Bool {
        switch self {
        case .purchase: return true
        case .sale, .usage: return false
        case .adjustment: return false // Depends on quantity sign
        }
    }
}

public struct InventoryTransaction: Codable, Identifiable, Equatable {
    public let id: Int?
    public let product_id: Int
    public let product_name: String?
    public let type: String
    public let quantity: Int
    public let unit_price: Double
    public let total_amount: Double?
    public let user_id: Int?
    public let client_name: String?
    public let description: String?
    public let date: String
    public let created_at: String?
    
    public var parsedType: InventoryTransactionType {
        return InventoryTransactionType(rawValue: type) ?? .adjustment
    }
    
    public var signedQuantity: Int {
        switch parsedType {
        case .purchase:
            return abs(quantity)
        case .sale, .usage:
            return -abs(quantity)
        case .adjustment:
            return quantity
        }
    }
    
    public var displayQuantity: String {
        let signed = signedQuantity
        if signed > 0 {
            return "+\(signed)"
        } else if signed < 0 {
            return "\(signed)"
        } else {
            return "0"
        }
    }
    
    public var quantityColor: Color {
        let signed = signedQuantity
        if signed > 0 {
            return Theme.emerald
        } else if signed < 0 {
            return Theme.danger
        } else {
            return Theme.textSecondary
        }
    }
    
    public var unitPrice: Double {
        return unit_price
    }
}
