//
//  ToastView.swift
//  Hervive_APP
//

import SwiftUI

public struct ToastMessage: Equatable {
    public let message: String
    public let isError: Bool
    
    public init(message: String, isError: Bool = false) {
        self.message = message
        self.isError = isError
    }
}

public struct ToastModifier: ViewModifier {
    @Binding public var toast: ToastMessage?
    
    public func body(content: Content) -> some View {
        ZStack {
            content
            
            if let toast = toast {
                VStack {
                    HStack(spacing: 10) {
                        Image(systemName: toast.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(toast.isError ? Theme.danger : Theme.success)
                        
                        Text(toast.message)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Theme.emeraldDark)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(toast.isError ? Theme.danger.opacity(0.4) : Theme.success.opacity(0.4), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    
                    Spacer()
                }
                .zIndex(999)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                        withAnimation {
                            self.toast = nil
                        }
                    }
                }
            }
        }
    }
}

public extension View {
    func toast(message: Binding<ToastMessage?>) -> some View {
        self.modifier(ToastModifier(toast: message))
    }
}
