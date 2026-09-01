//
//  BrandHeaderView.swift
//  Hervive_APP
//

import SwiftUI

public struct BrandHeaderView: View {
    public let title: String
    public let subtitle: String?
    public var showNotificationBell: Bool = false
    
    public init(title: String, subtitle: String? = nil, showNotificationBell: Bool = false) {
        self.title = title
        self.subtitle = subtitle
        self.showNotificationBell = showNotificationBell
    }
    
    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption2)
                        .foregroundStyle(Theme.emerald)
                    Text("赫琟美學 HERVIVE")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.emeraldLight)
                        .tracking(1)
                }
                
                Text(title)
                    .font(.system(size: 22, weight: .black, design: .serif))
                    .foregroundStyle(Theme.emerald)
                
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.background.opacity(0.95))
    }
}
