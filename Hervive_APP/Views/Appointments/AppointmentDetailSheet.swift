//
//  AppointmentDetailSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct AppointmentDetailSheet: View {
    public let appointment: Appointment
    @Environment(\.dismiss) private var dismiss
    
    public init(appointment: Appointment) {
        self.appointment = appointment
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        // Client Profile Card
                        VStack(spacing: 14) {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Theme.emerald)
                                    .frame(width: 50, height: 50)
                                    .overlay(
                                        Text(String(appointment.displayClientName.prefix(1)))
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundStyle(.white)
                                    )
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(appointment.displayClientName)
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(appointment.isGhostClient ? Color.purple : Theme.emerald)
                                        
                                        Text("第 \(appointment.visitCount) 次履約")
                                            .font(.system(size: 10, weight: .black, design: .monospaced))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.orange.opacity(0.12))
                                            .foregroundStyle(Color.orange)
                                            .clipShape(Capsule())
                                    }
                                    
                                    Text("會員編號: #\(appointment.user_id)")
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                
                                Spacer()
                            }
                            
                            Divider()
                            
                            infoRow(icon: "phone.fill", label: "聯絡電話", value: appointment.client_phone ?? "未填寫")
                            infoRow(icon: "envelope.fill", label: "電子信箱", value: appointment.client_email ?? "未填寫")
                            infoRow(icon: "person.fill", label: "性別", value: appointment.client_gender ?? "未填寫")
                            infoRow(icon: "birthday.cake.fill", label: "生日", value: appointment.client_birthday ?? "未填寫")
                            infoRow(icon: "checkmark.seal.fill", label: "履約次數", value: "第 \(appointment.visitCount) 次履約")
                        }
                        .padding(16)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                        
                        // Appointment Detail Card
                        VStack(alignment: .leading, spacing: 14) {
                            Text("預約排程資訊")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.emerald)
                            
                            Divider()
                            
                            infoRow(icon: "number.circle.fill", label: "預約單號", value: appointment.appointment_code)
                            infoRow(icon: "calendar", label: "預約日期", value: appointment.date)
                            infoRow(icon: "clock.fill", label: "預約時段", value: "\(appointment.start_time) \(appointment.end_time ?? "")")
                            infoRow(icon: "scissors", label: "指派美容師", value: appointment.displayBeauticianName)
                            infoRow(icon: "checkmark.seal.fill", label: "當前狀態", value: appointment.parsedStatus.title)
                            
                            if let notes = appointment.notes, !notes.isEmpty {
                                infoRow(icon: "note.text", label: "管理員備註", value: notes)
                            }
                            if let userNotes = appointment.user_notes, !userNotes.isEmpty {
                                infoRow(icon: "text.bubble.fill", label: "顧客預約備註", value: userNotes)
                            }
                        }
                        .padding(16)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("預約與顧客詳細資料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }
    
    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(Theme.emeraldLight)
                .frame(width: 20)
            
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 90, alignment: .leading)
            
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            
            Spacer()
        }
    }
}
