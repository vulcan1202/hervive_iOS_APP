//
//  EditTimeSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct EditTimeSheet: View {
    public let appointment: Appointment
    public var onSaved: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDate: Date = Date()
    @State private var selectedTimeStr: String = "12:00"
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(appointment: Appointment, onSaved: @escaping () -> Void) {
        self.appointment = appointment
        self.onSaved = onSaved
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("預約顧客與單號") {
                    HStack {
                        Text("顧客姓名")
                        Spacer()
                        Text(appointment.displayClientName)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    HStack {
                        Text("單號")
                        Spacer()
                        Text(appointment.appointment_code)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Section("調整新日期與時間") {
                    DatePicker("預約日期", selection: $selectedDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .tint(Theme.emerald)
                    
                    Picker("起始時間", selection: $selectedTimeStr) {
                        ForEach(availableTimeSlots, id: \.self) { slot in
                            Text(slot).tag(slot)
                        }
                    }
                }
            }
            .navigationTitle("調整預約時間")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : "確認改期") {
                        saveNewTime()
                    }
                    .disabled(isSaving)
                    .bold()
                }
            }
            .toast(message: $toast)
            .onAppear {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd"
                if let d = formatter.date(from: appointment.date) {
                    selectedDate = d
                }
                selectedTimeStr = appointment.start_time
            }
        }
    }
    
    private var availableTimeSlots: [String] {
        return [
            "10:00", "10:30", "11:00", "11:30", "12:00", "12:30",
            "13:00", "13:30", "14:00", "14:30", "15:00", "15:30",
            "16:00", "16:30", "17:00", "17:30", "18:00", "18:30",
            "19:00", "19:30", "20:00"
        ]
    }
    
    private func saveNewTime() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateStr = formatter.string(from: selectedDate)
        
        isSaving = true
        Task {
            struct PatchBody: Codable {
                let id: Int
                let date: String
                let start_time: String
            }
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments",
                    method: "PATCH",
                    body: PatchBody(id: appointment.id, date: dateStr, start_time: selectedTimeStr)
                )
                await MainActor.run {
                    isSaving = false
                    onSaved()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    toast = ToastMessage(message: "改期失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
