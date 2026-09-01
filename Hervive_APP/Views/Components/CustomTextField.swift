//
//  CustomTextField.swift
//  Hervive_APP
//

import SwiftUI

public struct CustomTextField: View {
    public let label: String
    @Binding public var text: String
    public var placeholder: String = ""
    public var isSecure: Bool = false
    public var iconName: String? = nil
    public var keyboardType: UIKeyboardType = .default
    
    public init(
        label: String,
        text: Binding<String>,
        placeholder: String = "",
        isSecure: Bool = false,
        iconName: String? = nil,
        keyboardType: UIKeyboardType = .default
    ) {
        self.label = label
        self._text = text
        self.placeholder = placeholder
        self.isSecure = isSecure
        self.iconName = iconName
        self.keyboardType = keyboardType
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.emerald)
            
            HStack(spacing: 10) {
                if let icon = iconName {
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.emeraldLight)
                        .frame(width: 20)
                }
                
                if isSecure {
                    SecureField(placeholder, text: $text)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.textPrimary)
                } else {
                    TextField(placeholder, text: $text)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.textPrimary)
                        .keyboardType(keyboardType)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.borderEmerald, lineWidth: 1)
            )
        }
    }
}
