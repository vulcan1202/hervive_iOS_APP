//
//  RefundPackageSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct RefundPackageSheet: View {
    public let package: UserCourse
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var refundCount: Int = 1
    @State private var refundAmountStr: String = ""
    @State private var paymentMethod: String = "Cash"
    @State private var description: String = ""
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(package: UserCourse, onSaved: @escaping () -> Void) {
        self.package = package
        self.onSaved = onSaved
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("包套基本資料") {
                    HStack {
                        Text("會員姓名")
                        Spacer()
                        Text(package.client_name ?? "會員")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    HStack {
                        Text("方案名稱")
                        Spacer()
                        Text(package.course_name ?? "方案")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    HStack {
                        Text("目前剩餘堂數")
                        Spacer()
                        Text("\(package.remaining_count) 堂")
                            .font(.system(.body, design: .monospaced))
                            .bold()
                            .foregroundStyle(Theme.emerald)
                    }
                    HStack {
                        Text("平均單堂成本價值")
                        Spacer()
                        Text(Int(package.unitPrice).formattedCurrency)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Section("退款堂數與金額試算") {
                    Stepper("退款堂數: \(refundCount) 堂", value: $refundCount, in: 1...max(1, package.remaining_count))
                        .onChange(of: refundCount) { _, _ in
                            updateDefaultRefundAmount()
                        }
                    
                    HStack {
                        Text("實際退款總金額 (NT$)")
                        Spacer()
                        TextField("金額", text: $refundAmountStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section("退款支付方式與原因") {
                    Picker("支付方式", selection: $paymentMethod) {
                        Text("現金 (Cash)").tag("Cash")
                        Text("銀行轉帳 (Bank Transfer)").tag("Bank Transfer")
                        Text("信用卡刷退 (Credit Card)").tag("Credit Card")
                        Text("LINE Pay 退款").tag("Line Pay")
                    }
                    
                    TextField("退款備註原因 (例如: 客戶搬家、個人因素退款)", text: $description)
                }
            }
            .navigationTitle("包套方案退款核銷")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "處理中..." : "確認退款") {
                        submitRefund()
                    }
                    .disabled(isSaving || package.remaining_count <= 0)
                    .bold()
                }
            }
            .toast(message: $toast)
            .onAppear {
                self.refundCount = min(1, package.remaining_count)
                updateDefaultRefundAmount()
            }
        }
    }
    
    private func updateDefaultRefundAmount() {
        let amt = Double(refundCount) * package.unitPrice
        refundAmountStr = String(Int(amt))
    }
    
    private func submitRefund() {
        let amt = Double(refundAmountStr) ?? 0
        
        struct RefundBody: Codable {
            let user_course_id: Int
            let refund_count: Int
            let refund_amount: Double
            let payment_method: String
            let description: String?
        }
        
        let body = RefundBody(
            user_course_id: package.id,
            refund_count: refundCount,
            refund_amount: amt,
            payment_method: paymentMethod,
            description: description.isEmpty ? nil : description
        )
        
        isSaving = true
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/users-courses/refund",
                    method: "POST",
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
                    toast = ToastMessage(message: "退款失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
