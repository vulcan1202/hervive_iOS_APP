//
//  CompleteAppointmentSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct CompleteAppointmentSheet: View {
    public let appointment: Appointment
    public let beauticians: [Beautician]
    public var onCompleted: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var userCourses: [UserCourse] = []
    @State private var catalogCourses: [Course] = []
    @State private var selectedUserCourseIds: Set<Int> = []
    
    // 現場新購方案 State
    @State private var isBuyingNewCourse: Bool = false
    @State private var newCourseId: Int? = nil
    @State private var newCourseBuyAmount: Int = 1
    @State private var newCourseBuyAmountStr: String = "1"
    @State private var newCoursePaymentMethod: String = "Cash"
    @State private var customTotalPriceStr: String = ""
    
    @State private var isLoading: Bool = true
    @State private var isSubmitting: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(appointment: Appointment, beauticians: [Beautician], onCompleted: @escaping () -> Void) {
        self.appointment = appointment
        self.beauticians = beauticians
        self.onCompleted = onCompleted
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                if isLoading {
                    ProgressView("載入客戶包套與課程方案...")
                        .tint(Theme.emerald)
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Client & Appointment Summary
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(appointment.displayClientName)
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                    Spacer()
                                    Text(appointment.date)
                                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Text("單號: \(appointment.appointment_code)")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(Theme.textMuted)
                            }
                            .padding(16)
                            .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
                            
                            // Section 1: Existing Purchased Packages (扣既有包套)
                            VStack(alignment: .leading, spacing: 14) {
                                HStack {
                                    Image(systemName: "ticket.fill")
                                        .foregroundStyle(Theme.emerald)
                                    Text("1. 選擇扣抵會員既有包堂")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                }
                                
                                if userCourses.filter({ $0.remaining_count > 0 }).isEmpty {
                                    Text("此顧客目前名下無任何可用包堂堂數")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.textMuted)
                                        .padding(.vertical, 8)
                                } else {
                                    ForEach(userCourses.filter { $0.remaining_count > 0 }) { uc in
                                        let isSelected = selectedUserCourseIds.contains(uc.id)
                                        Button {
                                            if isSelected {
                                                selectedUserCourseIds.remove(uc.id)
                                            } else {
                                                selectedUserCourseIds.insert(uc.id)
                                            }
                                        } label: {
                                            HStack(spacing: 12) {
                                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                                    .font(.system(size: 20))
                                                    .foregroundStyle(isSelected ? Theme.emerald : Theme.textMuted)
                                                
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(uc.course_name ?? "包套方案")
                                                        .font(.system(size: 14, weight: .bold))
                                                        .foregroundStyle(Theme.textPrimary)
                                                    
                                                    Text("剩餘 \(uc.remaining_count) / 總共 \(uc.amount) 堂 (單堂價值 \(Int(uc.unitPrice).formattedCurrency))")
                                                        .font(.system(size: 12))
                                                        .foregroundStyle(Theme.textSecondary)
                                                }
                                                
                                                Spacer()
                                                
                                                if isSelected {
                                                    Text("扣 1 堂")
                                                        .font(.system(size: 11, weight: .bold))
                                                        .foregroundStyle(Theme.success)
                                                        .padding(.horizontal, 8)
                                                        .padding(.vertical, 3)
                                                        .background(Theme.successBg)
                                                        .clipShape(Capsule())
                                                }
                                            }
                                            .padding(12)
                                            .background(isSelected ? Theme.emerald.opacity(0.06) : Color.white)
                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(isSelected ? Theme.emerald : Theme.border, lineWidth: 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(16)
                            .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                            
                            // Section 2: Buy New Course / Single Session (現場加購/單次消費)
                            VStack(alignment: .leading, spacing: 14) {
                                Toggle(isOn: $isBuyingNewCourse) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "cart.badge.plus")
                                            .foregroundStyle(Theme.pending)
                                        Text("2. 現場購買新課程/包套並當下使用")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(Theme.pending)
                                    }
                                }
                                .tint(Theme.pending)
                                
                                if isBuyingNewCourse {
                                    Divider()
                                    
                                    VStack(alignment: .leading, spacing: 12) {
                                        Text("選擇購買課程方案")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(Theme.textSecondary)
                                        
                                        Picker("選擇方案", selection: $newCourseId) {
                                            Text("請選擇課程方案").tag(nil as Int?)
                                            ForEach(catalogCourses) { c in
                                                if let id = c.id {
                                                    Text("\(c.name) (\(Int(c.price).formattedCurrency))").tag(id as Int?)
                                                }
                                            }
                                        }
                                        .pickerStyle(.menu)
                                        .tint(Theme.emerald)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                                        
                                        HStack {
                                            Text("購買總堂數")
                                                .font(.system(size: 13, weight: .medium))
                                            Spacer()
                                            
                                            HStack(spacing: 6) {
                                                Button {
                                                    if newCourseBuyAmount > 1 {
                                                        newCourseBuyAmount -= 1
                                                        newCourseBuyAmountStr = String(newCourseBuyAmount)
                                                    }
                                                } label: {
                                                    Image(systemName: "minus")
                                                        .font(.system(size: 10, weight: .bold))
                                                        .foregroundStyle(newCourseBuyAmount > 1 ? Theme.emerald : Theme.textMuted)
                                                        .frame(width: 26, height: 26)
                                                        .background(Theme.surface)
                                                        .clipShape(Circle())
                                                        .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                                                }
                                                .buttonStyle(.plain)
                                                .disabled(newCourseBuyAmount <= 1)
                                                
                                                HStack(spacing: 2) {
                                                    TextField("堂數", text: $newCourseBuyAmountStr)
                                                        .keyboardType(.numberPad)
                                                        .multilineTextAlignment(.center)
                                                        .font(.system(size: 13, weight: .black, design: .rounded))
                                                        .foregroundStyle(Theme.emerald)
                                                        .frame(width: 40, height: 28)
                                                        .onChange(of: newCourseBuyAmountStr) { _, newValue in
                                                            let filtered = newValue.filter { $0.isNumber }
                                                            if let val = Int(filtered), val > 0 {
                                                                newCourseBuyAmount = val
                                                            }
                                                        }
                                                    
                                                    Text("堂")
                                                        .font(.system(size: 11, weight: .bold))
                                                        .foregroundStyle(Theme.textSecondary)
                                                        .padding(.trailing, 4)
                                                }
                                                .background(Theme.surface)
                                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.border, lineWidth: 1))
                                                
                                                Button {
                                                    if newCourseBuyAmount < 100 {
                                                        newCourseBuyAmount += 1
                                                        newCourseBuyAmountStr = String(newCourseBuyAmount)
                                                    }
                                                } label: {
                                                    Image(systemName: "plus")
                                                        .font(.system(size: 10, weight: .bold))
                                                        .foregroundStyle(newCourseBuyAmount < 100 ? Theme.emerald : Theme.textMuted)
                                                        .frame(width: 26, height: 26)
                                                        .background(Theme.surface)
                                                        .clipShape(Circle())
                                                        .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                                                }
                                                .buttonStyle(.plain)
                                                .disabled(newCourseBuyAmount >= 100)
                                            }
                                        }
                                        
                                        HStack {
                                            Text("本次使用堂數")
                                                .font(.system(size: 13, weight: .medium))
                                            Spacer()
                                            Text("1 堂 (當下扣除)")
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundStyle(Theme.emerald)
                                        }
                                        
                                        HStack {
                                            Text("成交總金額 ($)")
                                                .font(.system(size: 13, weight: .medium))
                                            Spacer()
                                            HStack(spacing: 4) {
                                                Text("$")
                                                    .font(.system(size: 13, weight: .bold))
                                                    .foregroundStyle(Theme.pending)
                                                TextField("特價/折讓", text: $customTotalPriceStr)
                                                    .keyboardType(.numberPad)
                                                    .multilineTextAlignment(.trailing)
                                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                                                    .foregroundStyle(Theme.pending)
                                                    .frame(width: 85, height: 28)
                                                    .padding(.horizontal, 6)
                                                    .background(Theme.surface)
                                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.border, lineWidth: 1))
                                            }
                                        }
                                        
                                        HStack {
                                            Text("收款支付方式")
                                                .font(.system(size: 13, weight: .medium))
                                            Spacer()
                                            Picker("支付方式", selection: $newCoursePaymentMethod) {
                                                Text("現金 (Cash)").tag("Cash")
                                                Text("LINE Pay").tag("Line Pay")
                                                Text("信用卡 (Credit Card)").tag("Credit Card")
                                                Text("銀行轉帳 (Bank Transfer)").tag("Bank Transfer")
                                            }
                                            .pickerStyle(.menu)
                                            .tint(Theme.emerald)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                            
                            // Submit Complete Button
                            Button {
                                submitComplete()
                            } label: {
                                HStack(spacing: 8) {
                                    if isSubmitting {
                                        ProgressView().tint(.white)
                                    } else {
                                        Image(systemName: "checkmark.circle.fill")
                                        Text("確認完成服務並扣堂點收")
                                            .font(.system(size: 15, weight: .bold))
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Theme.success)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .shadow(color: Theme.success.opacity(0.3), radius: 8, x: 0, y: 4)
                            }
                            .disabled(isSubmitting || (selectedUserCourseIds.isEmpty && (!isBuyingNewCourse || newCourseId == nil)))
                            .opacity((selectedUserCourseIds.isEmpty && (!isBuyingNewCourse || newCourseId == nil)) ? 0.6 : 1.0)
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("預約扣堂點收履約")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .toast(message: $toast)
            .onChange(of: newCourseId) { _, _ in
                updateDefaultNewCoursePrice()
            }
            .onChange(of: newCourseBuyAmount) { _, _ in
                updateDefaultNewCoursePrice()
            }
            .task {
                await loadData()
            }
        }
    }
    
    private func updateDefaultNewCoursePrice() {
        guard let id = newCourseId, let course = catalogCourses.first(where: { $0.id == id }) else { return }
        let defaultTotal = course.price * Double(newCourseBuyAmount)
        customTotalPriceStr = String(Int(defaultTotal))
    }
    
    private func loadData() async {
        isLoading = true
        async let ucTask: APIStandardResponse<[UserCourse]> = APIService.shared.request(
            path: "/api/users-courses",
            queryParams: ["user_id": String(appointment.user_id)]
        )
        async let catTask: APIStandardResponse<[Course]> = APIService.shared.request(
            path: "/api/courses"
        )
        async let cashTask: APIStandardResponse<[CashTransaction]> = APIService.shared.request(
            path: "/api/cash-transactions",
            queryParams: ["user_id": String(appointment.user_id)]
        )
        
        do {
            let (ucRes, catRes, cashRes) = try await (ucTask, catTask, cashTask)
            let loadedCourses = catRes.data ?? []
            let rawPackages = ucRes.data ?? []
            let loadedCash = cashRes.data ?? []
            
            let enrichedPackages = rawPackages.map { pkg -> UserCourse in
                var updated = pkg
                if let matchedCourse = loadedCourses.first(where: { $0.id == pkg.course_id || $0.name == pkg.course_name }) {
                    updated.course_cost = matchedCourse.cost
                    if updated.course_price == nil {
                        updated.course_price = matchedCourse.price
                    }
                }
                if let tx = loadedCash.first(where: { $0.type == "income" && ($0.description?.contains("(包套#\(pkg.id))") == true || ($0.category.contains("包套") && ($0.description?.contains(pkg.course_name ?? "") == true))) }) {
                    updated.linked_cash_amount = tx.amount
                }
                return updated
            }
            
            await MainActor.run {
                self.userCourses = enrichedPackages
                self.catalogCourses = loadedCourses
                // 如果有可用包套，預設選取第一個
                if let first = self.userCourses.first(where: { $0.remaining_count > 0 }) {
                    self.selectedUserCourseIds.insert(first.id)
                } else {
                    // 若無可用包套 (如幽靈客戶或初次來店客人)，預設展開現場購買並預選第一個方案
                    self.isBuyingNewCourse = true
                    if let firstCat = self.catalogCourses.first, let cId = firstCat.id {
                        self.newCourseId = cId
                        self.customTotalPriceStr = String(Int(firstCat.price))
                    }
                }
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
    
    private func submitComplete() {
        var usedItems: [ExistingCourseUsageItem] = []
        for id in selectedUserCourseIds {
            usedItems.append(ExistingCourseUsageItem(user_course_id: id, use_count: 1))
        }
        
        var newBoughtItems: [NewCoursePurchaseItem] = []
        if isBuyingNewCourse, let cId = newCourseId {
            let filteredPrice = customTotalPriceStr.filter { $0.isNumber }
            let customPrice = Double(filteredPrice)
            newBoughtItems.append(NewCoursePurchaseItem(
                course_id: cId,
                buy_amount: newCourseBuyAmount,
                use_count: 1,
                payment_method: newCoursePaymentMethod,
                custom_total_price: customPrice
            ))
        }
        
        let requestBody = CompleteAppointmentRequest(
            appointment_id: appointment.id,
            courses_used: usedItems.isEmpty ? nil : usedItems,
            new_courses_bought: newBoughtItems.isEmpty ? nil : newBoughtItems,
            date: appointment.date
        )
        
        isSubmitting = true
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments/complete",
                    method: "POST",
                    body: requestBody
                )
                await MainActor.run {
                    isSubmitting = false
                    onCompleted()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSubmitting = false
                    toast = ToastMessage(message: "點收失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
