//
//  ProductsView.swift
//  Hervive_APP
//

import SwiftUI

public struct ProductsView: View {
    @State private var products: [Product] = []
    @State private var transactions: [InventoryTransaction] = []
    @State private var selectedTab: String = "products" // "products", "transactions"
    @State private var searchText: String = ""
    @State private var selectedTypeFilter: String = "all"
    
    // Transactions Date Filter state
    @State private var selectedTxDatePreset: String = "all" // "all", "today", "yesterday", "this_week", "this_month", "custom"
    @State private var customTxStartDate: Date = Date()
    @State private var customTxEndDate: Date = Date()
    
    @State private var isLoading: Bool = false
    @State private var toast: ToastMessage? = nil
    
    // Sheets state
    @State private var showAddProductSheet: Bool = false
    @State private var editingProduct: Product? = nil
    @State private var transactingProduct: Product? = nil
    @State private var historyProduct: Product? = nil
    @State private var productToDelete: Product? = nil
    @State private var showDeleteAlert: Bool = false
    @State private var transactionToDelete: InventoryTransaction? = nil
    @State private var showDeleteTxAlert: Bool = false
    @State private var editingTransaction: InventoryTransaction? = nil
    
    public init() {}
    
    private var txDateFilterRange: (start: String?, end: String?) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedTxDatePreset {
        case "today":
            let s = formatter.string(from: now)
            return (s, s)
        case "yesterday":
            if let yest = calendar.date(byAdding: .day, value: -1, to: now) {
                let s = formatter.string(from: yest)
                return (s, s)
            }
            return (nil, nil)
        case "this_week":
            guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: now) else { return (nil, nil) }
            let s = formatter.string(from: weekInterval.start)
            let endDay = calendar.date(byAdding: .day, value: 6, to: weekInterval.start) ?? weekInterval.end
            let e = formatter.string(from: endDay)
            return (s, e)
        case "this_month":
            guard let monthInterval = calendar.dateInterval(of: .month, for: now) else { return (nil, nil) }
            let s = formatter.string(from: monthInterval.start)
            let endDay = calendar.date(byAdding: .day, value: -1, to: monthInterval.end) ?? monthInterval.end
            let e = formatter.string(from: endDay)
            return (s, e)
        case "custom":
            let s = formatter.string(from: customTxStartDate)
            let e = formatter.string(from: customTxEndDate)
            return (min(s, e), max(s, e))
        default:
            return (nil, nil)
        }
    }
    
    public var filteredProducts: [Product] {
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return products
        }
        let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
        return products.filter { $0.name.lowercased().contains(q) }
    }
    
    public var filteredTransactions: [InventoryTransaction] {
        return transactions.filter { t in
            // 1. Type filter
            if selectedTypeFilter != "all" && t.type != selectedTypeFilter {
                return false
            }
            
            // 2. Date Range filter
            let (startD, endD) = txDateFilterRange
            let txDate = String(t.date.prefix(10))
            if let s = startD, !s.isEmpty {
                if txDate < s { return false }
            }
            if let e = endD, !e.isEmpty {
                if txDate > e { return false }
            }
            
            // 3. Keyword Search
            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
                let pName = (t.product_name ?? "").lowercased()
                let desc = (t.description ?? "").lowercased()
                let client = (t.client_name ?? "").lowercased()
                if !pName.contains(q) && !desc.contains(q) && !client.contains(q) {
                    return false
                }
            }
            return true
        }.sorted { ($0.date) > ($1.date) }
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    BrandHeaderView(
                        title: "產品與進銷存",
                        subtitle: "門市商品庫存盤點、進出庫異動履歷與審計"
                    )
                    
                    // Segmented Tabs
                    Picker("分頁", selection: $selectedTab) {
                        Text("商品目錄 (\(products.count))").tag("products")
                        Text("庫存異動紀錄 (\(transactions.count))").tag("transactions")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    
                    // Search & Actions Bar
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            SearchBarView(text: $searchText, placeholder: selectedTab == "products" ? "搜尋商品名稱..." : "搜尋異動備註、商品或顧客...")
                            
                            if selectedTab == "products" {
                                Button {
                                    showAddProductSheet = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(Theme.emerald)
                                }
                            } else {
                                Button {
                                    transactingProduct = products.first
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(Theme.emerald)
                                }
                            }
                        }
                        
                        if selectedTab == "transactions" {
                            // Type filter tabs
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    filterTypeButton(title: "全部類型", key: "all")
                                    filterTypeButton(title: "進貨 (Purchase)", key: "purchase")
                                    filterTypeButton(title: "銷售 (Sale)", key: "sale")
                                    filterTypeButton(title: "耗用 (Usage)", key: "usage")
                                    filterTypeButton(title: "盤點 (Adjustment)", key: "adjustment")
                                }
                                .padding(.horizontal, 2)
                            }
                            
                            // Date filter tabs
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    HStack(spacing: 3) {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 10))
                                        Text("異動日:")
                                            .font(.system(size: 11, weight: .bold))
                                    }
                                    .foregroundStyle(Theme.textSecondary)
                                    .padding(.trailing, 2)
                                    
                                    txDatePresetButton(title: "全部日期", key: "all")
                                    txDatePresetButton(title: "今天", key: "today")
                                    txDatePresetButton(title: "昨天", key: "yesterday")
                                    txDatePresetButton(title: "本週", key: "this_week")
                                    txDatePresetButton(title: "本月", key: "this_month")
                                    txDatePresetButton(title: "自訂區間", key: "custom")
                                }
                                .padding(.horizontal, 2)
                            }
                            
                            // Custom Date Pickers Bar (when custom is selected)
                            if selectedTxDatePreset == "custom" {
                                HStack(spacing: 8) {
                                    DatePicker("", selection: $customTxStartDate, displayedComponents: .date)
                                        .labelsHidden()
                                        .tint(Theme.emerald)
                                    
                                    Text("至")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(Theme.textSecondary)
                                    
                                    DatePicker("", selection: $customTxEndDate, displayedComponents: .date)
                                        .labelsHidden()
                                        .tint(Theme.emerald)
                                    
                                    Spacer()
                                    
                                    Button {
                                        selectedTxDatePreset = "all"
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(Theme.textMuted)
                                            .font(.system(size: 14))
                                    }
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Theme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)
                    
                    // Content
                    if isLoading && products.isEmpty {
                        Spacer()
                        ProgressView("載入商品資料中...")
                            .tint(Theme.emerald)
                        Spacer()
                    } else if selectedTab == "products" {
                        productsList
                    } else {
                        transactionsList
                    }
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await fetchProductsAndTransactions()
            }
            .sheet(isPresented: $showAddProductSheet) {
                ProductEditSheet(product: nil) {
                    Task { await fetchProductsAndTransactions() }
                }
            }
            .sheet(item: $editingProduct) { p in
                ProductEditSheet(product: p) {
                    Task { await fetchProductsAndTransactions() }
                }
            }
            .sheet(item: $transactingProduct) { p in
                InventoryTransactionSheet(products: products, preselectedProductId: p.id) {
                    Task { await fetchProductsAndTransactions() }
                }
            }
            .sheet(item: $historyProduct) { p in
                ProductHistorySheet(product: p)
            }
            .sheet(item: $editingTransaction) { t in
                InventoryTransactionSheet(products: products, editTransaction: t) {
                    Task { await fetchProductsAndTransactions() }
                }
            }
            .alert("刪除商品", isPresented: $showDeleteAlert, presenting: productToDelete) { p in
                Button("確定刪除", role: .destructive) {
                    deleteProduct(p)
                }
                Button("取消", role: .cancel) {}
            } message: { p in
                Text("確定要從系統中移除「\(p.name)」嗎？")
            }
            .alert("刪除異動紀錄", isPresented: $showDeleteTxAlert, presenting: transactionToDelete) { t in
                Button("確定刪除", role: .destructive) {
                    deleteTransaction(t)
                }
                Button("取消", role: .cancel) {}
            } message: { t in
                Text("確定要刪除「\(t.product_name ?? "商品")」這筆 \(t.parsedType.title) 紀錄嗎？\n庫存數量與關聯財務帳目將會同步回滾還原。")
            }
        }
    }
    
    // MARK: - Products List
    
    private var productsList: some View {
        ScrollView {
            if filteredProducts.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "shippingbox")
                        .font(.system(size: 44))
                        .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                    Text("查無符合條件的商品")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 60)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredProducts) { p in
                        productCard(p)
                    }
                }
                .padding(16)
            }
        }
        .refreshable {
            await fetchProductsAndTransactions()
        }
    }
    
    private func productCard(_ p: Product) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name)
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(Theme.emerald)
                    
                    HStack(spacing: 8) {
                        Text("成本: \(Int(p.cost_price).formattedCurrency)")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textSecondary)
                        Text("售價: \(Int(p.selling_price).formattedCurrency)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(p.stock_quantity)")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(p.stock_quantity > 5 ? Theme.emerald : (p.stock_quantity > 0 ? Theme.warning : Theme.danger))
                    Text("庫存數量")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.textMuted)
                }
            }
            
            Divider()
            
            HStack(spacing: 8) {
                Button {
                    transactingProduct = p
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.left.arrow.right")
                        Text("登記異動")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.emerald.opacity(0.1))
                    .foregroundStyle(Theme.emerald)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                Button {
                    historyProduct = p
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.arrow.circlepath")
                        Text("歷史履歷")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.textSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                Spacer()
                
                Button {
                    editingProduct = p
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .padding(7)
                        .background(Theme.surface)
                        .clipShape(Circle())
                }
                
                Button {
                    productToDelete = p
                    showDeleteAlert = true
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.danger)
                        .padding(7)
                        .background(Theme.dangerBg)
                        .clipShape(Circle())
                }
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - Transactions List
    
    private var transactionsList: some View {
        ScrollView {
            if filteredTransactions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 44))
                        .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                    Text("查無符合篩選條件的庫存異動紀錄")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 60)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(filteredTransactions) { t in
                        transactionRow(t)
                    }
                }
                .padding(16)
            }
        }
        .refreshable {
            await fetchProductsAndTransactions()
        }
    }
    
    private func transactionRow(_ t: InventoryTransaction) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    StatusBadgeView(
                        text: t.parsedType.title,
                        color: t.parsedType.color,
                        bgColor: t.parsedType.color.opacity(0.1)
                    )
                    Text(t.product_name ?? "商品")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                
                HStack(spacing: 6) {
                    Text(t.date)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.textMuted)
                    if let client = t.client_name, !client.isEmpty {
                        Text("· 顧客: \(client)")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    if let desc = t.description, !desc.isEmpty {
                        Text("· \(desc)")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            
            Spacer()
            
            HStack(spacing: 10) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(t.displayQuantity)
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundStyle(t.quantityColor)
                    
                    let priceInt = Int(t.unit_price)
                    Text(priceInt.formattedCurrency)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.textMuted)
                }
                
                HStack(spacing: 6) {
                    Button {
                        editingTransaction = t
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(7)
                            .background(Theme.surface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    
                    Button {
                        transactionToDelete = t
                        showDeleteTxAlert = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.danger.opacity(0.85))
                            .padding(7)
                            .background(Theme.danger.opacity(0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
    }
    
    private func filterTypeButton(title: String, key: String) -> some View {
        let isSelected = selectedTypeFilter == key
        return Button {
            selectedTypeFilter = key
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isSelected ? Theme.emerald : Theme.surface)
                .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                .clipShape(Capsule())
        }
    }
    
    private func txDatePresetButton(title: String, key: String) -> some View {
        let isSelected = selectedTxDatePreset == key
        return Button {
            selectedTxDatePreset = key
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isSelected ? Theme.emeraldLight : Theme.surface)
                .foregroundStyle(isSelected ? .white : Theme.textPrimary)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(isSelected ? Theme.emeraldLight : Theme.border, lineWidth: 1)
                )
        }
    }
    
    // MARK: - API
    
    private func fetchProductsAndTransactions() async {
        isLoading = true
        async let prodTask: APIStandardResponse<[Product]> = APIService.shared.request(path: "/api/products")
        async let transTask: APIStandardResponse<[InventoryTransaction]> = APIService.shared.request(path: "/api/inventory-transactions")
        
        do {
            let (prodRes, transRes) = try await (prodTask, transTask)
            await MainActor.run {
                self.products = prodRes.data ?? []
                self.transactions = transRes.data ?? []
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
    
    private func deleteProduct(_ product: Product) {
        guard let pId = product.id else { return }
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/products",
                    method: "DELETE",
                    queryParams: ["id": String(pId)]
                )
                await fetchProductsAndTransactions()
                await MainActor.run {
                    toast = ToastMessage(message: "已刪除商品")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
    
    private func deleteTransaction(_ t: InventoryTransaction) {
        guard let tId = t.id else { return }
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/inventory-transactions",
                    method: "DELETE",
                    queryParams: ["id": String(tId)]
                )
                await fetchProductsAndTransactions()
                await MainActor.run {
                    toast = ToastMessage(message: "已刪除異動紀錄，庫存與財務已同步還原")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: "刪除失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
