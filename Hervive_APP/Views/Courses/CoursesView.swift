//
//  CoursesView.swift
//  Hervive_APP
//

import SwiftUI

public struct CoursesView: View {
    @State private var courses: [Course] = []
    @State private var userPackages: [UserCourse] = []
    @State private var users: [User] = []
    @State private var selectedTab: String = "packages" // "packages", "catalog"
    @State private var searchText: String = ""
    @State private var showFinishedPackages: Bool = false
    
    // Package Date Filter states
    @State private var selectedPackageDatePreset: String = "all" // "all", "today", "this_week", "this_month", "custom"
    @State private var customPackageStartDate: Date = Date()
    @State private var customPackageEndDate: Date = Date()
    
    @State private var isLoading: Bool = false
    @State private var toast: ToastMessage? = nil
    
    // Sheets state
    @State private var showAddCourseSheet: Bool = false
    @State private var editingCourse: Course? = nil
    @State private var showSellPackageSheet: Bool = false
    @State private var editingPackage: UserCourse? = nil
    @State private var historyPackage: UserCourse? = nil
    @State private var refundPackage: UserCourse? = nil
    @State private var courseToDelete: Course? = nil
    @State private var packageToDelete: UserCourse? = nil
    @State private var showDeleteCourseAlert: Bool = false
    @State private var showDeletePackageAlert: Bool = false
    
    public init() {}
    
