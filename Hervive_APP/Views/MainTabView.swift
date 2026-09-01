//
//  MainTabView.swift
//  Hervive_APP
//

import SwiftUI

public struct MainTabView: View {
    @State private var selectedTab: Int = 0
    @ObservedObject var authService = AuthService.shared
    
    // Sub-segment states for unified tabs
    @State private var appointmentSubTab: Int = 0 // 0: 預約清單, 1: 已完成履約, 2: 行事曆
    @State private var businessSubTab: Int = 0 // 0: 課程包堂, 1: 產品進銷存
    @State private var financeSubTab: Int = 0 // 0: 財務收支, 1: 數據洞察
    
    public init() {}
    
    public var body: some View {
        TabView(selection: $selectedTab) {
            // Tab 0: Dashboard
            DashboardView(selectedTab: $selectedTab)
                .tabItem {
                    Label("儀表盤", systemImage: "chart.line.uptrend.xyaxis.circle.fill")
                }
                .tag(0)
            
            // Tab 1: Appointments Hub (預約、履約、行事曆)
            NavigationStack {
                VStack(spacing: 0) {
                    Picker("預約功能", selection: $appointmentSubTab) {
                        Text("預約管理").tag(0)
                        Text("已完成履約").tag(1)
                        Text("排程行事曆").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    
                    if appointmentSubTab == 0 {
                        AppointmentsView()
                    } else if appointmentSubTab == 1 {
                        CompletedAppointmentsView()
                    } else {
                        CalendarView()
                    }
                }
            }
            .tabItem {
                Label("預約排程", systemImage: "calendar.badge.clock")
            }
            .tag(1)
            
            // Tab 2: Business Hub (課程包堂、產品進銷存)
            NavigationStack {
                VStack(spacing: 0) {
                    Picker("業務管理", selection: $businessSubTab) {
                        Text("課程與會員包堂").tag(0)
                        Text("產品與進銷存").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    
                    if businessSubTab == 0 {
                        CoursesView()
                    } else {
                        ProductsView()
                    }
                }
            }
            .tabItem {
                Label("課程產品", systemImage: "leaf.fill")
            }
            .tag(2)
            
            // Tab 3: Finance & Analytics Hub (財務收支、數據洞察)
            NavigationStack {
                VStack(spacing: 0) {
                    Picker("財務報表", selection: $financeSubTab) {
                        Text("財務收支營收").tag(0)
                        Text("數據洞察報告").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    
                    if financeSubTab == 0 {
                        FinanceView()
                    } else {
                        AnalyticsView()
                    }
                }
            }
            .tabItem {
                Label("財務分析", systemImage: "banknote.fill")
            }
            .tag(3)
            
            // Tab 4: Settings Hub
            SettingsView()
                .tabItem {
                    Label("系統設定", systemImage: "gearshape.fill")
                }
                .tag(4)
        }
        .tint(Theme.emerald)
        .onReceive(NotificationService.shared.$navigateTarget) { target in
            guard let target = target else { return }
            switch target {
            case .appointments:
                selectedTab = 1
                appointmentSubTab = 0 // 精準導向「預約管理」
            case .finance:
                selectedTab = 3
                financeSubTab = 0
            }
            NotificationService.shared.navigateTarget = nil
        }
    }
}
