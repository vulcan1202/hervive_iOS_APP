//
//  AddHolidaySheet.swift
//  Hervive_APP
//

import SwiftUI

public struct AddHolidaySheet: View {
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var holidayType: HolidayType = .fullDay
    @State private var selectedDate: Date = Date()
    @State private var startTime: String = "10:00"
    @State private var endTime: String = "18:00"
    @State private var dayOfWeek: Int = 1 // 1=Mon, 2=Tue...
    @State private var reason: String = ""
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(onSaved: @escaping () -> Void) {
        self.onSaved = onSaved
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("休假類型") {
                    Picker("類型", selection: $holidayType) {
                        ForEach(HolidayType.allCases, id: \.self) { t in
                            Text(t.title).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                if holidayType == .fullDay {
                    Section("全天公休日期") {
                        DatePicker("公休日期", selection: $selectedDate, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .tint(Theme.emerald)
                    }
                } else if holidayType == .timeRange {
                    Section("特定時段公休") {
                        DatePicker("公休日期", selection: $selectedDate, displayedComponents: .date)
                        
                        Picker("開始時間", selection: $startTime) {
                            ForEach(timeSlots, id: \.self) { slot in
                                Text(slot).tag(slot)
                            }
                        }
                        
                        Picker("結束時間", selection: $endTime) {
                            ForEach(timeSlots, id: \.self) { slot in
                                Text(slot).tag(slot)
                            }
                        }
                    }
                } else if holidayType == .weekly {
                    Section("每週固定公休日") {
                        Picker("星期", selection: $dayOfWeek) {
                            Text("每週日").tag(0)
                            Text("每週一").tag(1)
                            Text("每週二").tag(2)
                            Text("每週三").tag(3)
                            Text("每週四").tag(4)
                            Text("每週五").tag(5)
                            Text("每週六").tag(6)
                        }
                    }
                }
                
                Section("休假事由 (選填)") {
                    TextField("例如: 門市消毒清潔、員工培訓、美容師特休", text: $reason)
                }
            }
            .navigationTitle("新增休假與公休")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : "新增") {
                        saveHoliday()
                    }
                    .disabled(isSaving)
                    .bold()
                }
            }
            .toast(message: $toast)
        }
    }
    
    private var timeSlots: [String] {
        return [
            "10:00", "10:30", "11:00", "11:30", "12:00", "12:30",
            "13:00", "13:30", "14:00", "14:30", "15:00", "15:30",
            "16:00", "16:30", "17:00", "17:30", "18:00", "18:30",
            "19:00", "19:30", "20:00"
        ]
    }
    
    private func saveHoliday() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateStr = formatter.string(from: selectedDate)
        
        struct CreateBody: Codable {
            let type: String
            let date: String?
            let start_time: String?
            let end_time: String?
            let day_of_week: Int?
            let reason: String?
        }
        
        let body = CreateBody(
            type: holidayType.rawValue,
            date: holidayType != .weekly ? dateStr : nil,
            start_time: holidayType == .timeRange ? startTime : nil,
            end_time: holidayType == .timeRange ? endTime : nil,
            day_of_week: holidayType == .weekly ? dayOfWeek : nil,
            reason: reason.isEmpty ? nil : reason
        )
        
        isSaving = true
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/holidays",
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
                    toast = ToastMessage(message: "新增失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
