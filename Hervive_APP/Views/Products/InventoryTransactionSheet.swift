//
//  InventoryTransactionSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct InventoryTransactionSheet: View {
    public let products: [Product]
    public let preselectedProductId: Int?
    public let editTransaction: InventoryTransaction?
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedProductId: Int? = nil
    @State private var transactionType: InventoryTransactionType = .purchase
    @State private var quantityStr: String = "1"
    @State private var unitPriceStr: String = "0"
    @State private var description: String = ""
    @State private var date: Date = Date()
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(
        products: [Product], 
        preselectedProductId: Int? = nil, 
        editTransaction: InventoryTransaction? = nil,
        onSaved: @escaping () -> Void
    ) {
        self.products = products
        self.preselectedProductId = preselectedProductId
        self.editTransaction = editTransaction
        self.onSaved = onSaved
    }
    
    private var isEditing: Bool {
        editTransaction != nil
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("選擇商品") {
                    Picker("商品名稱", selection: $selectedProductId) {
                        Text("請選擇商品").tag(nil as Int?)
                        ForEach(products) { p in
                            if let id = p.id {
                                Text("\(p.name) (現存: \(p.stock_quantity))").tag(id as Int?)
                            }
                        }
                    }
                    .disabled(isEditing)
                }
                
                Section("異動類型") {
                    Picker("類型", selection: $transactionType) {
                        ForEach(InventoryTransactionType.allCases, id: \.self) { t in
                            Text(t.title).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section(header: Text("數量與單價"), footer: transactionType == .adjustment ? Text("💡 盤點重置模式：盤點增量請填正數 (如 2)，短少請填負數 (如 -1)") : nil) {
                    HStack {
                        Text("異動數量")
                        Spacer()
                        TextField("數量", text: $quantityStr)
                            .keyboardType(transactionType == .adjustment ? .numbersAndPunctuation : .numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("單位單價 (NT$)")
                        Spacer()
                        TextField("單價", text: $unitPriceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .disabled(transactionType == .adjustment || transactionType == .usage)
                    }
                }
                
                Section("日期與備註說明") {
                    DatePicker("異動日期", selection: $date, displayedComponents: .date)
                    TextField("備註說明 (例如: 供應商進貨單號、盤點短少)", text: $description)
                }
            }
            .navigationTitle(isEditing ? "編輯庫存異動" : "登記庫存異動")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : (isEditing ? "儲存修改" : "確認登記")) {
                        saveTransaction()
                    }
                    .disabled(isSaving || selectedProductId == nil)
                    .bold()
                }
            }
            .toast(message: $toast)
            .onAppear {
                if let edit = editTransaction {
                    selectedProductId = edit.product_id
                    transactionType = edit.parsedType
                    quantityStr = "\(edit.quantity)"
                    unitPriceStr = "\(Int(edit.unit_price))"
                    description = edit.description ?? ""
                    
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd"
                    if let d = formatter.date(from: edit.date) {
                        date = d
                    }
                } else if let pre = preselectedProductId {
                    selectedProductId = pre
                    if let found = products.first(where: { $0.id == pre }) {
                        unitPriceStr = String(Int(found.cost_price))
                    }
                }
            }
            .onChange(of: selectedProductId) { _, newId in
                guard !isEditing else { return }
                if let newId = newId, let found = products.first(where: { $0.id == newId }) {
                    if transactionType == .purchase {
                        unitPriceStr = String(Int(found.cost_price))
                    } else {
                        unitPriceStr = String(Int(found.selling_price))
                    }
                }
            }
            .onChange(of: transactionType) { _, newType in
                if newType == .adjustment || newType == .usage {
                    unitPriceStr = "0"
                } else if !isEditing, let pId = selectedProductId, let found = products.first(where: { $0.id == pId }) {
                    if newType == .purchase {
                        unitPriceStr = String(Int(found.cost_price))
                    } else if newType == .sale {
                        unitPriceStr = String(Int(found.selling_price))
                    }
                }
            }
        }
    }
    
    private func saveTransaction() {
        guard let pId = selectedProductId else { return }
        let qty = Int(quantityStr) ?? 1
        let price = (transactionType == .adjustment || transactionType == .usage) ? 0.0 : (Double(unitPriceStr) ?? 0.0)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateStr = formatter.string(from: date)
        
        struct CreateBody: Codable {
            let product_id: Int
            let type: String
            let quantity: Int
            let unit_price: Double
            let description: String?
            let date: String
        }
        
        struct UpdateBody: Codable {
            let id: Int
            let product_id: Int
            let type: String
            let quantity: Int
            let unit_price: Double
            let description: String?
            let date: String
        }
        
        isSaving = true
        Task {
            do {
                if let edit = editTransaction, let editId = edit.id {
                    let updateBody = UpdateBody(
                        id: editId,
                        product_id: pId,
                        type: transactionType.rawValue,
                        quantity: qty,
                        unit_price: price,
                        description: description.isEmpty ? nil : description,
                        date: dateStr
                    )
                    let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                        path: "/api/inventory-transactions",
                        method: "PUT",
                        body: updateBody
                    )
                } else {
                    let createBody = CreateBody(
                        product_id: pId,
                        type: transactionType.rawValue,
                        quantity: qty,
                        unit_price: price,
                        description: description.isEmpty ? nil : description,
                        date: dateStr
                    )
                    let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                        path: "/api/inventory-transactions",
                        method: "POST",
                        body: createBody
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
                    toast = ToastMessage(message: "操作失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
