//
//  StatusBadgeView.swift
//  Hervive_APP
//

import SwiftUI

public struct StatusBadgeView: View {
    public let text: String
    public let color: Color
    public let bgColor: Color
    public var iconName: String? = nil
    
    public init(text: String, color: Color, bgColor: Color, iconName: String? = nil) {
        self.text = text
        self.color = color
        self.bgColor = bgColor
        self.iconName = iconName
    }
    
    public var body: some View {
        HStack(spacing: 4) {
            if let icon = iconName {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
            }
            Text(text)
                .font(.system(size: 11, weight: .bold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(bgColor)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
    }
}
