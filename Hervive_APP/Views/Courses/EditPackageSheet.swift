//
//  EditPackageSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct EditPackageSheet: View {
    public let package: UserCourse
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var remainingCount: Int = 0
    @State private var remainingCountStr: String = "0"
    @State private var amount: Int = 0
    @State private var amountStr: String = "0"
    @State private var customTotalPriceStr: String = "0"
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(package: UserCourse, onSaved: @escaping () -> Void) {
        self.package = package
        self.onSaved = onSaved
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("會員與方案資料") {
                    HStack {
                        Text("會員姓名")
                        Spacer()
                        Text(package.client_name ?? "會員")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    HStack {
                        Text("課程方案")
                        Spacer()
                        Text(package.course_name ?? "方案")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.emerald)
                    }
                    HStack {
                        Text("包堂創立日期")
                        Spacer()
                        Text(package.displayCreatedAt)
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Section("調整剩餘堂數與購買總堂數") {
                    // 1. 剩餘堂數直接輸入與微調
                    HStack {
                        Text("剩餘可用堂數")
                            .font(.system(size: 14, weight: .medium))
                        
                        Spacer()
                        
                        HStack(spacing: 6) {
                            Button {
                                if remainingCount > 0 {
                                    remainingCount -= 1
                                    remainingCountStr = String(remainingCount)
                                }
                            } label: {
                                Image(systemName: "minus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(remainingCount > 0 ? Theme.emerald : Theme.textMuted)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.surface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(remainingCount <= 0)
                            
                            HStack(spacing: 2) {
                                TextField("堂數", text: $remainingCountStr)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.center)
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.emerald)
                                    .frame(width: 44, height: 30)
                                    .onChange(of: remainingCountStr) { _, newValue in
                                        let filtered = newValue.filter { $0.isNumber }
                                        if let val = Int(filtered) {
                                            remainingCount = val
                                        }
                                    }
                                
                                Text("堂")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Theme.textSecondary)
                                    .padding(.trailing, 4)
                            }
                            .background(Theme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
                            
                            Button {
                                if remainingCount < 999 {
                                    remainingCount += 1
                                    remainingCountStr = String(remainingCount)
                                }
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(remainingCount < 999 ? Theme.emerald : Theme.textMuted)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.surface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(remainingCount >= 999)
                        }
                    }
                    
                    // 2. 購買總堂數直接輸入與微調
                    HStack {
                        Text("購買總堂數")
                            .font(.system(size: 14, weight: .medium))
                        
                        Spacer()
                        
                        HStack(spacing: 6) {
                            Button {
                                if amount > 1 {
                                    amount -= 1
                                    amountStr = String(amount)
                                }
                            } label: {
                                Image(systemName: "minus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(amount > 1 ? Theme.emerald : Theme.textMuted)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.surface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(amount <= 1)
                            
                            HStack(spacing: 2) {
                                TextField("總堂數", text: $amountStr)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.center)
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.emerald)
                                    .frame(width: 44, height: 30)
                                    .onChange(of: amountStr) { _, newValue in
                                        let filtered = newValue.filter { $0.isNumber }
                                        if let val = Int(filtered), val > 0 {
                                            amount = val
                                        }
                                    }
                                
                                Text("堂")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Theme.textSecondary)
                                    .padding(.trailing, 4)
                            }
                            .background(Theme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
                            
                            Button {
                                if amount < 999 {
                                    amount += 1
                                    amountStr = String(amount)
                                }
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(amount < 999 ? Theme.emerald : Theme.textMuted)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.surface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(amount >= 999)
                        }
                    }
                    
                    // 3. 合約總金額
                    HStack {
                        Text("合約總金額 (NT$)")
                            .font(.system(size: 14, weight: .medium))
                        Spacer()
                        TextField("金額", text: $customTotalPriceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.emerald)
                    }
                }
            }
            .navigationTitle("調整包堂堂數")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : "確認修改") {
                        savePackage()
                    }
                    .disabled(isSaving)
                    .bold()
                }
            }
            .toast(message: $toast)
            .onAppear {
                self.remainingCount = package.remaining_count
                self.remainingCountStr = String(package.remaining_count)
                self.amount = package.amount
                self.amountStr = String(package.amount)
                self.customTotalPriceStr = String(Int(package.totalPrice))
            }
        }
    }
    
    private func savePackage() {
        let total = Double(customTotalPriceStr) ?? 0
        
        struct UpdateBody: Codable {
            let id: Int
            let course_id: Int
            let amount: Int
            let remaining_count: Int
            let custom_total_price: Double
        }
        
        let body = UpdateBody(
            id: package.id,
            course_id: package.course_id,
            amount: amount,
            remaining_count: remainingCount,
            custom_total_price: total
        )
        
        isSaving = true
        Task {
            do {
                let _: APIStandardResponse<UserCourse>? = try await APIService.shared.request(
                    path: "/api/users-courses",
                    method: "PUT",
                    body: body
                )
                await MainActor.run {
                    isSaving = false
                    onSaved()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    toast = ToastMessage(message: "修改失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
