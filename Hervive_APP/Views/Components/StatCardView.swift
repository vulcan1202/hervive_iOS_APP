//
//  StatCardView.swift
//  Hervive_APP
//

import SwiftUI

public struct StatCardView: View {
    public let title: String
    public let value: String
    public let sub: String
    public let iconName: String
    public let badgeText: String
    public let accentColor: Color
    public let accentBgColor: Color
    public var action: (() -> Void)? = nil
    
    public init(
        title: String,
        value: String,
        sub: String,
        iconName: String,
        badgeText: String,
        accentColor: Color,
        accentBgColor: Color,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.value = value
        self.sub = sub
        self.iconName = iconName
        self.badgeText = badgeText
        self.accentColor = accentColor
        self.accentBgColor = accentBgColor
        self.action = action
    }
    
    public var body: some View {
        Button {
            action?()
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                // Top row: Title + Icon
                HStack(alignment: .top, spacing: 6) {
                    Text(title)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    
                    Spacer()
                    
                    Image(systemName: iconName)
                        .font(.system(size: 15))
                        .foregroundStyle(accentColor)
                        .frame(width: 32, height: 32)
                        .background(accentBgColor)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                
                Spacer(minLength: 4)
                
                // Middle: Big Value
                Text(value)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(accentColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                
                Spacer(minLength: 6)
                
                // Bottom row: Subtitle + Badge
                HStack(alignment: .center, spacing: 4) {
                    Text(sub)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    
                    Spacer()
                    
                    Text(badgeText)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(accentBgColor)
                        .clipShape(Capsule())
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 124, maxHeight: 124, alignment: .topLeading)
        }
        .buttonStyle(.plain)
        .doubleBezelCard(
            outerPadding: 2,
            cornerRadius: 18,
            borderColor: accentColor.opacity(0.15),
            outerBgColor: accentBgColor.opacity(0.5)
        )
    }
}
