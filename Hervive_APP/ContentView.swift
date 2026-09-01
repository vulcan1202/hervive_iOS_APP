//
//  ContentView.swift
//  Hervive_APP
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var authService = AuthService.shared
    
    var body: some View {
        Group {
            if authService.isCheckingAuth {
                ZStack {
                    Theme.background
                        .ignoresSafeArea()
                    
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Theme.emerald)
                                .frame(width: 70, height: 70)
                            
                            Image(systemName: "sparkles")
                                .font(.system(size: 32))
                                .foregroundStyle(Theme.surface)
                        }
                        
                        Text("赫琟美學 HERVIVE")
                            .font(.system(size: 20, weight: .black, design: .serif))
                            .foregroundStyle(Theme.emerald)
                            .tracking(2)
                        
                        ProgressView()
                            .tint(Theme.emerald)
                            .padding(.top, 8)
                    }
                }
            } else if authService.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
    }
}

#Preview {
    ContentView()
}
