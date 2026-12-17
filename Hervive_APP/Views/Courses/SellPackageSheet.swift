//
//  SellPackageSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct SellPackageSheet: View {
    public let courses: [Course]
    public let users: [User]
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedUserId: Int? = nil
    @State private var selectedCourseId: Int? = nil
    @State private var amount: Int = 1
    @State private var amountStr: String = "1"
    @State private var customTotalPriceStr: String = ""
    @State private var paymentMethod: String = "Cash"
    
    @State private var showUserPicker: Bool = false
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(courses: [Course], users: [User], onSaved: @escaping () -> Void) {
        self.courses = courses
        self.users = users
        self.onSaved = onSaved
    }
    
    private var selectedUser: User? {
        users.first(where: { $0.id == selectedUserId })
    }
    
    private var selectedCourse: Course? {
        courses.first(where: { $0.id == selectedCourseId })
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                // 1. 會員選擇區塊 (點擊彈出清單，不直接展開名單)
                Section("購買會員") {
                    if let u = selectedUser {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(Theme.emerald)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Text(String(u.fullName.prefix(1)))
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.white)
                                )
                            
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(u.fullName)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(u.isGhost ? Color.purple : Theme.emerald)
                                    
                                    if u.visitCount > 0 {
                                        Text("履約 \(u.visitCount) 次")
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.blue.opacity(0.1))
                                            .foregroundStyle(Color.blue)
                                            .clipShape(Capsule())
                                    }
                                }
                                if let phone = u.phone, !phone.isEmpty {
                                    Text(phone)
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            
                            Spacer()
                            
                            Button {
                                showUserPicker = true
                            } label: {
                                Text("更換")
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Theme.surface)
                                    .foregroundStyle(Theme.emerald)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 2)
                    } else {
                        Button {
                            showUserPicker = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "person.crop.circle.badge.plus")
                                    .font(.system(size: 18))
                                    .foregroundStyle(Theme.emerald)
                                
                                Text("點擊選擇購買會員")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Theme.textPrimary)
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Theme.textMuted)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                // 2. 選擇方案與購買堂數
                Section("課程方案與堂數") {
                    Picker("課程方案", selection: $selectedCourseId) {
                        Text("請選擇課程方案").tag(nil as Int?)
                        ForEach(courses) { c in
                            if let id = c.id {
                                Text("\(c.name) (\(Int(c.price).formattedCurrency))").tag(id as Int?)
                            }
                        }
                    }
                    .onChange(of: selectedCourseId) { _, _ in
                        updateDefaultPrice()
                    }
                    
                    // 購買堂數輸入控制 (支援鍵盤直接輸入與微型按鈕)
                    HStack {
                        Text("購買堂數")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Theme.textPrimary)
                        
                        Spacer()
                        
                        HStack(spacing: 6) {
                            Button {
                                if amount > 1 {
                                    amount -= 1
                                    amountStr = String(amount)
                                    updateDefaultPrice()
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
                                TextField("堂數", text: $amountStr)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.center)
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.emerald)
                                    .frame(width: 44, height: 30)
                                    .onChange(of: amountStr) { _, newValue in
                                        let filtered = newValue.filter { $0.isNumber }
                                        if let val = Int(filtered), val > 0 {
                                            amount = val
                                            updateDefaultPrice()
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
                                if amount < 500 {
                                    amount += 1
                                    amountStr = String(amount)
                                    updateDefaultPrice()
                                }
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(amount < 500 ? Theme.emerald : Theme.textMuted)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.surface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(amount >= 500)
                        }
                    }
                    
                    HStack {
                        Text("應收總金額 (NT$)")
                            .font(.system(size: 14, weight: .medium))
                        Spacer()
                        TextField("金額", text: $customTotalPriceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.emerald)
                    }
                }
                
                // 3. 收款支付方式
                Section("收款支付方式") {
                    Picker("支付方式", selection: $paymentMethod) {
                        Text("現金 (Cash)").tag("Cash")
                        Text("LINE Pay").tag("Line Pay")
                        Text("信用卡 (Credit Card)").tag("Credit Card")
                        Text("銀行轉帳 (Bank Transfer)").tag("Bank Transfer")
                    }
                }
            }
            .navigationTitle("門市銷售包堂開單")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "處理中..." : "確認售課") {
                        sellPackage()
                    }
                    .disabled(isSaving || selectedUserId == nil || selectedCourseId == nil)
                    .bold()
                }
            }
            .toast(message: $toast)
            .sheet(isPresented: $showUserPicker) {
                UserPickerModal(users: users, selectedUserId: $selectedUserId)
            }
        }
    }
    
    private func updateDefaultPrice() {
        if let cId = selectedCourseId, let course = courses.first(where: { $0.id == cId }) {
            customTotalPriceStr = String(Int(course.price * Double(amount)))
        }
    }
    
    private func sellPackage() {
        guard let uId = selectedUserId, let cId = selectedCourseId else { return }
        let total = Double(customTotalPriceStr) ?? 0
        
        struct SellBody: Codable {
            let user_id: Int
            let course_id: Int
            let amount: Int
            let custom_total_price: Double
            let payment_method: String
        }
        
        let body = SellBody(
            user_id: uId,
            course_id: cId,
            amount: amount,
            custom_total_price: total,
            payment_method: paymentMethod
        )
        
        isSaving = true
        Task {
            do {
                let _: APIStandardResponse<UserCourse>? = try await APIService.shared.request(
                    path: "/api/users-courses",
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
                    toast = ToastMessage(message: "售課失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}

// MARK: - 🔍 點開式會員選擇彈窗 (User Picker Modal)

public struct UserPickerModal: View {
    public let users: [User]
    @Binding public var selectedUserId: Int?
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText: String = ""
    
    private var filteredUsers: [User] {
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return users
        }
        let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
        return users.filter {
            $0.fullName.lowercased().contains(q) ||
            ($0.phone ?? "").contains(q) ||
            ($0.email ?? "").lowercased().contains(q)
        }
    }
    
    public init(users: [User], selectedUserId: Binding<Int?>) {
        self.users = users
        self._selectedUserId = selectedUserId
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    SearchBarView(text: $searchText, placeholder: "搜尋會員姓名、電話或信箱...")
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.white)
                        .overlay(Divider(), alignment: .bottom)
                    
                    if filteredUsers.isEmpty {
                        Spacer()
                        VStack(spacing: 10) {
                            Image(systemName: "person.slash")
                                .font(.system(size: 40))
                                .foregroundStyle(Theme.textMuted)
                            Text("查無任何符合條件的會員")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                    } else {
                        List {
                            ForEach(filteredUsers) { u in
                                Button {
                                    selectedUserId = u.id
                                    dismiss()
                                } label: {
                                    HStack(spacing: 12) {
                                        Circle()
                                            .fill(selectedUserId == u.id ? Theme.emerald : Theme.emeraldLight.opacity(0.3))
                                            .frame(width: 36, height: 36)
                                            .overlay(
                                                Text(String(u.fullName.prefix(1)))
                                                    .font(.system(size: 14, weight: .bold))
                                                    .foregroundStyle(selectedUserId == u.id ? .white : Theme.emerald)
                                            )
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 6) {
                                                Text(u.fullName)
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundStyle(u.isGhost ? Color.purple : Theme.emerald)
                                                
                                                if u.visitCount > 0 {
                                                    Text("履約 \(u.visitCount) 次")
                                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                                        .padding(.horizontal, 6)
                                                        .padding(.vertical, 2)
                                                        .background(Color.blue.opacity(0.1))
                                                        .foregroundStyle(Color.blue)
                                                        .clipShape(Capsule())
                                                }
                                                
                                                Text("#\(u.id)")
                                                    .font(.system(size: 11, design: .monospaced))
                                                    .foregroundStyle(Theme.textMuted)
                                            }
                                            
                                            if let phone = u.phone, !phone.isEmpty {
                                                Text(phone)
                                                    .font(.system(size: 12, design: .monospaced))
                                                    .foregroundStyle(Theme.textSecondary)
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        if selectedUserId == u.id {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(Theme.emerald)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                    .padding(.vertical, 4)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("選擇會員")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}