    private var packageDateFilterRange: (start: String?, end: String?) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedPackageDatePreset {
        case "today":
            let s = formatter.string(from: now)
            return (s, s)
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
            let s = formatter.string(from: customPackageStartDate)
            let e = formatter.string(from: customPackageEndDate)
            return (min(s, e), max(s, e))
        default:
            return (nil, nil)
        }
    }
    
    public var filteredCourses: [Course] {
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return courses
        }
        let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
        return courses.filter { $0.name.lowercased().contains(q) }
    }
    
    public var filteredPackages: [UserCourse] {
        return userPackages.filter { p in
            if !showFinishedPackages && p.isFinished {
                return false
            }
            
            // Date filter on displayCreatedAt (purchase_date or created_at)
            let (startD, endD) = packageDateFilterRange
            let pkgDate = p.displayCreatedAt
            if let s = startD, !s.isEmpty {
                if pkgDate != "未記錄" && pkgDate < s { return false }
            }
            if let e = endD, !e.isEmpty {
                if pkgDate != "未記錄" && pkgDate > e { return false }
            }
            
            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
                let cName = (p.course_name ?? "").lowercased()
                let uName = (p.client_name ?? "").lowercased()
                let phone = (p.client_phone ?? "").lowercased()
                if !cName.contains(q) && !uName.contains(q) && !phone.contains(q) {
                    return false
                }
            }
            return true
        }.sorted { ($0.created_at ?? "") > ($1.created_at ?? "") }
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    BrandHeaderView(
                        title: "課程與會員包堂",
                        subtitle: "門市課程方案設定、會員包堂銷售、購買日期篩選與核銷"
                    )
                    
                    // Segmented Tabs
                    Picker("分頁", selection: $selectedTab) {
                        Text("會員已購包堂 (\(userPackages.filter { !$0.isFinished }.count))").tag("packages")
                        Text("課程方案目錄 (\(courses.count))").tag("catalog")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    
                    // Search & Actions Bar
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            SearchBarView(text: $searchText, placeholder: selectedTab == "packages" ? "搜尋會員姓名、電話或課程名稱..." : "搜尋課程方案名稱...")
                            
                            if selectedTab == "packages" {
                                Button {
                                    showSellPackageSheet = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(Theme.emerald)
                                }
                            } else {
                                Button {
                                    showAddCourseSheet = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(Theme.emerald)
                                }
                            }
                        }
                        
                        if selectedTab == "packages" {
                            // Date Filter Pills for Packages
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    HStack(spacing: 3) {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 10))
                                        Text("購買日:")
                                            .font(.system(size: 11, weight: .bold))
                                    }
                                    .foregroundStyle(Theme.textSecondary)
                                    .padding(.trailing, 2)
                                    
                                    packageDatePresetButton(title: "全部日期", key: "all")
                                    packageDatePresetButton(title: "今天售出", key: "today")
                                    packageDatePresetButton(title: "本週", key: "this_week")
                                    packageDatePresetButton(title: "本月", key: "this_month")
                                    packageDatePresetButton(title: "自訂區間", key: "custom")
                                }
                                .padding(.horizontal, 2)
                            }
                            
                            // Custom Date Pickers Bar (when custom is selected)
                            if selectedPackageDatePreset == "custom" {
                                HStack(spacing: 8) {
                                    DatePicker("", selection: $customPackageStartDate, displayedComponents: .date)
                                        .labelsHidden()
                                        .tint(Theme.emerald)
                                    
                                    Text("至")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(Theme.textSecondary)
                                    
                                    DatePicker("", selection: $customPackageEndDate, displayedComponents: .date)
                                        .labelsHidden()
                                        .tint(Theme.emerald)
                                    
                                    Spacer()
                                    
                                    Button {
                                        selectedPackageDatePreset = "all"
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
                            
                            HStack {
                                Toggle(isOn: $showFinishedPackages) {
                                    Text("顯示已用罄包套")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                .tint(Theme.emerald)
                                Spacer()
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)
                    
                    // Content
                    if isLoading && courses.isEmpty && userPackages.isEmpty {
                        Spacer()
                        ProgressView("載入課程與包堂資料中...")
                            .tint(Theme.emerald)
                        Spacer()
                    } else if selectedTab == "packages" {
                        packagesListView
                    } else {
                        catalogListView
                    }
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await fetchAllCourseData()
            }
            .sheet(isPresented: $showAddCourseSheet) {
                CourseEditSheet(course: nil) {
                    Task { await fetchAllCourseData() }
                }
            }
            .sheet(item: $editingCourse) { c in
                CourseEditSheet(course: c) {
                    Task { await fetchAllCourseData() }
                }
            }
            .sheet(isPresented: $showSellPackageSheet) {
                SellPackageSheet(courses: courses, users: users) {
                    Task { await fetchAllCourseData() }
                }
            }
            .sheet(item: $editingPackage) { p in
                EditPackageSheet(package: p) {
                    Task { await fetchAllCourseData() }
                }
            }
            .sheet(item: $historyPackage) { p in
                PackageHistorySheet(package: p)
            }
            .sheet(item: $refundPackage) { p in
                RefundPackageSheet(package: p) {
                    Task { await fetchAllCourseData() }
                }
            }
            .alert("刪除課程方案", isPresented: $showDeleteCourseAlert, presenting: courseToDelete) { c in
                Button("確定刪除", role: .destructive) {
                    deleteCourse(c)
                }
                Button("取消", role: .cancel) {}
            } message: { c in
                Text("確定要從系統中移除「\(c.name)」嗎？")
            }
            .alert("刪除會員包堂", isPresented: $showDeletePackageAlert, presenting: packageToDelete) { p in
                Button("確定刪除", role: .destructive) {
                    deletePackage(p)
                }
                Button("取消", role: .cancel) {}
            } message: { p in
                Text("確定要刪除會員「\(p.client_name ?? "")」未使用的「\(p.course_name ?? "")」包套嗎？\n此操作將同步扣除對應的預收現金收入。")
            }
        }
    }
    
    private func packageDatePresetButton(title: String, key: String) -> some View {
        let isSelected = selectedPackageDatePreset == key
        return Button {
            selectedPackageDatePreset = key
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
    
    // MARK: - Packages List View
    
    private var packagesListView: some View {
        ScrollView {
            if filteredPackages.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "ticket")
                        .font(.system(size: 44))
                        .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                    Text("查無符合條件的會員包堂紀錄")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 60)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredPackages) { p in
                        packageCard(p)
                    }
                }
                .padding(16)
            }
        }
        .refreshable {
            await fetchAllCourseData()
        }
    }
    
    private func packageCard(_ p: UserCourse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(p.client_name ?? "會員")
                            .font(.system(size: 16, weight: .black))
                            .foregroundStyle(Theme.textPrimary)
                        if let phone = p.client_phone {
                            Text(phone)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    
                    Text(p.course_name ?? "包套方案")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.emerald)
                    
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.emerald)
                        Text("創立日期: \(p.displayCreatedAt)")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(p.remaining_count) / \(p.amount) 堂")
                        .font(.system(size: 18, weight: .black, design: .monospaced))
                        .foregroundStyle(p.isFinished ? Theme.textMuted : Theme.emerald)
                    
                    Text("實購單堂約 \(Int(p.unitPrice).formattedCurrency)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            
            // 🌟 成本、毛利與合約實付總額詳細資訊列
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Text("合約實收:")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                    Text(Int(p.totalPrice).formattedCurrency)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.emerald)
                }
                
                if let cost = p.course_cost, cost > 0 {
                    Text("·")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                    
                    HStack(spacing: 3) {
                        Text("單堂成本:")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textMuted)
                        Text(Int(cost).formattedCurrency)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    
                    Text("·")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                    
                    HStack(spacing: 3) {
                        Text("預估毛利:")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textMuted)
                        Text(Int(p.unitMargin).formattedCurrency)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.emerald)
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            
            Divider()
            
            HStack(spacing: 8) {
                Button {
                    historyPackage = p
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.arrow.circlepath")
                        Text("扣堂履歷")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.emerald.opacity(0.1))
                    .foregroundStyle(Theme.emerald)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                Button {
                    editingPackage = p
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "slider.horizontal.3")
                        Text("調整堂數")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.textSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                if !p.isFinished {
                    Button {
                        refundPackage = p
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.uturn.backward")
                            Text("退款")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.warningBg)
                        .foregroundStyle(Theme.warning)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                
                Spacer()
                
                Button {
                    if p.amount != p.remaining_count {
                        toast = ToastMessage(message: "此包套已有履約消耗紀錄（剩餘 \(p.remaining_count) 堂），無法直接刪除。若要結清剩餘堂數請使用「退款」功能。", isError: true)
                    } else {
                        packageToDelete = p
                        showDeletePackageAlert = true
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundStyle(p.amount != p.remaining_count ? Theme.textMuted.opacity(0.4) : Theme.danger)
                        .padding(7)
                        .background(p.amount != p.remaining_count ? Theme.surface : Theme.dangerBg)
                        .clipShape(Circle())
                }
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - Catalog List View
    
    private var catalogListView: some View {
        ScrollView {
            if filteredCourses.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 44))
                        .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                    Text("查無符合條件的課程方案")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 60)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredCourses) { c in
                        courseCard(c)
                    }
                }
                .padding(16)
            }
        }
        .refreshable {
            await fetchAllCourseData()
        }
    }
    
    private func courseCard(_ c: Course) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(c.name)
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(Theme.emerald)
                
                Spacer()
                
                Text(Int(c.price).formattedCurrency)
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.emerald)
            }
            
            if let desc = c.description, !desc.isEmpty {
                Text(desc)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
            }
            
            Divider()
            
            HStack {
                if let cost = c.cost, cost > 0 {
                    Text("預估耗材成本: \(Int(cost).formattedCurrency)")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                }
                
                Spacer()
                
                Button {
                    editingCourse = c
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .padding(7)
                        .background(Theme.surface)
                        .clipShape(Circle())
                }
                
                Button {
                    courseToDelete = c
                    showDeleteCourseAlert = true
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
    
    // MARK: - API
    
    private func fetchAllCourseData() async {
        isLoading = true
        async let courseTask: APIStandardResponse<[Course]> = APIService.shared.request(path: "/api/courses")
        async let pkgTask: APIStandardResponse<[UserCourse]> = APIService.shared.request(path: "/api/users-courses")
        async let userTask: APIStandardResponse<[User]> = APIService.shared.request(path: "/api/users")
        async let cashTask: APIStandardResponse<[CashTransaction]> = APIService.shared.request(path: "/api/cash-transactions")
        
        do {
            let (cRes, pRes, uRes, cashRes) = try await (courseTask, pkgTask, userTask, cashTask)
            let loadedCourses = cRes.data ?? []
            let rawPackages = pRes.data ?? []
            let loadedUsers = uRes.data ?? []
            let loadedCash = cashRes.data ?? []
            
            // 🌟 在 iOS 端進行智能對帳與成本關聯 (Link cash_transactions & courses.cost)
            let enrichedPackages = rawPackages.map { pkg -> UserCourse in
                var updatedPkg = pkg
                
                // 1. 關聯課程預估耗材成本 (course_cost) 與定價
                if let matchedCourse = loadedCourses.first(where: { $0.id == pkg.course_id || $0.name == pkg.course_name }) {
                    updatedPkg.course_cost = matchedCourse.cost
                    if updatedPkg.course_price == nil {
                        updatedPkg.course_price = matchedCourse.price
                    }
                }
                
                // 2. 關聯現金收支 (cash_transactions)，取得實際購買入帳金額
                let matchedIncomeTx = loadedCash.first(where: { tx in
                    guard tx.type == "income" && tx.user_id == pkg.user_id else { return false }
                    // 優先比對明確標籤 (包套#ID)
                    if let desc = tx.description, desc.contains("(包套#\(pkg.id))") {
                        return true
                    }
                    return false
                }) ?? loadedCash.first(where: { tx in
                    guard tx.type == "income" && tx.user_id == pkg.user_id else { return false }
                    // 次要比對：類別與課程名稱
                    let isCourseIncome = tx.category.contains("包套") || tx.category.contains("課程") || tx.category == "課程包套預收"
                    let descMatchesCourse = (tx.description?.contains(pkg.course_name ?? "") ?? false) || (tx.description?.contains("購買") ?? false)
                    return isCourseIncome && descMatchesCourse
                })
                
                if let tx = matchedIncomeTx {
                    updatedPkg.linked_cash_amount = tx.amount
                }
                
                return updatedPkg
            }
            
            await MainActor.run {
                self.courses = loadedCourses
                self.userPackages = enrichedPackages
                self.users = loadedUsers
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
    
    private func deleteCourse(_ course: Course) {
        guard let id = course.id else { return }
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/courses",
                    method: "DELETE",
                    queryParams: ["id": String(id)]
                )
                await fetchAllCourseData()
                await MainActor.run {
                    toast = ToastMessage(message: "已刪除課程方案")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
    
    private func deletePackage(_ package: UserCourse) {
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/users-courses",
                    method: "DELETE",
                    queryParams: ["id": String(package.id)]
                )
                await fetchAllCourseData()
                await MainActor.run {
                    toast = ToastMessage(message: "已刪除包套方案")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
}
