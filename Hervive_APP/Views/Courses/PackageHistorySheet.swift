//
//  PackageHistorySheet.swift
//  Hervive_APP
//

import SwiftUI

public struct PackageHistorySheet: View {
    public let package: UserCourse
    @Environment(\.dismiss) private var dismiss
    
    @State private var histories: [UserCourseHistory] = []
    @State private var isLoading: Bool = true
    @State private var toast: ToastMessage? = nil
    
    public init(package: UserCourse) {
        self.package = package
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                if isLoading {
                    ProgressView("載入扣堂異動履歷...")
                        .tint(Theme.emerald)
                } else if histories.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "ticket")
                            .font(.system(size: 40))
                            .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                        Text("此包套尚無任何扣堂或異動紀錄")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            // Package Info Header Card
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(package.client_name ?? "會員")
                                        .font(.system(size: 16, weight: .black))
                                        .foregroundStyle(Theme.textPrimary)
                                    Spacer()
                                    Text("\(package.remaining_count) / \(package.amount) 堂")
                                        .font(.system(size: 16, weight: .black, design: .monospaced))
                                        .foregroundStyle(Theme.emerald)
                                }
                                
                                HStack {
                                    Text(package.course_name ?? "方案")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                    
                                    Spacer()
                                    
                                    HStack(spacing: 4) {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 10))
                                            .foregroundStyle(Theme.textSecondary)
                                        Text("創立: \(package.displayCreatedAt)")
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                
                                Divider()
                                
                                HStack {
                                    Text("合約實收: \(Int(package.totalPrice).formattedCurrency)")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Theme.textSecondary)
                                    
                                    Spacer()
                                    
                                    Text("實購單堂: \(Int(package.unitPrice).formattedCurrency)")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                }
                            }
                            .padding(14)
                            .doubleBezelCard(outerPadding: 2, cornerRadius: 16)
                            
                            // History Entries List
                            LazyVStack(spacing: 12) {
                                ForEach(histories) { h in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 6) {
                                                StatusBadgeView(
                                                    text: h.displayAction,
                                                    color: (h.amount_change ?? 0) < 0 ? Theme.danger : Theme.success,
                                                    bgColor: (h.amount_change ?? 0) < 0 ? Theme.dangerBg : Theme.successBg
                                                )
                                                if let created = h.created_at {
                                                    Text(created)
                                                        .font(.system(size: 11, design: .monospaced))
                                                        .foregroundStyle(Theme.textMuted)
                                                }
                                            }
                                            
                                            if let notes = h.notes, !notes.isEmpty {
                                                Text(notes)
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(Theme.textPrimary)
                                            }
                                            if let apptDate = h.appointment_date {
                                                Text("預約日期: \(apptDate)")
                                                    .font(.system(size: 11))
                                                    .foregroundStyle(Theme.textSecondary)
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        if let chg = h.amount_change {
                                            Text("\(chg > 0 ? "+\(chg)" : "\(chg)") 堂")
                                                .font(.system(size: 16, weight: .black, design: .rounded))
                                                .foregroundStyle(chg < 0 ? Theme.danger : Theme.success)
                                        }
                                    }
                                    .padding(14)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
                                }
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("\(package.client_name ?? "") - \(package.course_name ?? "") 履歷")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .toast(message: $toast)
            .task {
                await fetchHistory()
            }
        }
    }
    
    private func fetchHistory() async {
        isLoading = true
        do {
            let res: APIStandardResponse<[UserCourseHistory]> = try await APIService.shared.request(
                path: "/api/users-courses/history",
                queryParams: ["user_course_id": String(package.id)]
            )
            await MainActor.run {
                self.histories = res.data ?? []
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
