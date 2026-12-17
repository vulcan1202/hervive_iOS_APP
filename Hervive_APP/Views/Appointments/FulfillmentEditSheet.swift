//
//  FulfillmentEditSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct FulfillmentEditSheet: View {
    public let appointment: Appointment
    public var onUpdated: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var isLoading: Bool = true
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    // Master data
    @State private var userPackages: [UserCourse] = []
    @State private var catalogCourses: [Course] = []
    @State private var catalogProducts: [Product] = []
    
    // Editable Local State
    @State private var editableCoursesUsed: [EditableCourseUsage] = []
    @State private var editableProductsSold: [EditableProductSale] = []
    @State private var editableNewCoursesBought: [EditableNewCourse] = []
    
    // Sub-modal sheets
    @State private var showQuestionnaireSheet: Bool = false
    @State private var showDetailSheet: Bool = false
    
    // Add Item Dialog States
    @State private var showAddCourseUsageSheet: Bool = false
    @State private var showAddProductSheet: Bool = false
    @State private var showAddNewCourseSheet: Bool = false
    
    // Temp Selection States for Adding
    @State private var selectedUserCourseIdToAdd: Int? = nil
    @State private var addCourseUseCount: Int = 1
    
    @State private var selectedProductIdToAdd: Int? = nil
    @State private var addProductQuantity: Int = 1
    @State private var addProductUnitPriceStr: String = ""
    @State private var addProductPaymentMethod: String = "Cash"
    
    @State private var selectedNewCourseIdToAdd: Int? = nil
    @State private var addNewCourseBuyAmount: Int = 1
    @State private var addNewCoursePriceStr: String = ""
    @State private var addNewCourseUseCount: Int = 1
    @State private var addNewCoursePaymentMethod: String = "Cash"
    
    public init(appointment: Appointment, onUpdated: @escaping () -> Void) {
        self.appointment = appointment
        self.onUpdated = onUpdated
    }
    
    // MARK: - Editable Models
    
    public struct EditableCourseUsage: Identifiable, Equatable {
        public var id: UUID = UUID()
        public var user_course_id: Int
        public var course_name: String
        public var use_count: Int
        public var max_remaining: Int
        public var default_price: Double?
    }
    
    public struct EditableProductSale: Identifiable, Equatable {
        public var id: UUID = UUID()
        public var product_id: Int
        public var product_name: String
        public var quantity: Int
        public var unit_price: Double
        public var payment_method: String
        
        public var totalAmount: Double {
            return unit_price * Double(quantity)
        }
    }
    
    public struct EditableNewCourse: Identifiable, Equatable {
        public var id: UUID = UUID()
        public var course_id: Int
        public var course_name: String
        public var buy_amount: Int
        public var custom_total_price: Double?
        public var use_count: Int
        public var payment_method: String
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                if isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(Theme.emerald)
                        Text("載入履約與產品銷售明細中...")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 18) {
                            // 1. Customer & Appointment Profile Card
                            summaryCard
                            
                            // 2. Customer Profile & Questionnaire Quick Action Bar
                            clientActionButtonsCard
                            
                            // 3. Courses Used Section (課程履約扣堂)
                            coursesUsedSection
                            
                            // 4. Products Sold Section (現場銷售產品)
                            productsSoldSection
                            
                            // 5. New Courses Bought Section (現場加購方案)
                            newCoursesBoughtSection
                            
                            // 6. Save Button
                            Button {
                                saveFulfillmentChanges()
                            } label: {
                                HStack(spacing: 8) {
                                    if isSaving {
                                        ProgressView().tint(.white)
                                    } else {
                                        Image(systemName: "checkmark.seal.fill")
                                        Text("儲存履約修改")
                                            .font(.system(size: 15, weight: .bold))
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Theme.emerald)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .shadow(color: Theme.emerald.opacity(0.3), radius: 8, x: 0, y: 4)
                            }
                            .disabled(isSaving)
                            .padding(.top, 6)
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("編輯履約與產品明細")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .toast(message: $toast)
            .task {
                await loadAllData()
            }
            .sheet(isPresented: $showQuestionnaireSheet) {
                QuestionnaireSheet(userId: appointment.user_id, clientName: appointment.displayClientName)
            }
            .sheet(isPresented: $showDetailSheet) {
                AppointmentDetailSheet(appointment: appointment)
            }
            .sheet(isPresented: $showAddCourseUsageSheet) {
                addCourseUsageModal
            }
            .sheet(isPresented: $showAddProductSheet) {
                addProductModal
            }
            .sheet(isPresented: $showAddNewCourseSheet) {
                addNewCourseModal
            }
        }
    }
    
    // MARK: - Summary & Action Views
    
    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Circle()
                    .fill(Theme.emerald)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Text(String(appointment.displayClientName.prefix(1)))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                    )
                
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(appointment.displayClientName)
                            .font(.system(size: 17, weight: .black))
                            .foregroundStyle(Theme.textPrimary)
                        
                        Text("會員 #\(appointment.user_id)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(Theme.textMuted)
                    }
                    
                    if let phone = appointment.client_phone, !phone.isEmpty {
                        Text("電話: \(phone)")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Spacer()
                
                StatusBadgeView(
                    text: "已完成履約",
                    color: Theme.success,
                    bgColor: Theme.successBg,
                    iconName: "checkmark.seal.fill"
                )
            }
            
            Divider()
            
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "number")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.emerald)
                    Text("單號: \(appointment.appointment_code)")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                }
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.emerald)
                    Text("服務日期: \(appointment.date)")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .padding(16)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    private var clientActionButtonsCard: some View {
        HStack(spacing: 10) {
            Button {
                showQuestionnaireSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "list.clipboard.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text("調閱顧客問卷")
                        .font(.system(size: 13, weight: .bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Theme.emerald.opacity(0.1))
                .foregroundStyle(Theme.emerald)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Theme.emerald.opacity(0.3), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            
            Button {
                showDetailSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text("完整會員資料")
                        .font(.system(size: 13, weight: .bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Theme.surface)
                .foregroundStyle(Theme.textPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Theme.border, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }
    
    // MARK: - Section 1: Courses Used (已扣除包套)
    
    private var coursesUsedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Theme.emerald)
                    Text("1. 課程履約扣堂明細")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.emerald)
                }
                
                Spacer()
                
                Button {
                    addCourseUseCount = 1
                    selectedUserCourseIdToAdd = availableUserPackagesToAdd.first?.id
                    showAddCourseUsageSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("選擇扣抵包套")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.emerald.opacity(0.1))
                    .foregroundStyle(Theme.emerald)
                    .clipShape(Capsule())
                }
            }
            
            if editableCoursesUsed.isEmpty {
                Text("尚未選擇任何扣抵之會員包堂")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(editableCoursesUsed.enumerated()), id: \.element.id) { index, item in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.course_name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                            
                            if let price = item.default_price {
                                Text("單堂定價: \(Int(price).formattedCurrency)")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.textMuted)
                            }
                        }
                        
                        Spacer()
                        
                        // Stepper for use_count
                        HStack(spacing: 6) {
                            Button {
                                if editableCoursesUsed[index].use_count > 1 {
                                    editableCoursesUsed[index].use_count -= 1
                                }
                            } label: {
                                Image(systemName: "minus")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(editableCoursesUsed[index].use_count > 1 ? Theme.emerald : Theme.textMuted)
                                    .frame(width: 26, height: 26)
                                    .background(Theme.surface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(editableCoursesUsed[index].use_count <= 1)
                            
                            Text("扣 \(item.use_count) 堂")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.emerald)
                                .frame(minWidth: 50)
                            
                            Button {
                                editableCoursesUsed[index].use_count += 1
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Theme.emerald)
                                    .frame(width: 26, height: 26)
                                    .background(Theme.surface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        
                        // Delete item button
                        Button {
                            editableCoursesUsed.remove(at: index)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.danger)
                                .padding(7)
                                .background(Theme.dangerBg)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                }
            }
        }
        .padding(16)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
    }
    
    // MARK: - Section 2: Products Sold (現場銷售產品)
    
    private var productsSoldSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "bag.fill")
                        .foregroundStyle(Theme.emerald)
                    Text("2. 現場購買產品明細")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.emerald)
                }
                
                Spacer()
                
                Button {
                    addProductQuantity = 1
                    if let firstProd = catalogProducts.first {
                        selectedProductIdToAdd = firstProd.id
                        addProductUnitPriceStr = String(Int(firstProd.selling_price))
                    }
                    showAddProductSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("新增購買產品")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.emerald.opacity(0.1))
                    .foregroundStyle(Theme.emerald)
                    .clipShape(Capsule())
                }
            }
            
            if editableProductsSold.isEmpty {
                Text("本次預約無加購實體保養品")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(editableProductsSold.enumerated()), id: \.element.id) { index, item in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.product_name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                            
                            HStack(spacing: 6) {
                                Text("\(Int(item.unit_price).formattedCurrency) x \(item.quantity) 件")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.textSecondary)
                                
                                Text("· \(item.payment_method)")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.emerald)
                            }
                        }
                        
                        Spacer()
                        
                        Text(Int(item.totalAmount).formattedCurrency)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.emerald)
                        
                        // Delete product button
                        Button {
                            editableProductsSold.remove(at: index)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.danger)
                                .padding(7)
                                .background(Theme.dangerBg)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                }
            }
        }
        .padding(16)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
    }
    
    // MARK: - Section 3: New Courses Bought (現場加購新方案)
    
    private var newCoursesBoughtSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "cart.badge.plus")
                        .foregroundStyle(Theme.pending)
                    Text("3. 現場加購新方案記錄")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.pending)
                }
                
                Spacer()
                
                Button {
                    addNewCourseBuyAmount = 1
                    addNewCourseUseCount = 1
                    if let firstCourse = catalogCourses.first, let cId = firstCourse.id {
                        selectedNewCourseIdToAdd = cId
                        addNewCoursePriceStr = String(Int(firstCourse.price))
                    }
                    showAddNewCourseSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("加購新方案")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.pendingBg)
                    .foregroundStyle(Theme.pending)
                    .clipShape(Capsule())
                }
            }
            
            if editableNewCoursesBought.isEmpty {
                Text("本次預約無現場購買新包套")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(editableNewCoursesBought.enumerated()), id: \.element.id) { index, item in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.course_name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                            
                            HStack(spacing: 6) {
                                Text("購買 \(item.buy_amount) 堂 · 當下扣 \(item.use_count) 堂")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.textSecondary)
                                
                                Text("· \(item.payment_method)")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.pending)
                            }
                        }
                        
                        Spacer()
                        
                        if let price = item.custom_total_price {
                            Text(Int(price).formattedCurrency)
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.emerald)
                        }
                        
                        // Delete new course button
                        Button {
                            editableNewCoursesBought.remove(at: index)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.danger)
                                .padding(7)
                                .background(Theme.dangerBg)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                }
            }
        }
        .padding(16)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
    }
    
    // MARK: - Sub Modals (Add Items)
    
    private var availableUserPackagesToAdd: [UserCourse] {
        let alreadyAddedIds = Set(editableCoursesUsed.map { $0.user_course_id })
        return userPackages.filter { !alreadyAddedIds.contains($0.id) }
    }
    
    private var addCourseUsageModal: some View {
        NavigationStack {
            Form {
                Section("選擇會員既有包套") {
                    if availableUserPackagesToAdd.isEmpty {
                        Text("該會員已無其他可選擇的包套")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.textMuted)
                    } else {
                        Picker("包套方案", selection: $selectedUserCourseIdToAdd) {
                            ForEach(availableUserPackagesToAdd) { uc in
                                Text("\(uc.course_name ?? "方案") (剩餘 \(uc.remaining_count) 堂)").tag(uc.id as Int?)
                            }
                        }
                    }
                }
                
                Section("扣除堂數") {
                    Stepper("本次扣除: \(addCourseUseCount) 堂", value: $addCourseUseCount, in: 1...50)
                }
            }
            .navigationTitle("新增扣抵包套")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showAddCourseUsageSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("加入") {
                        if let ucId = selectedUserCourseIdToAdd,
                           let uc = userPackages.first(where: { $0.id == ucId }) {
                            editableCoursesUsed.append(EditableCourseUsage(
                                user_course_id: uc.id,
                                course_name: uc.course_name ?? "包套方案",
                                use_count: addCourseUseCount,
                                max_remaining: uc.remaining_count,
                                default_price: uc.unitPrice
                            ))
                        }
                        showAddCourseUsageSheet = false
                    }
                    .disabled(selectedUserCourseIdToAdd == nil)
                    .bold()
                }
            }
        }
        .presentationDetents([.medium])
    }
    
    private var addProductModal: some View {
        NavigationStack {
            Form {
                Section("選擇購買商品") {
                    Picker("商品項目", selection: $selectedProductIdToAdd) {
                        ForEach(catalogProducts) { p in
                            if let pId = p.id {
                                Text("\(p.name) (庫存: \(p.stock_quantity))").tag(pId as Int?)
                            }
                        }
                    }
                    .onChange(of: selectedProductIdToAdd) { _, newId in
                        if let found = catalogProducts.first(where: { $0.id == newId }) {
                            addProductUnitPriceStr = String(Int(found.selling_price))
                        }
                    }
                }
                
                Section("數量與特惠單價") {
                    Stepper("購買數量: \(addProductQuantity) 件", value: $addProductQuantity, in: 1...100)
                    
                    HStack {
                        Text("單價 (NT$)")
                        Spacer()
                        TextField("單價", text: $addProductUnitPriceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section("收款支付方式") {
                    Picker("支付方式", selection: $addProductPaymentMethod) {
                        Text("現金 (Cash)").tag("Cash")
                        Text("LINE Pay").tag("Line Pay")
                        Text("信用卡 (Credit Card)").tag("Credit Card")
                        Text("銀行轉帳 (Bank Transfer)").tag("Bank Transfer")
                    }
                }
            }
            .navigationTitle("新增購買產品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showAddProductSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("加入") {
                        if let pId = selectedProductIdToAdd,
                           let p = catalogProducts.first(where: { $0.id == pId }) {
                            let price = Double(addProductUnitPriceStr) ?? p.selling_price
                            editableProductsSold.append(EditableProductSale(
                                product_id: pId,
                                product_name: p.name,
                                quantity: addProductQuantity,
                                unit_price: price,
                                payment_method: addProductPaymentMethod
                            ))
                        }
                        showAddProductSheet = false
                    }
                    .disabled(selectedProductIdToAdd == nil)
                    .bold()
                }
            }
        }
        .presentationDetents([.medium])
    }
    
    private var addNewCourseModal: some View {
        NavigationStack {
            Form {
                Section("選擇加購課程方案") {
                    Picker("課程方案", selection: $selectedNewCourseIdToAdd) {
                        ForEach(catalogCourses) { c in
                            if let cId = c.id {
                                Text("\(c.name) (\(Int(c.price).formattedCurrency))").tag(cId as Int?)
                            }
                        }
                    }
                    .onChange(of: selectedNewCourseIdToAdd) { _, newId in
                        if let found = catalogCourses.first(where: { $0.id == newId }) {
                            addNewCoursePriceStr = String(Int(found.price * Double(addNewCourseBuyAmount)))
                        }
                    }
                }
                
                Section("堂數與金額") {
                    Stepper("購買總堂數: \(addNewCourseBuyAmount) 堂", value: $addNewCourseBuyAmount, in: 1...100)
                        .onChange(of: addNewCourseBuyAmount) { _, newAmt in
                            if let found = catalogCourses.first(where: { $0.id == selectedNewCourseIdToAdd }) {
                                addNewCoursePriceStr = String(Int(found.price * Double(newAmt)))
                            }
                        }
                    
                    Stepper("當下扣除堂數: \(addNewCourseUseCount) 堂", value: $addNewCourseUseCount, in: 0...addNewCourseBuyAmount)
                    
                    HStack {
                        Text("實收總價 (NT$)")
                        Spacer()
                        TextField("總價", text: $addNewCoursePriceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section("收款支付方式") {
                    Picker("支付方式", selection: $addNewCoursePaymentMethod) {
                        Text("現金 (Cash)").tag("Cash")
                        Text("LINE Pay").tag("Line Pay")
                        Text("信用卡 (Credit Card)").tag("Credit Card")
                        Text("銀行轉帳 (Bank Transfer)").tag("Bank Transfer")
                    }
                }
            }
            .navigationTitle("現場加購新方案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showAddNewCourseSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("加入") {
                        if let cId = selectedNewCourseIdToAdd,
                           let c = catalogCourses.first(where: { $0.id == cId }) {
                            let totalPrice = Double(addNewCoursePriceStr) ?? (c.price * Double(addNewCourseBuyAmount))
                            editableNewCoursesBought.append(EditableNewCourse(
                                course_id: cId,
                                course_name: c.name,
                                buy_amount: addNewCourseBuyAmount,
                                custom_total_price: totalPrice,
                                use_count: addNewCourseUseCount,
                                payment_method: addNewCoursePaymentMethod
                            ))
                        }
                        showAddNewCourseSheet = false
                    }
                    .disabled(selectedNewCourseIdToAdd == nil)
                    .bold()
                }
            }
        }
        .presentationDetents([.medium])
    }
    
    // MARK: - API Calls
    
    private func loadAllData() async {
        isLoading = true
        async let detailTask: APIStandardResponse<AppointmentFulfillmentDetail> = APIService.shared.request(
            path: "/api/appointments/fulfillment",
            queryParams: ["appointment_id": String(appointment.id)]
        )
        async let ucTask: APIStandardResponse<[UserCourse]> = APIService.shared.request(
            path: "/api/users-courses",
            queryParams: ["user_id": String(appointment.user_id)]
        )
        async let courseTask: APIStandardResponse<[Course]> = APIService.shared.request(path: "/api/courses")
        async let prodTask: APIStandardResponse<[Product]> = APIService.shared.request(path: "/api/products")
        async let cashTask: APIStandardResponse<[CashTransaction]> = APIService.shared.request(
            path: "/api/cash-transactions",
            queryParams: ["user_id": String(appointment.user_id)]
        )
        
        do {
            let (detailRes, ucRes, courseRes, prodRes, cashRes) = try await (detailTask, ucTask, courseTask, prodTask, cashTask)
            let loadedCourses = courseRes.data ?? []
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
                self.userPackages = enrichedPackages
                self.catalogCourses = loadedCourses
                self.catalogProducts = prodRes.data ?? []
                
                // Initialize local editable states from backend response
                if let detail = detailRes.data {
                    self.editableCoursesUsed = (detail.courses_used ?? []).compactMap { item in
                        guard let ucId = item.user_course_id else { return nil }
                        let matchedPkg = enrichedPackages.first(where: { $0.id == ucId })
                        return EditableCourseUsage(
                            user_course_id: ucId,
                            course_name: item.course_name ?? "包套方案",
                            use_count: item.use_count ?? 1,
                            max_remaining: item.remaining_count ?? 999,
                            default_price: matchedPkg?.unitPrice ?? item.default_price
                        )
                    }
                    
                    self.editableProductsSold = (detail.products_sold ?? []).compactMap { item in
                        guard let pId = item.product_id else { return nil }
                        return EditableProductSale(
                            product_id: pId,
                            product_name: item.product_name ?? "產品",
                            quantity: item.quantity ?? 1,
                            unit_price: item.unit_price ?? (item.selling_price ?? 0),
                            payment_method: item.payment_method ?? "Cash"
                        )
                    }
                    
                    self.editableNewCoursesBought = (detail.new_courses_bought ?? []).compactMap { item in
                        return EditableNewCourse(
                            course_id: 0,
                            course_name: item.description ?? "現場加購包套",
                            buy_amount: 1,
                            custom_total_price: item.amount,
                            use_count: 1,
                            payment_method: item.payment_method ?? "Cash"
                        )
                    }
                }
                
                self.isLoading = false
            }
        } catch {
            guard !Task.isCancelled && (error as? URLError)?.code != .cancelled && !(error is CancellationError) else {
                await MainActor.run { self.isLoading = false }
                return
            }
            await MainActor.run {
                self.isLoading = false
                self.toast = ToastMessage(message: "載入資料失敗: \(error.localizedDescription)", isError: true)
            }
        }
    }
    
    private func saveFulfillmentChanges() {
        isSaving = true
        
        struct CourseUsagePayload: Codable {
            let user_course_id: Int
            let use_count: Int
        }
        
        struct ProductSalePayload: Codable {
            let product_id: Int
            let quantity: Int
            let custom_unit_price: Double
            let payment_method: String
        }
        
        struct NewCoursePayload: Codable {
            let course_id: Int
            let buy_amount: Int
            let custom_total_price: Double?
            let use_count: Int
            let payment_method: String
        }
        
        struct UpdateFulfillmentBody: Codable {
            let appointment_id: Int
            let courses_used: [CourseUsagePayload]
            let new_courses_bought: [NewCoursePayload]
            let products_sold: [ProductSalePayload]
            let date: String
        }
        
        let payload = UpdateFulfillmentBody(
            appointment_id: appointment.id,
            courses_used: editableCoursesUsed.map { CourseUsagePayload(user_course_id: $0.user_course_id, use_count: $0.use_count) },
            new_courses_bought: editableNewCoursesBought.filter { $0.course_id > 0 }.map { NewCoursePayload(course_id: $0.course_id, buy_amount: $0.buy_amount, custom_total_price: $0.custom_total_price, use_count: $0.use_count, payment_method: $0.payment_method) },
            products_sold: editableProductsSold.map { ProductSalePayload(product_id: $0.product_id, quantity: $0.quantity, custom_unit_price: $0.unit_price, payment_method: $0.payment_method) },
            date: appointment.date
        )
        
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments/fulfillment",
                    method: "PUT",
                    body: payload
                )
                await MainActor.run {
                    self.isSaving = false
                    self.onUpdated()
                    self.toast = ToastMessage(message: "已成功更新履約課程與產品銷售明細！")
                }
                try? await Task.sleep(nanoseconds: 800_000_000)
                await MainActor.run {
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    self.isSaving = false
                    self.toast = ToastMessage(message: "更新失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
