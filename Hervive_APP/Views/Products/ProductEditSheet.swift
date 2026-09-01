//
//  ProductEditSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct ProductEditSheet: View {
    public let product: Product?
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var name: String = ""
    @State private var costPriceStr: String = "0"
    @State private var sellingPriceStr: String = "0"
    @State private var stockQuantityStr: String = "0"
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(product: Product?, onSaved: @escaping () -> Void) {
        self.product = product
        self.onSaved = onSaved
    }
    
    public var isEditing: Bool { product != nil }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("商品基本資料") {
                    TextField("商品名稱 (例如: 奢華舒緩精華油)", text: $name)
                }
                
                Section("價格與成本設定") {
                    HStack {
                        Text("進貨成本價 (NT$)")
                        Spacer()
                        TextField("成本價", text: $costPriceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("門市建議售價 (NT$)")
                        Spacer()
                        TextField("售價", text: $sellingPriceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                if !isEditing {
                    Section("初始庫存數量") {
                        HStack {
                            Text("起始現有庫存")
                            Spacer()
                            TextField("數量", text: $stockQuantityStr)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "編輯商品資料" : "新增庫存商品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : "儲存") {
                        saveProduct()
                    }
                    .disabled(isSaving || name.isEmpty)
                    .bold()
                }
            }
            .toast(message: $toast)
            .onAppear {
                if let p = product {
                    self.name = p.name
                    self.costPriceStr = String(Int(p.cost_price))
                    self.sellingPriceStr = String(Int(p.selling_price))
                    self.stockQuantityStr = String(p.stock_quantity)
                }
            }
        }
    }
    
    private func saveProduct() {
        let cost = Double(costPriceStr) ?? 0
        let sell = Double(sellingPriceStr) ?? 0
        let qty = Int(stockQuantityStr) ?? 0
        
        isSaving = true
        Task {
            do {
                if let p = product, let pId = p.id {
                    // Update
                    let updated = Product(
                        id: pId,
                        name: name,
                        cost_price: cost,
                        selling_price: sell,
                        stock_quantity: p.stock_quantity
                    )
                    let _: APIStandardResponse<EmptyData>? = try await APIService.shared.request(
                        path: "/api/products",
                        method: "PUT",
                        body: updated
                    )
                } else {
                    // Create
                    let newProd = Product(
                        name: name,
                        cost_price: cost,
                        selling_price: sell,
                        stock_quantity: qty
                    )
                    let _: APIStandardResponse<EmptyData>? = try await APIService.shared.request(
                        path: "/api/products",
                        method: "POST",
                        body: newProd
                    )
                }
                
                await MainActor.run {
                    isSaving = false
                    onSaved()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    toast = ToastMessage(message: "儲存失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
