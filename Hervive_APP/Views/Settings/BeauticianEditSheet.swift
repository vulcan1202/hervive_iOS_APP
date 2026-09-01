//
//  BeauticianEditSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct BeauticianEditSheet: View {
    public let beautician: Beautician?
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var name: String = ""
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(beautician: Beautician?, onSaved: @escaping () -> Void) {
        self.beautician = beautician
        self.onSaved = onSaved
    }
    
    public var isEditing: Bool { beautician != nil }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("美容師姓名") {
                    TextField("請輸入美容師名稱 (例如: Emily, Lynn, Anna)", text: $name)
                }
            }
            .navigationTitle(isEditing ? "編輯美容師" : "新增美容師")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : "儲存") {
                        saveBeautician()
                    }
                    .disabled(isSaving || name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .bold()
                }
            }
            .toast(message: $toast)
            .onAppear {
                if let b = beautician {
                    self.name = b.name
                }
            }
        }
    }
    
    private func saveBeautician() {
        isSaving = true
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        
        Task {
            do {
                if let b = beautician {
                    let updated = Beautician(id: b.id, name: trimmed)
                    let _: APIStandardResponse<EmptyData>? = try await APIService.shared.request(
                        path: "/api/beauticians",
                        method: "PUT",
                        body: updated
                    )
                } else {
                    struct CreateBody: Codable {
                        let name: String
                    }
                    let _: APIStandardResponse<EmptyData>? = try await APIService.shared.request(
                        path: "/api/beauticians",
                        method: "POST",
                        body: CreateBody(name: trimmed)
                    )
                }
                
                await MainActor.run {
                    isSaving = false
                    onSaved()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    toast = ToastMessage(message: "儲存失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
