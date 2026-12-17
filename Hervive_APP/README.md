# 赫琟美學 Hervive iOS 管理 APP (Hervive_APP) 開發完成報告

我們已成功根據 `hervive_admin` 後台管理專案的所有業務邏輯、API 端點與品牌設計語言（#154337 翡翠綠與 #FAF4EE 奶茶暖色調），在 `Hervive_APP` iOS 原生專案中完成了全套管理系統的開發。

---

## 🌟 系統架構總覽

```
Hervive_APP/
├── Hervive_APPApp.swift                  # App 入口與全局狀態注入
├── ContentView.swift                     # 根路由 (認證狀態檢查與視圖切換)
├── Hervive_APP.entitlements             # 推播 entitlements (development；未掛接到簽名設定)
├── Hervive_APP_Production.entitlements  # 推播 entitlements (production；備妥供付費帳號升級)
├── README.md                            # 本文件（注意：會被同步資料夾包進 .app，見下方說明）
├── Config/
│   ├── AppConfig.swift                  # 伺服器端點 (Cloudflare Workers/D1)、儲存常數
│   └── Theme.swift                      # 品牌色彩系統、Double-Bezel 奢華卡片、貨幣格式化
├── Models/
│   ├── AdminUser.swift                  # 管理員登入與驗證模型
│   ├── User.swift                       # 會員/顧客模型
│   ├── Appointment.swift                # 預約單、狀態枚舉、問卷與履約明細模型
│   ├── Beautician.swift                 # 駐店美容師團隊模型
│   ├── Holiday.swift                    # 門市休假與公休排程模型
│   ├── Product.swift                    # 商品與進銷存異動模型
│   ├── Course.swift                     # 課程方案、會員包堂、異動履歷與退款模型
│   ├── Finance.swift                    # 現金收支、實質營收認列與財務總覽模型
│   ├── AdminNotification.swift          # 管理員推播通知與探針狀態模型
│   └── Settings.swift                   # 系統預約開放規則設定模型
├── Services/
│   ├── APIService.swift                 # 異步非同步網路請求客戶端 (Bearer Token 自動注入)
│   ├── AuthService.swift                # 管理員登入驗證、Session 保持與登出
│   └── NotificationService.swift        # 15 秒輕量 ETag 探針輪詢與通知管理
└── Views/
    ├── Components/                      # 品牌共用 UI 元件 (Header, StatCard, Badge, Search, Toast)
    ├── Auth/LoginView.swift             # 高奢美學登入頁與伺服器端點切換
    ├── Dashboard/DashboardView.swift    # 智能營運儀表盤 (4大核心 KPI + 快捷通道 + 會計指引)
    ├── Appointments/                    # 預約管理、詳細資訊、顧客問卷、改期、扣堂點收履約與反向還原
    ├── Calendar/                        # 行事曆排程一覽與公休設定
    ├── Products/                        # 產品目錄、庫存異動登記與單品歷史履歷
    ├── Courses/                         # 課程目錄、會員包堂管理、售課開單、堂數調整、履歷與退款
    ├── Finance/                         # 現金流收支記帳、損益月報與實質營收認列
    ├── Analytics/                       # 商業數據洞察 (週/月/季/年營收與美容師業績)
    ├── Settings/                        # 預約天數規則、線上預約開關、美容師團隊 CRUD 與帳號
    ├── Notifications/                   # 管理員通知抽屜 (分頁、已讀、刪除與清空)
    └── MainTabView.swift                # 5 大核心分頁導航
```

---

## 📱 核心功能亮點

### 1. 品牌高奢美學視覺系統
- **Double-Bezel 雙層卡片**: 採用 `#154337` 翡翠綠微透明外邊框與純白內卡，營造現代醫美沙龍高端質感。
- **毛玻璃浮動頂欄**: 動態顯示當前頁面標題、麵包屑標籤與即時推播鈴鐺。

### 2. 智能營運儀表盤 (Dashboard)
- 即時計算門市 4 大關鍵營運指標：
  1. **本月實質履約營收**
  2. **本月未完成預約組數**
  3. **本日新增預約筆數**
  4. **產品庫存成本總價值**
- 快速捷徑直達預約點收清單與財務損益報表。

### 3. 預約管理與扣堂履約 (Appointments Hub)
- **多維篩選**: 快速切換「進行中/待處理」、「待審核」、「已確認」、「已完成」、「已取消」與「全部預約」。
- **指派美容師**: 卡片內嵌下拉選單，即時同步指派結果至 Cloudflare D1。
- **顧客問卷與條款**: 一鍵調閱顧客膚況、過敏紀錄、生活習慣與服務條款簽署狀態。
- **改期改時彈窗**: 快速調整排約日期與起始時段。
- **扣堂點收履約**: 勾選顧客現存包堂自動扣除，或現場加購新方案並當下使用，自動連動產生實質營收與現金收支。
- **已完成預約反向還原**: 誤點完成時支援一鍵反向還原，自動復原顧客包堂堂數與庫存。

