//
//  DashboardView.swift
//  Hervive_APP
//

import SwiftUI

public struct DashboardView: View {
    @State private var currentMonthRevenue: Double = 0
    @State private var pendingAppointmentsCount: Int = 0
    @State private var todayAppointmentsCount: Int = 0
    @State private var totalInventoryValue: Double = 0
    @State private var isLoading: Bool = true
    @State private var toast: ToastMessage? = nil
    
    // 綁定外部切換 Tab
    @Binding var selectedTab: Int
    
    public init(selectedTab: Binding<Int> = .constant(0)) {
        self._selectedTab = selectedTab
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Top Header
                        BrandHeaderView(
                            title: "早安，系統管理員",
                            subtitle: "掌握門市即時排程、實質履約營收認列與庫存資產"
                        )
                        
                        // 4 Core KPI Stat Cards in Equal 2x2 Grid
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ],
                            spacing: 12
                        ) {
                            StatCardView(
                                title: "本月實質履約營收",
                                value: isLoading ? "計算中..." : Int(currentMonthRevenue).formattedCurrency,
                                sub: "已扣除耗用與退款",
                                iconName: "chart.line.uptrend.xyaxis.circle.fill",
                                badgeText: "營收亮點",
                                accentColor: Theme.emerald,
                                accentBgColor: Theme.successBg
                            ) {
                                selectedTab = 3 // Switch to Finance Tab
                            }
                            
                            StatCardView(
                                title: "本月未完成預約",
                                value: isLoading ? "計算中..." : "\(pendingAppointmentsCount) 組",
                                sub: "待服務與待點收",
                                iconName: "clock.arrow.circlepath",
                                badgeText: "待排班",
                                accentColor: Theme.pending,
                                accentBgColor: Theme.pendingBg
                            ) {
                                selectedTab = 1 // Switch to Appointments Tab
                            }
                            
                            StatCardView(
                                title: "本日新增預約",
                                value: isLoading ? "計算中..." : "\(todayAppointmentsCount) 筆",
                                sub: "今日排程門市總數",
                                iconName: "calendar.badge.plus",
                                badgeText: "今日動態",
                                accentColor: Theme.danger,
                                accentBgColor: Theme.dangerBg
                            ) {
                                selectedTab = 1
                            }
                            
                            StatCardView(
                                title: "產品庫存成本總值",
                                value: isLoading ? "計算中..." : Int(totalInventoryValue).formattedCurrency,
                                sub: "現有商品庫存資產",
                                iconName: "shippingbox.fill",
                                badgeText: "資產庫存",
                                accentColor: Theme.warning,
                                accentBgColor: Theme.warningBg
                            ) {
                                selectedTab = 2 // Switch to Products/Courses Tab
                            }
                        }
                        .padding(.horizontal, 16)
                        
                        // Quick Action Buttons
                        HStack(spacing: 12) {
                            Button {
                                selectedTab = 1
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.seal.fill")
                                    Text("預約點收清單")
                                        .font(.system(size: 13, weight: .bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Theme.emerald)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .shadow(color: Theme.emerald.opacity(0.2), radius: 6, x: 0, y: 3)
                            }
                            
                            Button {
                                selectedTab = 3
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "chart.pie.fill")
                                    Text("財務損益報表")
                                        .font(.system(size: 13, weight: .bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.white)
                                .foregroundStyle(Theme.emerald)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Theme.borderEmerald, lineWidth: 1)
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        
                        // Operating Guidelines & Rules Card
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(spacing: 8) {
                                Image(systemName: "lightbulb.fill")
                                    .foregroundStyle(Theme.emerald)
                                Text("系統營運與會計原則重點提示")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Theme.emerald)
                            }
                            
                            Divider()
                            
                            VStack(spacing: 12) {
                                guideRow(
                                    icon: "dollarsign.circle.fill",
                                    title: "實質履約營收認列",
                                    desc: "顧客購買包套時列入現金流收入，直到顧客到店實際扣堂消費或購買產品時，系統才正式認列為門市營收。",
                                    color: Theme.emerald
                                )
                                
                                guideRow(
                                    icon: "person.crop.circle.badge.clock.fill",
                                    title: "預約與扣堂點收",
                                    desc: "在預約點收頁面確認完成服務後，系統將自動核銷顧客包套並產生異動履歷，確保會員堂數即時同步。",
                                    color: Theme.pending
                                )
                                
                                guideRow(
                                    icon: "cube.box.fill",
                                    title: "進銷存庫存防護",
                                    desc: "所有產品進出庫皆有完整審計履歷，盤點調整不影響財務帳目，且庫存扣減受到防負數嚴格檢驗。",
                                    color: Theme.warning
                                )
                            }
                        }
                        .padding(18)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                }
                .refreshable {
                    await fetchDashboardData()
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await fetchDashboardData()
            }
        }
    }
    
    private func guideRow(icon: String, title: String, desc: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                
                Text(desc)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(2)
            }
        }
    }
    
    private func fetchDashboardData() async {
        isLoading = true
        let now = Date()
        let calendar = Calendar.current
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        
        let monthStart = String(format: "%04d-%02d-01", year, month)
        let range = calendar.range(of: .day, in: .month, for: now)
        let lastDay = range?.count ?? 30
        let monthEnd = String(format: "%04d-%02d-%02d", year, month, lastDay)
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let todayStr = dateFormatter.string(from: now)
        
        async let finTask: APIStandardResponse<FinancialSummary> = APIService.shared.request(
            path: "/api/financial-summary",
            queryParams: ["start_date": monthStart, "end_date": monthEnd]
        )
        async let apptTask: APIStandardResponse<[Appointment]> = APIService.shared.request(
            path: "/api/appointments"
        )
        async let prodTask: APIStandardResponse<[Product]> = APIService.shared.request(
            path: "/api/products"
        )
        
        do {
            let (finRes, apptRes, prodRes) = try await (finTask, apptTask, prodTask)
            
            await MainActor.run {
                if let fin = finRes.data {
                    self.currentMonthRevenue = fin.revenue_recognition?.total_recognized_revenue ?? 0
                }
                
                if let appts = apptRes.data {
                    self.pendingAppointmentsCount = appts.filter { a in
                        a.date >= monthStart && a.date <= monthEnd && (a.status == "pending" || a.status == "confirmed")
                    }.count
                    
                    self.todayAppointmentsCount = appts.filter { a in
                        guard a.status != "cancelled" else { return false }
                        guard let created = a.created_at else { return false }
                        return created.hasPrefix(todayStr)
                    }.count
                }
                
                if let prods = prodRes.data {
                    self.totalInventoryValue = prods.reduce(0) { $0 + ($1.cost_price * Double($1.stock_quantity)) }
                }
                
                self.isLoading = false
            }
        } catch {
            guard !Task.isCancelled && (error as? URLError)?.code != .cancelled && !(error is CancellationError) else {
                await MainActor.run { self.isLoading = false }
                return
            }
            await MainActor.run {
                self.isLoading = false
                self.toast = ToastMessage(message: "載入儀表盤資料失敗: \(error.localizedDescription)", isError: true)
            }
        }
    }
}
