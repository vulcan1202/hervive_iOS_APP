//
//  AddCashTransactionSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct AddCashTransactionSheet: View {
    public let transaction: CashTransaction?
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var type: CashTransactionType
    @State private var category: String
    @State private var amountStr: String
    @State private var paymentMethod: String
    @State private var descriptionText: String
    @State private var date: Date
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    private var isEditing: Bool {
        return transaction != nil
    }
    
    public init(transaction: CashTransaction? = nil, onSaved: @escaping () -> Void) {
        self.transaction = transaction
        self.onSaved = onSaved
        
        let initialType = transaction?.parsedType ?? .expense
        let initialCat = transaction?.category ?? (initialType == .expense ? "店面雜支" : "包套售課收入")
        let initialAmt = transaction != nil ? String(Int(transaction!.amount)) : ""
        let initialPay = transaction?.payment_method ?? "Cash"
        let initialDesc = transaction?.description ?? ""
        
        let initialDate: Date = {
            guard let dStr = transaction?.date else { return Date() }
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.date(from: dStr) ?? Date()
        }()
        
        _type = State(initialValue: initialType)
        _category = State(initialValue: initialCat)
        _amountStr = State(initialValue: initialAmt)
        _paymentMethod = State(initialValue: initialPay)
        _descriptionText = State(initialValue: initialDesc)
        _date = State(initialValue: initialDate)
    }
    
    private let expenseCategories = [
        "店面雜支", "耗材採購", "水電瓦斯", "租金費用", "行銷推廣", "薪資獎金", "課程退款支出", "產品進貨成本", "其他支出"
    ]
    
    private let incomeCategories = [
        "包套售課收入", "產品銷售收入", "課程包套預收", "單堂體驗收入", "其他營業收入"
    ]
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("收支類型") {
                    Picker("類型", selection: $type) {
                        ForEach(CashTransactionType.allCases, id: \.self) { t in
                            Text(t.title).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: type) { _, newType in
                        if newType == .expense && !expenseCategories.contains(category) {
                            category = "店面雜支"
                        } else if newType == .income && !incomeCategories.contains(category) {
                            category = "包套售課收入"
                        }
                    }
                }
                
                Section("類別與金額") {
                    if type == .expense {
                        Picker("支出類別", selection: $category) {
                            ForEach(expenseCategories, id: \.self) { cat in
                                Text(cat).tag(cat)
                            }
                        }
                    } else {
                        Picker("收入類別", selection: $category) {
                            ForEach(incomeCategories, id: \.self) { cat in
                                Text(cat).tag(cat)
                            }
                        }
                    }
                    
                    HStack {
                        Text("金額 (NT$)")
                            .font(.system(size: 14, weight: .bold))
                        Spacer()
                        TextField("請輸入金額", text: $amountStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundStyle(type == .income ? Theme.emerald : Theme.danger)
                    }
                }
                
                Section("支付方式與日期") {
                    Picker("支付方式", selection: $paymentMethod) {
                        Text("現金 (Cash)").tag("Cash")
                        Text("LINE Pay").tag("Line Pay")
                        Text("信用卡 (Credit Card)").tag("Credit Card")
                        Text("銀行轉帳 (Bank Transfer)").tag("Bank Transfer")
                    }
                    
                    DatePicker("交易日期", selection: $date, displayedComponents: .date)
                        .tint(Theme.emerald)
                }
                
                Section(header: Text("備註說明"), footer: Text("可詳細記錄收據單號、用途、經辦人員或顧客資訊")) {
                    TextEditor(text: $descriptionText)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle(isEditing ? "編輯收支明細" : "登記收支明細")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : (isEditing ? "儲存修改" : "新增登記")) {
                        saveTransaction()
                    }
                    .disabled(isSaving || amountStr.isEmpty || (Double(amountStr) ?? 0) <= 0)
                    .bold()
                }
            }
            .toast(message: $toast)
        }
    }
    
    private func saveTransaction() {
        let amt = Double(amountStr) ?? 0
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateStr = formatter.string(from: date)
        
        isSaving = true
        Task {
            do {
                if let existingId = transaction?.id {
                    // Update PUT
                    struct UpdateBody: Codable {
                        let id: Int
                        let type: String
                        let category: String
                        let amount: Double
                        let payment_method: String
                        let description: String?
                        let date: String
                    }
                    let body = UpdateBody(
                        id: existingId,
                        type: type.rawValue,
                        category: category,
                        amount: amt,
                        payment_method: paymentMethod,
                        description: descriptionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : descriptionText,
                        date: dateStr
                    )
                    let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                        path: "/api/cash-transactions",
                        method: "PUT",
                        body: body
                    )
                } else {
                    // Create POST
                    let newTx = CashTransaction(
                        type: type.rawValue,
                        category: category,
                        amount: amt,
                        payment_method: paymentMethod,
                        description: descriptionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : descriptionText,
                        date: dateStr
                    )
                    let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                        path: "/api/cash-transactions",
                        method: "POST",
                        body: newTx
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
