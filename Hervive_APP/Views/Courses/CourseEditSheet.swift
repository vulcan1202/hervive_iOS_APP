//
//  CourseEditSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct CourseEditSheet: View {
    public let course: Course?
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var name: String = ""
    @State private var description: String = ""
    @State private var priceStr: String = "0"
    @State private var costStr: String = "0"
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init(course: Course?, onSaved: @escaping () -> Void) {
        self.course = course
        self.onSaved = onSaved
    }
    
    public var isEditing: Bool { course != nil }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("課程方案資料") {
                    TextField("方案名稱 (例如: 深層水光活膚護理 10 堂)", text: $name)
                    TextField("方案說明 (包含服務內容、流程或贈品)", text: $description)
                }
                
                Section("價格與成本") {
                    HStack {
                        Text("門市定價 (NT$)")
                        Spacer()
                        TextField("價格", text: $priceStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("耗材預估成本 (NT$)")
                        Spacer()
                        TextField("成本", text: $costStr)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .navigationTitle(isEditing ? "編輯課程方案" : "新增課程方案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "儲存中..." : "儲存") {
                        saveCourse()
                    }
                    .disabled(isSaving || name.isEmpty)
                    .bold()
                }
            }
            .toast(message: $toast)
            .onAppear {
                if let c = course {
                    self.name = c.name
                    self.description = c.description ?? ""
                    self.priceStr = String(Int(c.price))
                    self.costStr = String(Int(c.cost ?? 0))
                }
            }
        }
    }
    
    private func saveCourse() {
        let price = Double(priceStr) ?? 0
        let cost = Double(costStr) ?? 0
        
        isSaving = true
        Task {
            do {
                if let c = course, let cId = c.id {
                    let updated = Course(
                        id: cId,
                        name: name,
                        description: description.isEmpty ? nil : description,
                        price: price,
                        cost: cost
                    )
                    let _: APIStandardResponse<EmptyData>? = try await APIService.shared.request(
                        path: "/api/courses",
                        method: "PUT",
                        body: updated
                    )
                } else {
                    let newCourse = Course(
                        name: name,
                        description: description.isEmpty ? nil : description,
                        price: price,
                        cost: cost
                    )
                    let _: APIStandardResponse<EmptyData>? = try await APIService.shared.request(
                        path: "/api/courses",
                        method: "POST",
                        body: newCourse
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
