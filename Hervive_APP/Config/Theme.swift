//
//  Theme.swift
//  Hervive_APP
//

import SwiftUI

public enum Theme {
    // MARK: - Brand Colors
    
    /// 品牌主色：赫琟翡翠綠 #154337
    public static let emerald = Color(red: 21/255, green: 67/255, blue: 55/255)
    
    /// 品牌深綠 (Hover / Active): #0E2F27
    public static let emeraldDark = Color(red: 14/255, green: 47/255, blue: 39/255)
    
    /// 品牌淺綠 (Tint / Highlight): #2D6A59
    public static let emeraldLight = Color(red: 45/255, green: 106/255, blue: 89/255)
    
    /// 品牌底色：溫潤奶茶米色 #FAF4EE
    public static let background = Color(red: 250/255, green: 244/255, blue: 238/255)
    
    /// 品牌次底色 (Card Header / Input BG): #F5EDE4
    public static let surface = Color(red: 245/255, green: 237/255, blue: 228/255)
    
    /// 純白卡片背景
    public static let cardBg = Color.white
    
    // MARK: - Semantic / Status Colors
    
    /// 成功 / 營收亮點 (Emerald Green): #10B981
    public static let success = Color(red: 16/255, green: 185/255, blue: 129/255)
    public static let successBg = Color(red: 236/255, green: 253/255, blue: 245/255)
    
    /// 待處理 / 排班服務 (Purple): #8B5CF6
    public static let pending = Color(red: 139/255, green: 92/255, blue: 246/255)
    public static let pendingBg = Color(red: 245/255, green: 243/255, blue: 255/255)
    
    /// 今日動態 / 警示 / 取消 (Rose): #F43F5E
    public static let danger = Color(red: 244/255, green: 63/255, blue: 94/255)
    public static let dangerBg = Color(red: 255/255, green: 241/255, blue: 242/255)
    
    /// 資產庫存 / 提示 (Amber): #F59E0B
    public static let warning = Color(red: 245/255, green: 158/255, blue: 11/255)
    public static let warningBg = Color(red: 254/255, green: 243/255, blue: 199/255)
    
    /// 文字色彩
    public static let textPrimary = Color(red: 31/255, green: 41/255, blue: 55/255) // Gray 800
    public static let textSecondary = Color(red: 107/255, green: 114/255, blue: 128/255) // Gray 500
    public static let textMuted = Color(red: 156/255, green: 163/255, blue: 175/255) // Gray 400
    public static let border = Color(red: 229/255, green: 231/255, blue: 235/255) // Gray 200
    public static let borderEmerald = emerald.opacity(0.12)
}

// MARK: - Double-Bezel Card Modifier

public struct DoubleBezelCardModifier: ViewModifier {
    var outerPadding: CGFloat = 3
    var cornerRadius: CGFloat = 20
    var borderColor: Color = Theme.emerald.opacity(0.1)
    var outerBgColor: Color = Theme.emerald.opacity(0.04)
    var innerBgColor: Color = Theme.cardBg

    public func body(content: Content) -> some View {
        content
            .background(innerBgColor)
            .clipShape(RoundedRectangle(cornerRadius: max(0, cornerRadius - outerPadding), style: .continuous))
            .padding(outerPadding)
            .background(outerBgColor)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .shadow(color: Theme.emerald.opacity(0.06), radius: 8, x: 0, y: 3)
    }
}

public extension View {
    func doubleBezelCard(
        outerPadding: CGFloat = 3,
        cornerRadius: CGFloat = 20,
        borderColor: Color = Theme.emerald.opacity(0.1),
        outerBgColor: Color = Theme.emerald.opacity(0.04),
        innerBgColor: Color = Theme.cardBg
    ) -> some View {
        self.modifier(DoubleBezelCardModifier(
            outerPadding: outerPadding,
            cornerRadius: cornerRadius,
            borderColor: borderColor,
            outerBgColor: outerBgColor,
            innerBgColor: innerBgColor
        ))
    }
}

// MARK: - Currency Formatter

public extension Int {
    var formattedCurrency: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "NT$ "
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: self)) ?? "NT$ \(self)"
    }
}

public extension Double {
    var formattedCurrency: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "NT$ "
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: self)) ?? "NT$ \(Int(self))"
    }
}