### 4. 產品與進銷存管理 (Products & Inventory)
- 完整支援商品名稱、成本價、售價、現有庫存。
- 進銷存 4 大異動類型（進貨 Purchase、銷售 Sale、門市耗用 Usage、盤點調整 Adjustment）。
- 單品歷史進銷存履歷即時調閱。

### 5. 課程方案與會員包堂 (Courses & Packages)
- 課程目錄方案管理。
- 門市售課開單（會員搜尋、方案選擇、堂數倍數、自訂總價、支付方式）。
- 會員包套管理（堂數調整、已用罄切換、扣堂履歷檢視、退款核銷試算）。

### 6. 財務收支與數據洞察 (Finance & Analytics)
- 現金收支明細記帳與分類。
- 實質到店服務營收認列。
- 週報、月報、季報、年報維度切換，分析毛利率結構與各美容師實質業績貢獻。

### 7. 門市排程、系統設定與推播中心
- 視覺化排程月曆與全天/時段/每週公休設定。
- 線上預約開放天數與總開關隨時調整。
- 15 秒輕量 ETag 探針輪詢，節省 Cloudflare 讀取額度。

---

## 🚀 專案驗證與啟動方式

1. **開啟 Xcode 專案**:
   點擊開啟 `/Users/vulcan1202/Documents/hervive管理APP/Hervive_APP/Hervive_APP.xcodeproj`。
2. **編譯並執行**:
   選擇 iOS Simulator (例如 iPhone 16 Pro / iOS 18) 或實體 iOS 裝置，點擊 **Run (⌘ + R)** 即可啟動。
3. **登入後台**:
   - 預設連線端點為 Cloudflare Workers 後端 (`https://reserve-backend.jmes7062121.workers.dev`)。
   - 輸入管理員帳號與密碼即可開始使用完整的門市管理功能。

---

## 📲 推播（APNs）設定與目前限制

### 現況（2026-12-17）

- App 目前以**免費個人開發者帳號（Personal Team，Team ID: 7H7BP3DT6M）**簽名。
- 免費帳號的 provisioning profile **不支援** `aps-environment` entitlement，因此：
  - `Hervive_APP.entitlements`（development）與 `Hervive_APP_Production.entitlements`（production）皆**未掛接到簽名設定**（未設定 `CODE_SIGN_ENTITLEMENTS`）。專案使用 Xcode 同步資料夾（`PBXFileSystemSynchronizedRootGroup`），兩檔會自動出現在 Xcode 導覽器中；實測 .app 內不會被包入這兩個檔案，無需手動加入專案參考。
  - 真機上的遠端推播註冊（`registerForRemoteNotifications`）無法使用；僅本地通知與模擬器推播測試可用。
- 此為刻意維持的狀態（見 commit `8421643`）：免費帳號強行加上 entitlements 會導致簽名失敗、App 無法安裝到真機。

### 升級付費帳號（$99/年）後的啟用步驟

1. 確認開發者後台 App ID `com.hervive.Hervive` 已啟用 Push Notifications（Automatic signing 下 Xcode 通常會自動同步）。
2. Xcode 中選取 target **Hervive_APP → Signing & Capabilities**。
3. entitlements 設定**二選一（互斥，切勿混用）**：
   - **做法 A：交給 Xcode 管理（建議）**——點 **+ Capability** 加入 **Push Notifications**。Xcode 會自動將 Debug 與 Release 兩個組態的 `CODE_SIGN_ENTITLEMENTS` 指向同一份 entitlements 檔，並依簽名環境自動處理 `aps-environment`（日常執行用 development、distribution 用 production）。採此做法時 `Hervive_APP_Production.entitlements` 即非必要，可保留當備份或刪除。
   - **做法 B：手動依組態指定**——不要使用 + Capability 按鈕（否則 Xcode 會照做法 A 的行為覆寫設定），改在兩個組態的 Build Settings 手動設定：
     - Debug：`CODE_SIGN_ENTITLEMENTS = Hervive_APP/Hervive_APP.entitlements`（aps-environment = development）
     - Release／Archive：`CODE_SIGN_ENTITLEMENTS = Hervive_APP/Hervive_APP_Production.entitlements`（aps-environment = production）
4. **一併調整 Release 簽名身份**：目前 Release 組態為 `CODE_SIGN_IDENTITY = "Apple Development"`。正式發布前應改為 `Apple Distribution`，或直接移除該 override 讓 Automatic signing 決定；否則即使 Release 掛上 production entitlements，也可能出現「profile 不含 entitlement」的簽名錯誤，或產出不能上架的 archive。（現在勿改：免費帳號沒有 Distribution 憑證，改了反而會壞掉 Release 組態的簽名。）
5. Archive 後驗證 entitlements：
   ```
   codesign -d --entitlements :- <.app 路徑>
   ```
   輸出應包含 `<key>aps-environment</key><string>production</string>`。
6. 後端 APNs 推送環境：若用 `.p8` token 驗證，只需把 host 改為 `api.push.apple.com`（不用換憑證）；若用憑證驗證，則改用 production 憑證。最後以 TestFlight 真機實測推播送達。

> 注意：免費帳號無法上架 App Store 或 TestFlight；若要正式發布，升級付費帳號是必要前提。
