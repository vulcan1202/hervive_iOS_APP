//
//  QuestionnaireSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct QuestionnaireSheet: View {
    public let userId: Int
    public let clientName: String
    @Environment(\.dismiss) private var dismiss
    
    // Form fields
    @State private var howToKnow: String = "instagram"
    @State private var skinType: String = "混合偏乾"
    @State private var concernsText: String = ""
    @State private var habitText: String = ""
    @State private var historyOfTreatments: String = ""
    @State private var allergies: String = ""
    @State private var medicalHistory: String = ""
    @State private var notes: String = ""
    @State private var agreedToTerms: Bool = false
    
    // UI states
    @State private var isLoading: Bool = true
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    @State private var showTermsModal: Bool = false
    
    // Options
    private let howToKnowOptions: [(key: String, title: String)] = [
        ("instagram", "Instagram"),
        ("friend", "朋友推薦"),
        ("search", "搜尋引擎"),
        ("other", "其他管道")
    ]
    
    private let skinTypeOptions = ["乾性肌", "中性肌", "油性肌", "混合偏乾", "混合偏油", "敏感脆弱肌"]
    private let presetConcernTags = ["粉刺毛孔", "痘痘發炎", "暗沉斑點", "乾燥脫屑", "細紋鬆弛", "泛紅過敏", "膚色不均", "眼周暗沉"]
    
    public init(userId: Int, clientName: String) {
        self.userId = userId
        self.clientName = clientName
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
                        Text("載入顧客問卷中...")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            // 1. 來源管道
                            howToKnowSection
                            
                            // 2. 膚質類型
                            skinTypeSection
                            
                            // 3. 肌膚困擾與改善重點
                            concernsSection
                            
                            // 4. 保養習慣
                            habitSection
                            
                            // 5. 美容護膚歷史與健康評估
                            historyAndMedicalSection
                            
                            // 6. 其他補充備註
                            notesSection
                            
                            // 7. 課程服務約定事項 (共 7 項規範)
                            termsBannerSection
                            
                            // 8. 儲存按鈕
                            saveButton
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("顧客諮詢問卷 - \(clientName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .toast(message: $toast)
            .task {
                await fetchQuestionnaire()
            }
            .sheet(isPresented: $showTermsModal) {
                TermsAgreementModal(isAgreed: $agreedToTerms)
            }
        }
    }
    
    // MARK: - 1. 來源管道
    
    private var howToKnowSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "megaphone.fill")
                    .foregroundStyle(Theme.emerald)
                Text("如何得知本店")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(howToKnowOptions, id: \.key) { opt in
                    let isSelected = (howToKnow == opt.key)
                    Button {
                        howToKnow = opt.key
                    } label: {
                        HStack {
                            Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 13))
                            Text(opt.title)
                                .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(isSelected ? Theme.emerald.opacity(0.1) : Theme.surface)
                        .foregroundStyle(isSelected ? Theme.emerald : Theme.textPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(isSelected ? Theme.emerald : Theme.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - 2. 膚質類型
    
    private var skinTypeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.emerald)
                Text("自評肌膚類型")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(skinTypeOptions, id: \.self) { type in
                    let isSelected = (skinType == type)
                    Button {
                        skinType = type
                    } label: {
                        Text(type)
                            .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(isSelected ? Theme.emerald : Theme.surface)
                            .foregroundStyle(isSelected ? .white : Theme.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(isSelected ? Theme.emerald : Theme.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - 3. 肌膚困擾與改善重點
    
    private var concernsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.bubble.fill")
                    .foregroundStyle(Theme.emerald)
                Text("肌膚困擾與改善重點")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            
            // Preset tag chips
            FlowLayout(spacing: 6) {
                ForEach(presetConcernTags, id: \.self) { tag in
                    let isSelected = isConcernSelected(tag)
                    Button {
                        toggleConcernTag(tag)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: isSelected ? "checkmark" : "plus")
                                .font(.system(size: 10, weight: .bold))
                            Text(tag)
                                .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(isSelected ? Theme.emerald : Theme.surface)
                        .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(isSelected ? Theme.emerald : Theme.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Custom concerns input
            TextField("自訂或補充困擾 (例如：兩頰泛紅、閉鎖粉刺...)", text: $concernsText)
                .font(.system(size: 13))
                .padding(10)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - 4. 日常保養習慣
    
    private var habitSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "drop.fill")
                    .foregroundStyle(Theme.emerald)
                Text("日常保養與清潔習慣")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            
            TextField("例如：早晚洗面乳、每日防曬、每週敷面膜兩次、目前有使用A醇...", text: $habitText)
                .font(.system(size: 13))
                .padding(10)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - 5. 美容護膚歷史與健康評估
    
    private var historyAndMedicalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "cross.case.fill")
                    .foregroundStyle(Theme.danger)
                Text("美容護膚歷史與健康評估")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("過往做臉或醫美經驗")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                TextField("近半年雷射、酸類換膚或定期做臉（無則填無）", text: $historyOfTreatments)
                    .font(.system(size: 13))
                    .padding(10)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("過敏原 / 藥物保養品過敏")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                TextField("例如：酒精、香精、特定成分過敏（無則填無）", text: $allergies)
                    .font(.system(size: 13))
                    .padding(10)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("特殊健康狀況 / 病史")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                TextField("例如：懷孕中、哺乳期、心血管疾病、服用口服A酸（無則填無）", text: $medicalHistory)
                    .font(.system(size: 13))
                    .padding(10)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - 6. 其他備註
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "note.text")
                    .foregroundStyle(Theme.emerald)
                Text("其他補充備註 / 美容師註記")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            
            TextEditor(text: $notes)
                .frame(minHeight: 70)
                .padding(6)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - 7. 課程服務約定事項卡片
    
    private var termsBannerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !agreedToTerms {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "shield.lefthalf.filled.trianglebadge.exclamationmark")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.warning)
                    
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("課程服務約定確認事項")
                                .font(.system(size: 14, weight: .black))
                                .foregroundStyle(Theme.textPrimary)
                            
                            Text("尚未確認")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Theme.warningBg)
                                .foregroundStyle(Theme.warning)
                                .clipShape(Capsule())
                        }
                        
                        Text("依美學服務規範，送出問卷前必須先點開下方彈窗「詳閱 7 項規定」，並於彈窗內完成打勾確認。")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Button {
                    showTermsModal = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.plaintext.fill")
                        Text("點此開啟規定彈窗並於視窗內打勾同意 (共 7 項)")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Theme.warning)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: Theme.warning.opacity(0.3), radius: 4, y: 2)
                }
            } else {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(Theme.success)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("課程服務約定確認事項")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                            
                            Text("已完成同意")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Theme.successBg)
                                .foregroundStyle(Theme.success)
                                .clipShape(Capsule())
                        }
                        
                        Text("已於規定彈窗內詳閱 7 項規範並確認「本人確認資料屬實並同意接受課程」。")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    
                    Spacer()
                    
                    Button {
                        showTermsModal = true
                    } label: {
                        Text("重看規定")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Theme.surface)
                            .foregroundStyle(Theme.emerald)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.border, lineWidth: 1))
                    }
                }
            }
        }
        .padding(14)
        .doubleBezelCard(
            outerPadding: 2,
            cornerRadius: 18,
            borderColor: agreedToTerms ? Theme.success.opacity(0.3) : Theme.warning.opacity(0.3)
        )
    }
    
    // MARK: - 8. 儲存按鈕
    
    private var saveButton: some View {
        Button {
            saveQuestionnaire()
        } label: {
            HStack(spacing: 6) {
                if isSaving {
                    ProgressView()
                        .tint(.white)
                } else if !agreedToTerms {
                    Image(systemName: "lock.fill")
                } else {
                    Image(systemName: "checkmark.circle.fill")
                }
                
                Text(isSaving ? "儲存中..." : (agreedToTerms ? "確認儲存問卷" : "未同意規定 (須點開彈窗確認)"))
            }
            .font(.system(size: 15, weight: .bold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(agreedToTerms ? Theme.emerald : Color.gray.opacity(0.3))
            .foregroundStyle(agreedToTerms ? .white : Theme.textMuted)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: agreedToTerms ? Theme.emerald.opacity(0.3) : Color.clear, radius: 6, y: 3)
        }
        .disabled(!agreedToTerms || isSaving)
    }
    
    // MARK: - Helper Methods
    
    private func isConcernSelected(_ tag: String) -> Bool {
        let parts = concernsText.split(separator: "、").map { $0.trimmingCharacters(in: .whitespaces) }
        return parts.contains(tag)
    }
    
    private func toggleConcernTag(_ tag: String) {
        var parts = concernsText.split(separator: "、").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if let idx = parts.firstIndex(of: tag) {
            parts.remove(at: idx)
        } else {
            parts.append(tag)
        }
        concernsText = parts.joined(separator: "、")
    }
    
    // MARK: - API Calls
    
    private func fetchQuestionnaire() async {
        isLoading = true
        do {
            let res: APIStandardResponse<Questionnaire> = try await APIService.shared.request(
                path: "/api/questionnaires",
                queryParams: ["user_id": String(userId)]
            )
            await MainActor.run {
                if let q = res.data {
                    self.howToKnow = q.how_to_know ?? "instagram"
                    self.skinType = q.skin_type ?? "混合偏乾"
                    self.concernsText = q.concerns ?? ""
                    self.habitText = q.Habit ?? ""
                    self.historyOfTreatments = q.history_of_treatments ?? ""
                    self.allergies = q.allergies ?? ""
                    self.medicalHistory = q.medical_history ?? ""
                    self.notes = q.notes ?? ""
                    self.agreedToTerms = q.agreed_to_terms ?? false
                }
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
    
    private func saveQuestionnaire() {
        guard agreedToTerms else {
            showTermsModal = true
            toast = ToastMessage(message: "請先開啟規定彈窗完成勾選同意！", isError: true)
            return
        }
        
        isSaving = true
        Task {
            do {
                let payload = Questionnaire(
                    user_id: userId,
                    how_to_know: howToKnow,
                    history_of_treatments: historyOfTreatments.trimmingCharacters(in: .whitespaces).isEmpty ? nil : historyOfTreatments,
                    allergies: allergies.trimmingCharacters(in: .whitespaces).isEmpty ? nil : allergies,
                    medical_history: medicalHistory.trimmingCharacters(in: .whitespaces).isEmpty ? nil : medicalHistory,
                    skin_type: skinType,
                    concerns: concernsText.trimmingCharacters(in: .whitespaces).isEmpty ? nil : concernsText,
                    Habit: habitText.trimmingCharacters(in: .whitespaces).isEmpty ? nil : habitText,
                    notes: notes.trimmingCharacters(in: .whitespaces).isEmpty ? nil : notes,
                    agreed_to_terms: true
                )
                
                let _: APIStandardResponse<Questionnaire> = try await APIService.shared.request(
                    path: "/api/questionnaires",
                    method: "POST",
                    body: payload
                )
                
                await MainActor.run {
                    self.isSaving = false
                    self.toast = ToastMessage(message: "✅ 顧客諮詢問卷儲存成功！")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        dismiss()
                    }
                }
            } catch {
                await MainActor.run {
                    self.isSaving = false
                    self.toast = ToastMessage(message: "問卷儲存失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}

// MARK: - 📜 課程服務約定確認事項彈窗 (Terms Agreement Modal)

public struct TermsAgreementModal: View {
    @Binding public var isAgreed: Bool
    @Environment(\.dismiss) private var dismiss
    
    @State private var tempAgreed: Bool = false
    
    private let termsList: [String] = [
        "肌膚更新週期約 28 天，效果依個人體質不同。",
        "課程後可能出現短暫泛紅、乾燥、代謝反應，屬正常現象。",
        "本課程非醫療行為，無法保證立即改善。",
        "術後請務必加強保濕與防曬。",
        "已主動告知懷孕、服藥、皮膚疾病等狀況。",
        "如有不適將立即聯繫赫璀美學。",
        "當月活動方案皆為優惠價格，故若需退費按原價計算。"
    ]
    
    public init(isAgreed: Binding<Bool>) {
        self._isAgreed = isAgreed
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        // Header info
                        VStack(spacing: 6) {
                            HStack(spacing: 6) {
                                Image(systemName: "doc.text.fill")
                                    .foregroundStyle(Theme.emerald)
                                Text("赫璀美學 · 服務約定事項")
                                    .font(.system(size: 13, weight: .bold, design: .serif))
                                    .foregroundStyle(Theme.emerald)
                            }
                            
                            Text("請仔細閱讀以下所有服務約定規範，確認後請於下方完成打勾同意：")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 8)
                        
                        // 7 Terms List Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle.fill")
                                    .foregroundStyle(Theme.emerald)
                                Text("本人已了解並同意以下 7 項事項：")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Theme.emerald)
                            }
                            
                            Divider()
                            
                            ForEach(Array(termsList.enumerated()), id: \.offset) { idx, term in
                                HStack(alignment: .top, spacing: 10) {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 11, weight: .black, design: .monospaced))
                                        .foregroundStyle(.white)
                                        .frame(width: 20, height: 20)
                                        .background(Theme.emerald)
                                        .clipShape(Circle())
                                    
                                    Text(term)
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.textPrimary)
                                        .lineSpacing(3)
                                }
                            }
                        }
                        .padding(16)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                        
                        // Agreement Checkbox Box
                        Button {
                            tempAgreed.toggle()
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: tempAgreed ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(tempAgreed ? Theme.emerald : Theme.warning)
                                
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text("本人確認資料屬實並同意接受課程")
                                            .font(.system(size: 14, weight: .black))
                                            .foregroundStyle(Theme.textPrimary)
                                        Text("*")
                                            .foregroundStyle(Theme.danger)
                                    }
                                    
                                    Text(tempAgreed ? "✅ 已勾選同意服務條款規範" : "請點擊勾選此框以確認同意")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(tempAgreed ? Theme.success : Theme.warning)
                                }
                                
                                Spacer()
                            }
                            .padding(14)
                            .background(tempAgreed ? Theme.successBg : Theme.warningBg)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(tempAgreed ? Theme.success : Theme.warning, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                        
                        // Confirmation Button
                        Button {
                            if !tempAgreed {
                                return
                            }
                            isAgreed = true
                            dismiss()
                        } label: {
                            Text(tempAgreed ? "確認同意並完成" : "請先勾選上方同意條款")
                                .font(.system(size: 15, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(tempAgreed ? Theme.emerald : Color.gray.opacity(0.3))
                                .foregroundStyle(tempAgreed ? .white : Theme.textMuted)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(!tempAgreed)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("課程服務約定事項")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear {
                tempAgreed = isAgreed
            }
        }
    }
}

// MARK: - Flow Layout Helper for Tags

private struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        var height: CGFloat = 0
        var x: CGFloat = 0
        var y: CGFloat = 0
        var maxHeightInRow: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += maxHeightInRow + spacing
                maxHeightInRow = 0
            }
            maxHeightInRow = max(maxHeightInRow, size.height)
            x += size.width + spacing
        }
        height = y + maxHeightInRow
        return CGSize(width: width, height: height)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var maxHeightInRow: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += maxHeightInRow + spacing
                maxHeightInRow = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            maxHeightInRow = max(maxHeightInRow, size.height)
            x += size.width + spacing
        }
    }
}
