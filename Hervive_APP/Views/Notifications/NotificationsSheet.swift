//
//  NotificationsSheet.swift
//  Hervive_APP
//

import SwiftUI

public struct NotificationsSheet: View {
    @ObservedObject var notificationService = NotificationService.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedTab: String = "all" // "all", "appointment", "financial"
    
    public init() {}
    
    private var filteredNotifications: [AdminNotification] {
        notificationService.notifications.filter { n in
            if selectedTab == "appointment" {
                return n.isAppointment
            } else if selectedTab == "financial" {
                return n.isFinancial
            }
            return true
        }
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Filter Tabs
                    Picker("分類", selection: $selectedTab) {
                        Text("全部 (\(notificationService.notifications.count))").tag("all")
                        Text("預約通知").tag("appointment")
                        Text("財務週月報").tag("financial")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)
                    
                    if notificationService.isLoading && notificationService.notifications.isEmpty {
                        Spacer()
                        ProgressView("載入通知訊息...")
                            .tint(Theme.emerald)
                        Spacer()
                    } else if filteredNotifications.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "bell.slash")
                                .font(.system(size: 40))
                                .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                            Text("尚無任何通知訊息")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                    } else {
                        List {
                            ForEach(filteredNotifications) { item in
                                notificationRow(item)
                                    .listRowBackground(item.read ? Color.white : Theme.emerald.opacity(0.04))
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            Task { await notificationService.deleteNotification(id: item.id) }
                                        } label: {
                                            Label("刪除", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .listStyle(.plain)
                        .refreshable {
                            await notificationService.fetchNotifications()
                        }
                    }
                }
            }
            .navigationTitle("管理通知中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("全部已讀") {
                        Task { await notificationService.markAllAsRead() }
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.emerald)
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button("清空全部") {
                            Task { await notificationService.clearAllNotifications() }
                        }
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.danger)
                        
                        Button("關閉") { dismiss() }
                            .font(.system(size: 14, weight: .bold))
                    }
                }
            }
            .task {
                await notificationService.fetchNotifications()
            }
        }
    }
    
    private func notificationRow(_ item: AdminNotification) -> some View {
        Button {
            Task { await notificationService.markAsRead(id: item.id) }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: item.systemIconName)
                    .font(.system(size: 18))
                    .foregroundStyle(item.iconColor)
                    .frame(width: 36, height: 36)
                    .background(item.iconColor.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(item.title)
                            .font(.system(size: 14, weight: item.read ? .medium : .bold))
                            .foregroundStyle(Theme.textPrimary)
                        
                        Spacer()
                        
                        if !item.read {
                            Circle()
                                .fill(Theme.danger)
                                .frame(width: 7, height: 7)
                        }
                    }
                    
                    Text(item.message)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                    
                    Text(item.time)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Theme.textMuted)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
