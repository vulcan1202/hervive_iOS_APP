//
//  AnalyticsView.swift
//  Hervive_APP
//

import SwiftUI

public struct AnalyticsView: View {
    @State private var selectedPreset: String = "month" // "week", "month", "quarter", "year"
    @State private var summary: FinancialSummary? = nil
    @State private var revenues: [RevenueRecognition] = []
    @State private var appointments: [Appointment] = []
    @State private var beauticians: [Beautician] = []
    @State private var isLoading: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init() {}
    
    private struct BeauticianPerformanceItem: Identifiable {
        var id: String { name }
        let name: String
        let completedCount: Int
        let totalRevenue: Double
        let isAssigned: Bool
    }
    
    private var beauticianLeaderboard: [BeauticianPerformanceItem] {
        let apptMap = Dictionary(uniqueKeysWithValues: appointments.compactMap { ($0.id, $0) })
        
        // 1. Group revenues by beautician
        var revenueByBeautician: [String: Double] = [:]
        for r in revenues {
            var bName: String? = r.beautician_name
            if bName == nil || bName?.isEmpty == true {
                if let apptId = r.appointment_id, let appt = apptMap[apptId] {
                    bName = appt.beautician_name
                }
            }
            let key = (bName != nil && !bName!.isEmpty) ? bName! : "未指派"
            revenueByBeautician[key, default: 0] += r.amount
        }
        
        // 2. Count completed appointments by beautician
        var completedCountByBeautician: [String: Int] = [:]
        for a in appointments where a.status == "complete" {
            let key = (a.beautician_name != nil && !a.beautician_name!.isEmpty) ? a.beautician_name! : "未指派"
            completedCountByBeautician[key, default: 0] += 1
        }
        
        // 3. Merge all beauticians
        var allNames = Set(beauticians.map { $0.name })
        allNames.formUnion(revenueByBeautician.keys)
        allNames.formUnion(completedCountByBeautician.keys)
        
        return allNames.map { name in
            let isAssigned = (name != "未指派")
            let rev = revenueByBeautician[name] ?? 0
            let count = completedCountByBeautician[name] ?? 0
            return BeauticianPerformanceItem(
                name: name,
                completedCount: count,
                totalRevenue: rev,
                isAssigned: isAssigned
            )
        }
        .filter { $0.totalRevenue > 0 || $0.completedCount > 0 || $0.isAssigned }
        .sorted {
            if $0.isAssigned != $1.isAssigned {
                return $0.isAssigned && !$1.isAssigned
            }
            if $0.totalRevenue == $1.totalRevenue {
                return $0.completedCount > $1.completedCount
            }
            return $0.totalRevenue > $1.totalRevenue
        }
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    BrandHeaderView(
                        title: "數據洞察報告",
                        subtitle: "門市各期實質營收、毛利分析與美容師績效排行榜"
                    )
                    
                    // Preset Period Picker
                    Picker("統計期間", selection: $selectedPreset) {
                        Text("本週週報").tag("week")
                        Text("本月月報").tag("month")
                        Text("本季季報").tag("quarter")
                        Text("年度報表").tag("year")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)
                    .onChange(of: selectedPreset) { _, _ in
                        Task { await fetchAnalyticsData() }
                    }
                    
                    if isLoading && summary == nil {
                        Spacer()
                        ProgressView("計算商業數據分析中...")
                            .tint(Theme.emerald)
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 16) {
                                // 1. Core Revenue & Profit Card
                                VStack(alignment: .leading, spacing: 14) {
                                    HStack {
                                        Text("實質營收與毛利總覽")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(Theme.emerald)
                                        Spacer()
                                        StatusBadgeView(
                                            text: "毛利率 \(Int(summary?.revenue_recognition?.gross_margin_percent ?? 0))%",
                                            color: Theme.emerald,
                                            bgColor: Theme.successBg
                                        )
                                    }
                                    
                                    Divider()
                                    
                                    HStack(spacing: 12) {
                                        kpiColumn(
                                            title: "實質認列營收",
                                            value: Int(summary?.revenue_recognition?.total_recognized_revenue ?? 0).formattedCurrency,
                                            color: Theme.emerald
                                        )
                                        kpiColumn(
                                            title: "預估耗材成本",
                                            value: Int(summary?.revenue_recognition?.estimated_total_cost ?? 0).formattedCurrency,
                                            color: Theme.warning
                                        )
                                        kpiColumn(
                                            title: "認列實質毛利",
                                            value: Int(summary?.revenue_recognition?.recognized_gross_profit ?? 0).formattedCurrency,
                                            color: Theme.success
                                        )
                                    }
                                }
                                .padding(16)
                                .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                                
                                // 2. Revenue Sources Breakdown Card
                                VStack(alignment: .leading, spacing: 14) {
                                    Text("營收來源結構分析")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                    
                                    Divider()
                                    
                                    let courseRev = summary?.revenue_recognition?.course_usage_revenue ?? 0
                                    let prodRev = summary?.revenue_recognition?.product_sale_revenue ?? 0
                                    let total = max(1, courseRev + prodRev)
                                    let coursePercent = Int((courseRev / total) * 100)
                                    let prodPercent = 100 - coursePercent
                                    
                                    VStack(spacing: 10) {
                                        HStack {
                                            HStack(spacing: 6) {
                                                Circle().fill(Theme.emerald).frame(width: 8, height: 8)
                                                Text("課程到店履約")
                                                    .font(.system(size: 13, weight: .medium))
                                            }
                                            Spacer()
                                            Text("\(Int(courseRev).formattedCurrency) (\(coursePercent)%)")
                                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        }
                                        
                                        HStack {
                                            HStack(spacing: 6) {
                                                Circle().fill(Theme.warning).frame(width: 8, height: 8)
                                                Text("商品零售銷售")
                                                    .font(.system(size: 13, weight: .medium))
                                            }
                                            Spacer()
                                            Text("\(Int(prodRev).formattedCurrency) (\(prodPercent)%)")
                                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        }
                                        
                                        // Visual Progress Bar
                                        GeometryReader { geo in
                                            HStack(spacing: 2) {
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(Theme.emerald)
                                                    .frame(width: geo.size.width * CGFloat(coursePercent) / 100.0)
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(Theme.warning)
                                            }
                                        }
                                        .frame(height: 8)
                                    }
                                }
                                .padding(16)
                                .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                                
                                // 3. Beauticians Performance Ranking
                                beauticiansPerformanceSection
                            }
                            .padding(16)
                        }
                        .refreshable {
                            await fetchAnalyticsData()
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await fetchAnalyticsData()
            }
        }
    }
    
    private func kpiColumn(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Theme.textSecondary)
            Text(value)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var beauticiansPerformanceSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("美容師團隊實質服務業績")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.emerald)
                Spacer()
                Text("排行榜")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
            }
            
            Divider()
            
            let leaderboard = beauticianLeaderboard
            
            if leaderboard.isEmpty {
                Text("此期間尚無美容師服務紀錄")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(leaderboard.enumerated()), id: \.element.id) { index, item in
                    HStack(spacing: 12) {
                        // Rank Badge
                        ZStack {
                            Circle()
                                .fill(rankColor(index, isAssigned: item.isAssigned))
                                .frame(width: 28, height: 28)
                            
                            Text(rankText(index, isAssigned: item.isAssigned))
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(item.isAssigned && index < 3 ? .white : Theme.textSecondary)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(item.name)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(item.isAssigned ? Theme.textPrimary : Theme.textMuted)
                                
                                if !item.isAssigned {
                                    Text("待指定")
                                        .font(.system(size: 10))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Theme.surface)
                                        .foregroundStyle(Theme.textMuted)
                                        .clipShape(Capsule())
                                }
                            }
                            
                            Text("已履約服務: \(item.completedCount) 次")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        
                        Spacer()
                        
                        Text(Int(item.totalRevenue).formattedCurrency)
                            .font(.system(size: 16, weight: .black, design: .monospaced))
                            .foregroundStyle(item.totalRevenue > 0 ? Theme.emerald : Theme.textMuted)
                    }
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                }
            }
        }
        .padding(16)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
    }
    
    private func rankColor(_ index: Int, isAssigned: Bool) -> Color {
        guard isAssigned else { return Theme.surface }
        switch index {
        case 0: return Color(red: 0.85, green: 0.65, blue: 0.13) // Gold
        case 1: return Color(red: 0.6, green: 0.65, blue: 0.7) // Silver
        case 2: return Color(red: 0.75, green: 0.5, blue: 0.3) // Bronze
        default: return Theme.surface
        }
    }
    
    private func rankText(_ index: Int, isAssigned: Bool) -> String {
        guard isAssigned else { return "-" }
        return "\(index + 1)"
    }
    
    private func fetchAnalyticsData() async {
        isLoading = true
        let calendar = Calendar.current
        let today = Date()
        let year = calendar.component(.year, from: today)
        let month = calendar.component(.month, from: today)
        
        var startStr = ""
        var endStr = ""
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        switch selectedPreset {
        case "week":
            let weekday = calendar.component(.weekday, from: today)
            let diffToMon = (weekday == 1 ? -6 : 2 - weekday)
            if let mon = calendar.date(byAdding: .day, value: diffToMon, to: today),
               let sun = calendar.date(byAdding: .day, value: 6, to: mon) {
                startStr = formatter.string(from: mon)
                endStr = formatter.string(from: sun)
            }
        case "month":
            startStr = String(format: "%04d-%02d-01", year, month)
            let lastDay = calendar.range(of: .day, in: .month, for: today)?.count ?? 30
            endStr = String(format: "%04d-%02d-%02d", year, month, lastDay)
        case "quarter":
            let qMonth = (month - 1) / 3 * 3 + 1
            startStr = String(format: "%04d-%02d-01", year, qMonth)
            let endQMonth = qMonth + 2
            let lastDay = 30
            endStr = String(format: "%04d-%02d-%02d", year, endQMonth, lastDay)
        case "year":
            startStr = "\(year)-01-01"
            endStr = "\(year)-12-31"
        default:
            break
        }

        // 轉為 let 常數，避免在併發 async let 中捕獲 var
        let start = startStr
        let end = endStr

        async let finTask: APIStandardResponse<FinancialSummary> = APIService.shared.request(
            path: "/api/financial-summary",
            queryParams: ["start_date": start, "end_date": end]
        )
        async let revTask: APIStandardResponse<[RevenueRecognition]> = APIService.shared.request(
            path: "/api/revenue-recognitions",
            queryParams: ["start_date": start, "end_date": end]
        )
        async let apptTask: APIStandardResponse<[Appointment]> = APIService.shared.request(
            path: "/api/appointments"
        )
        async let beauTask: APIStandardResponse<[Beautician]> = APIService.shared.request(
            path: "/api/beauticians"
        )
        
        do {
            let (finRes, revRes, apptRes, beauRes) = try await (finTask, revTask, apptTask, beauTask)
            await MainActor.run {
                self.summary = finRes.data
                self.revenues = (revRes.data ?? []).filter { $0.date >= start && $0.date <= end }
                self.appointments = (apptRes.data ?? []).filter { $0.date >= start && $0.date <= end }
                self.beauticians = beauRes.data ?? []
                self.isLoading = false
            }
        } catch {
            guard !Task.isCancelled && (error as? URLError)?.code != .cancelled && !(error is CancellationError) else {
                await MainActor.run { self.isLoading = false }
                return
            }
            await MainActor.run {
                self.isLoading = false
                self.toast = ToastMessage(message: "載入失敗: \(error.localizedDescription)", isError: true)
            }
        }
    }
}
