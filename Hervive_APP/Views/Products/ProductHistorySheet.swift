//
//  ProductHistorySheet.swift
//  Hervive_APP
//

import SwiftUI

public struct ProductHistorySheet: View {
    public let product: Product
    @Environment(\.dismiss) private var dismiss
    
    @State private var transactions: [InventoryTransaction] = []
    @State private var isLoading: Bool = true
    @State private var toast: ToastMessage? = nil
    @State private var transactionToDelete: InventoryTransaction? = nil
    @State private var showDeleteTxAlert: Bool = false
    @State private var editingTransaction: InventoryTransaction? = nil
    
    public init(product: Product) {
        self.product = product
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                if isLoading {
                    ProgressView("載入庫存履歷中...")
                        .tint(Theme.emerald)
                } else if transactions.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "shippingbox")
                            .font(.system(size: 40))
                            .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                        Text("此商品尚無任何進銷存異動紀錄")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(transactions) { t in
                                historyRow(t)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("\(product.name) - 庫存履歷")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .toast(message: $toast)
            .sheet(item: $editingTransaction) { t in
                InventoryTransactionSheet(products: [product], editTransaction: t) {
                    Task { await fetchProductHistory() }
                }
            }
            .alert("刪除異動紀錄", isPresented: $showDeleteTxAlert, presenting: transactionToDelete) { t in
                Button("確定刪除", role: .destructive) {
                    deleteTransaction(t)
                }
                Button("取消", role: .cancel) {}
            } message: { t in
                Text("確定要刪除這筆 \(t.parsedType.title) 紀錄嗎？\n庫存數量與關聯財務帳目將會同步回滾還原。")
            }
            .task {
                await fetchProductHistory()
            }
        }
    }
    
    private func historyRow(_ t: InventoryTransaction) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    StatusBadgeView(
                        text: t.parsedType.title,
                        color: t.parsedType.color,
                        bgColor: t.parsedType.color.opacity(0.1)
                    )
                    Text(t.date)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                }
                
                if let desc = t.description, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textPrimary)
                }
                if let client = t.client_name, !client.isEmpty {
                    Text("顧客: \(client)")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                }
            }
            
            Spacer()
            
            HStack(spacing: 10) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(t.displayQuantity)
                        .font(.system(size: 16, weight: .black, design: .rounded))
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
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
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
                await fetchProductHistory()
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
    
    private func fetchProductHistory() async {
        guard let pId = product.id else { return }
        isLoading = true
        do {
            let res: APIStandardResponse<[InventoryTransaction]> = try await APIService.shared.request(
                path: "/api/inventory-transactions"
            )
            await MainActor.run {
                self.transactions = (res.data ?? []).filter { $0.product_id == pId }
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                self.toast = ToastMessage(message: "載入失敗: \(error.localizedDescription)", isError: true)
            }
        }
    }
}
