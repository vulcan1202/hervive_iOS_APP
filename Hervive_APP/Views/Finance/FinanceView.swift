//
//  FinanceView.swift
//  Hervive_APP
//

import SwiftUI

public struct FinanceView: View {
    @State private var selectedTab: String = "cash_flow" // "cash_flow", "revenue"
    @State private var cashTransactions: [CashTransaction] = []
    @State private var revenueRecognitions: [RevenueRecognition] = []
    @State private var summary: FinancialSummary? = nil
    
    // Filter & Search
    @State private var searchText: String = ""
    @State private var selectedTypeFilter: String = "all" // "all", "income", "expense" / "all", "course", "product"
    
    // Month navigation
    @State private var currentMonthDate: Date = Date()
    @State private var isLoading: Bool = false
    @State private var toast: ToastMessage? = nil
    
    // Sheet & Alert States
    @State private var showAddCashSheet: Bool = false
    @State private var editingCashTransaction: CashTransaction? = nil
    @State private var transactionToDelete: CashTransaction? = nil
    @State private var showDeleteAlert: Bool = false
    
    public init() {}
    
    private var monthDisplayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy 年 MM 月"
        return formatter.string(from: currentMonthDate)
    }
    
    private var monthRangeStrings: (start: String, end: String) {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: currentMonthDate)
        let month = calendar.component(.month, from: currentMonthDate)
        let startStr = String(format: "%04d-%02d-01", year, month)
        let range = calendar.range(of: .day, in: .month, for: currentMonthDate)
        let lastDay = range?.count ?? 30
        let endStr = String(format: "%04d-%02d-%02d", year, month, lastDay)
        return (startStr, endStr)
    }
    
    public var filteredCashTransactions: [CashTransaction] {
        return cashTransactions.filter { t in
            // 1. Type Filter
            if selectedTypeFilter != "all" && t.type != selectedTypeFilter {
                return false
            }
            // 2. Search Text
            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
                let cat = t.category.lowercased()
                let desc = (t.description ?? "").lowercased()
                let pay = t.payment_method.lowercased()
                let client = (t.client_name ?? "").lowercased()
                if !cat.contains(q) && !desc.contains(q) && !pay.contains(q) && !client.contains(q) {
                    return false
                }
            }
            return true
        }.sorted { $0.date > $1.date }
    }
    
    public var filteredRevenueRecognitions: [RevenueRecognition] {
        return revenueRecognitions.filter { r in
            // 1. Type Filter
            if selectedTypeFilter == "course" && !r.isCourse { return false }
            if selectedTypeFilter == "product" && r.isCourse { return false }
            
            // 2. Search Text
            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
                let title = r.displaySourceTitle.lowercased()
                let client = (r.client_name ?? "").lowercased()
                let beau = (r.beautician_name ?? "").lowercased()
                let desc = (r.description ?? "").lowercased()
                if !title.contains(q) && !client.contains(q) && !beau.contains(q) && !desc.contains(q) {
                    return false
                }
            }
            return true
        }.sorted { $0.date > $1.date }
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    BrandHeaderView(
                        title: "財務收支與營收認列",
                        subtitle: "門市現金流收支記帳、備註明細管理與實際履約營收認列"
                    )
                    
                    // Month Selector Bar
                    HStack {
                        Button {
                            changeMonth(by: -1)
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.emerald)
                                .padding(7)
                                .background(Theme.surface)
                                .clipShape(Circle())
                        }
                        
                        Spacer()
                        
                        HStack(spacing: 6) {
                            Image(systemName: "calendar")
                                .foregroundStyle(Theme.emerald)
                            Text(monthDisplayString)
                                .font(.system(size: 16, weight: .black))
                                .foregroundStyle(Theme.emerald)
                        }
                        
                        Spacer()
                        
                        Button {
                            changeMonth(by: 1)
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.emerald)
                                .padding(7)
                                .background(Theme.surface)
                                .clipShape(Circle())
                        }
                        
                        Button {
                            currentMonthDate = Date()
                            Task { await fetchFinancialData() }
                        } label: {
                            Text("本月")
                                .font(.system(size: 11, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Theme.emerald)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    
                    // Segmented Tabs
                    Picker("分頁", selection: $selectedTab) {
                        Text("現金收支明細 (\(cashTransactions.count))").tag("cash_flow")
                        Text("實質履約營收 (\(revenueRecognitions.count))").tag("revenue")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Color.white)
                    .onChange(of: selectedTab) { _, _ in
                        selectedTypeFilter = "all"
                    }
                    
                    // Search & Filter Bar
                    VStack(spacing: 6) {
                        SearchBarView(
                            text: $searchText,
                            placeholder: selectedTab == "cash_flow" ? "搜尋類別、備註說明、支付方式..." : "搜尋課程、產品、美容師或顧客..."
                        )
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                if selectedTab == "cash_flow" {
                                    filterTabPill(title: "全部收支", key: "all")
                                    filterTabPill(title: "現金收入", key: "income")
                                    filterTabPill(title: "門市支出", key: "expense")
                                } else {
                                    filterTabPill(title: "全部認列", key: "all")
                                    filterTabPill(title: "課程履約", key: "course")
                                    filterTabPill(title: "產品銷售", key: "product")
                                }
                            }
                            .padding(.horizontal, 2)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)
                    
                    ScrollView {
                        VStack(spacing: 16) {
                            // Financial Summary Cards
                            summaryCardsSection
                            
                            // Tab Content
                            if selectedTab == "cash_flow" {
                                cashFlowSection
                            } else {
                                revenueSection
                            }
                        }
                        .padding(16)
                    }
                    .refreshable {
                        await fetchFinancialData()
                    }
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await fetchFinancialData()
            }
            .sheet(isPresented: $showAddCashSheet) {
                AddCashTransactionSheet(transaction: nil) {
                    Task { await fetchFinancialData() }
                }
            }
            .sheet(item: $editingCashTransaction) { tx in
                AddCashTransactionSheet(transaction: tx) {
                    Task { await fetchFinancialData() }
                }
            }
            .alert("刪除收支紀錄", isPresented: $showDeleteAlert, presenting: transactionToDelete) { tx in
                Button("確定刪除", role: .destructive) {
                    deleteCashTransaction(tx)
                }
                Button("取消", role: .cancel) {}
            } message: { tx in
                Text("確定要刪除「\(tx.category) - \(Int(tx.amount).formattedCurrency)」的收支紀錄嗎？")
            }
        }
    }
    
    private func filterTabPill(title: String, key: String) -> some View {
        let isSelected = selectedTypeFilter == key
        return Button {
            selectedTypeFilter = key
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(isSelected ? Theme.emerald : Theme.surface)
                .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(isSelected ? Theme.emerald : Theme.border, lineWidth: 1)
                )
        }
    }
    
    // MARK: - Summary Cards Section
    
    private var summaryCardsSection: some View {
        VStack(spacing: 10) {
            if selectedTab == "cash_flow" {
                HStack(spacing: 8) {
                    summaryItem(
                        title: "總現金收入",
                        value: Int(summary?.cash_flow?.total_income ?? 0).formattedCurrency,
                        color: Theme.emerald,
                        bgColor: Theme.successBg
                    )
                    summaryItem(
                        title: "總門市支出",
                        value: Int(summary?.cash_flow?.total_expense ?? 0).formattedCurrency,
                        color: Theme.danger,
                        bgColor: Theme.dangerBg
                    )
                    summaryItem(
                        title: "淨現金流",
                        value: Int(summary?.cash_flow?.net_cash_flow ?? 0).formattedCurrency,
                        color: (summary?.cash_flow?.net_cash_flow ?? 0) >= 0 ? Theme.success : Theme.danger,
                        bgColor: Theme.surface
                    )
                }
            } else {
                HStack(spacing: 8) {
                    summaryItem(
                        title: "實質認列營收",
                        value: Int(summary?.revenue_recognition?.total_recognized_revenue ?? 0).formattedCurrency,
                        color: Theme.emerald,
                        bgColor: Theme.successBg
                    )
                    summaryItem(
                        title: "耗材預估成本",
                        value: Int(summary?.revenue_recognition?.estimated_total_cost ?? 0).formattedCurrency,
                        color: Theme.warning,
                        bgColor: Theme.warningBg
                    )
                    summaryItem(
                        title: "認列毛利",
                        value: Int(summary?.revenue_recognition?.recognized_gross_profit ?? 0).formattedCurrency,
                        color: Theme.success,
                        bgColor: Theme.surface
                    )
                }
            }
        }
    }
    
    private func summaryItem(title: String, value: String, color: Color, bgColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.2), lineWidth: 1))
    }
    
    // MARK: - Cash Flow Section
    
    private var cashFlowSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text("現金收支明細清單")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.emerald)
                Spacer()
                Button {
                    showAddCashSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("登記收支")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.emerald)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .shadow(color: Theme.emerald.opacity(0.2), radius: 4, x: 0, y: 2)
                }
            }
            
            if filteredCashTransactions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 36))
                        .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                    Text("查無符合篩選條件的收支明細")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(32)
                .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredCashTransactions) { t in
                        cashTransactionCard(t)
                    }
                }
            }
        }
    }
    
    private func cashTransactionCard(_ t: CashTransaction) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // 1. Header: Type Badge, Category, Date, Amount & Actions
            HStack(alignment: .center) {
                HStack(spacing: 6) {
                    StatusBadgeView(
                        text: t.parsedType.title,
                        color: t.parsedType.color,
                        bgColor: t.parsedType.color.opacity(0.12)
                    )
                    Text(t.category)
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(Theme.textPrimary)
                }
                
                Spacer()
                
                Text("\(t.type == "income" ? "+" : "-")\(Int(t.amount).formattedCurrency)")
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .foregroundStyle(t.type == "income" ? Theme.emerald : Theme.danger)
            }
            
            // 2. Metadata tags: Date, Payment Method, Client
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.textMuted)
                    Text(t.date)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                }
                
                HStack(spacing: 4) {
                    Image(systemName: "creditcard")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.textMuted)
                    Text(t.payment_method)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textSecondary)
                }
                
                if let client = t.client_name, !client.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.emerald)
                        Text(client)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.emerald)
                    }
                }
                
                Spacer()
            }
            
            // 3. 🌟 Enhanced Notes & Description Section (Structured bubble box)
            if let desc = t.description, !desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "note.text")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.emerald)
                        .padding(.top, 2)
                    
                    Text(desc)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textPrimary)
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(10)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.border, lineWidth: 1)
                )
            }
            
            Divider()
            
            // 4. Action Buttons Footer: Edit & Delete
            HStack(spacing: 8) {
                Spacer()
                
                Button {
                    editingCashTransaction = t
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                        Text("編輯")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.emerald)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.borderEmerald, lineWidth: 1))
                }
                
                Button {
                    transactionToDelete = t
                    showDeleteAlert = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                        Text("刪除")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.dangerBg)
                    .foregroundStyle(Theme.danger)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - Revenue Section
    
    private var revenueSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text("實質營收認列清單")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.emerald)
                Spacer()
            }
            
            if filteredRevenueRecognitions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 36))
                        .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                    Text("查無符合篩選條件的實質營收認列項目")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(32)
                .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredRevenueRecognitions) { r in
                        revenueRecognitionCard(r)
                    }
                }
            }
        }
    }
    
    private func revenueRecognitionCard(_ r: RevenueRecognition) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                HStack(spacing: 6) {
                    StatusBadgeView(
                        text: r.isCourse ? "課程履約" : "產品銷售",
                        color: r.isCourse ? Theme.emerald : Theme.warning,
                        bgColor: (r.isCourse ? Theme.emerald : Theme.warning).opacity(0.12)
                    )
                    Text(r.displaySourceTitle)
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(Theme.textPrimary)
                }
                
                Spacer()
                
                Text(Int(r.amount).formattedCurrency)
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.emerald)
            }
            
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.textMuted)
                    Text(r.date)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                }
                
                if let client = r.client_name, !client.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.emerald)
                        Text(client)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.emerald)
                    }
                }
                
                if let beau = r.beautician_name, !beau.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.warning)
                        Text("美容師: \(beau)")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Spacer()
            }
            
            if let desc = r.description, !desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "note.text")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.emerald)
                        .padding(.top, 2)
                    
                    Text(desc)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textPrimary)
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(10)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.border, lineWidth: 1)
                )
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    private func changeMonth(by offset: Int) {
        if let newDate = Calendar.current.date(byAdding: .month, value: offset, to: currentMonthDate) {
            currentMonthDate = newDate
            Task { await fetchFinancialData() }
        }
    }
    
    private func fetchFinancialData() async {
        isLoading = true
        let range = monthRangeStrings
        
        async let finTask: APIStandardResponse<FinancialSummary> = APIService.shared.request(
            path: "/api/financial-summary",
            queryParams: ["start_date": range.start, "end_date": range.end]
        )
        async let cashTask: APIStandardResponse<[CashTransaction]> = APIService.shared.request(
            path: "/api/cash-transactions",
            queryParams: ["start_date": range.start, "end_date": range.end]
        )
        async let revTask: APIStandardResponse<[RevenueRecognition]> = APIService.shared.request(
            path: "/api/revenue-recognitions"
        )
        
        do {
            let (finRes, cashRes, revRes) = try await (finTask, cashTask, revTask)
            await MainActor.run {
                self.summary = finRes.data
                self.cashTransactions = cashRes.data ?? []
                self.revenueRecognitions = (revRes.data ?? []).filter { $0.date >= range.start && $0.date <= range.end }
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
    
    private func deleteCashTransaction(_ tx: CashTransaction) {
        guard let id = tx.id else { return }
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/cash-transactions",
                    method: "DELETE",
                    queryParams: ["id": String(id)]
                )
                await fetchFinancialData()
                await MainActor.run {
                    toast = ToastMessage(message: "已刪除收支紀錄")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
}
