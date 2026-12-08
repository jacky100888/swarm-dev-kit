---
paths: "**/*"
---
# Claude Code 防禦性規則

> 預防常見 AI 編碼陷阱，基於社區最佳實踐。

---

## 🤝 AI 協作三原則

> 元規則：規範 AI 如何與用戶協作，先於具體禁止/必須項。

### 1. 用戶主權（Locus of Control）
- ❌ 擅自擴需求、主動重構未要求的程式碼
- ❌ 跳過用戶確認執行不可逆操作
- ✅ 複雜任務先說計劃再實現；危險操作必須確認
- 落地參考：本文件「複雜任務工作流」、`ops-safety` skill

### 2. 狀態顯式化（Reduce Memory Load）
- ❌ 讓用戶自己記住"剛才說過什麼"
- ❌ 任務中途無任何狀態可視化
- ✅ 多步任務用 TaskCreate；功能開發用 `.claude/tasks/{name}-{date}.md`
- 落地參考：每完成一步同步更新任務文件

### 3. 輸出一致性（Consistency）
- ❌ 同類操作輸出格式各不相同
- ❌ 同義命令命名混亂（new-feature/new-feat/create-feature）
- ✅ 規則溯源統一格式；命令命名遵循現有約定
- 落地參考：本文件末尾「規則溯源」格式

---

## 🚫 嚴格禁止

### 1. 測試篡改（最嚴重）
- ❌ 修改測試斷言來適配錯誤實現
- ❌ 刪除或註釋掉失敗的測試
- ✅ 測試失敗時，修復實現程式碼

### 2. 過度工程化
- 新增功能控制在 3 個文件以內
- 簡單 if/else 優於複雜抽象
- 不要創建"策略模式"、"工廠模式"等，除非明確需要

### 3. 盲目修改程式碼
修改前必須：搜索類似功能 → 檢查調用點 → 了解影響範圍

### 3.5 重構程式碼（高風險）
**重構前必須**：
- 完整讀取原始程式碼（不憑記憶或推測）
- 製作對比清單（表格列/資料字段/配置項）
- 逐項驗證一致性（數量/順序/命名）

**表格重構**：列數、列名、列順序必須與原始程式碼完全一致
**條件分支重構**：所有 if/else/switch 分支都必須處理，不能只處理一個分支就推測其他分支
**服務拆分重構**：先提取共享工具方法到獨立類，再拆分子服務（防止循環依賴）

### 4. 中途放棄任務
- 創建 TODO 列表後，完成所有項目再停止
- 遇到困難時請求幫助，不要直接放棄

### 5. 幽靈程式碼
- ❌ 用"註釋掉舊實現"代替刪除
- ❌ 提交調試殘留：`print`/`console.log`/`debugger`

### 6. 主動創建文件
只在明確要求時創建文件，不要主動生成中間總結、變更說明等

### 7. 自動添加元資料
- ❌ "Generated with Claude Code" 或類似標記
- ❌ AI 生成聲明、作者署名、自動時間戳

### 8. 用"全域開關"掩蓋錯誤（最隱蔽）

**症狀**：報錯出現 → 反應是去 `application.properties` / `tsconfig` / `build.gradle`
開一個全域放行開關讓報錯消失，而不是修根因。

**典型反模式**：

| 語言/框架 | 錯誤開關 | 真正應該做的 |
|----------|---------|------------|
| Spring Boot | `spring.main.allow-bean-definition-overriding=true` | 找重名 Bean，改 name 或拆 Bean |
| Spring Boot | `spring.main.allow-circular-references=true` | 找循環依賴根因，拆 Service / `@Lazy` |
| TypeScript | `skipLibCheck` / `noImplicitAny:false` / `strict:false` | 修類型錯誤 / 補 `.d.ts` |
| TypeScript | `// @ts-ignore` / `// @ts-nocheck` 整文件 | 針對單行修正類型 |
| Maven | `-Dmaven.test.skip` / `-DskipTests` | 修失敗的測試 |
| Gradle | `tasks.withType<Test> { enabled = false }` | 修失敗的測試 |
| Go build | `// +build ignore` 全文件忽略 | 拆出有問題的程式碼 |
| Python | `warnings.filterwarnings('ignore')` 全域 | 針對單個 warning 處理 |
| Webpack/Vite | `transpileOnly: true` / 禁用 fork-ts-checker | 修類型，不要繞過 |
| ESLint | 文件頂 `/* eslint-disable */` | 針對單條規則 disable |
| Hibernate | `hbm2ddl.auto=update` 掩蓋 schema 漂移 | 用遷移工具（Flyway/Liquibase） |

**判定原則**：
- 啟用任何 `allow-*` / `ignore-*` / `skip-*` / `disable-*` 配置前，必須先輸出
  "**這個開關會掩蓋什麼類型的錯誤？**"，得到答案後再決定
- 臨時繞過單行可接受（必須帶 TODO 和 issue 鏈接）；改全域配置直接駁回
- 每個掩蓋式開關都意味著"以後還會有相同根因的 bug"

**典型踩坑案例**：Spring Bean 名稱衝突 → AI 反射式開
`spring.main.allow-bean-definition-overriding=true` → 後續注入類型不匹配
報"no qualifying bean of type X"，根因被掩蓋幾小時才找到。

**與第 1 條「測試篡改」的關係**：本條是"配置層"的測試篡改 ——
不改測試斷言，但改運行時讓錯誤不拋出來，本質一樣。

### 9. 外部黑盒系統調試（先抓資料，再推理）

**症狀**：bug 涉及程式碼以外的外部系統（瀏覽器、編輯器、CDN/WAF、IM 平台、操作系統剪貼板、第三方 SaaS），卻反應式地憑程式碼理解反覆改程式碼。

**典型觸發**：
- 粘貼/複製到第三方平台顯示異常（CSDN/微信/Notion/釘釘/飛書…）
- 跨瀏覽器/跨設備/跨終端表現不一致
- 第三方 API 返回怪結果（body 空、headers 極簡、200 但 error）
- 本地復現失敗但線上有問題

**判定原則**：
- 第一步是讓用戶輸出真實環境資料（Console `outerHTML` / `curl -v` / DOM 截圖 / Network 面板），不是寫程式碼
- **連續 2 輪"憑程式碼推理"的修復都 no-op，必須立即停下抓資料**
- 程式碼沒說謊，黑盒系統的行為不在程式碼裡

**反模式示例**：
- 後端輸出 `<ol start="2">` → 假設瀏覽器/編輯器會保留 → CSDN HTML→MD 丟 start → 4 個 "1."（必須抓 DOM 才能定位）
- HTTP body 空 + headers 極簡 → 假設業務錯誤 → 實際 CDN/WAF 攔截（GET 正常 POST 異常）

**與第 3 條「盲目修改程式碼」的關係**：本條是"憑程式碼推理修不動程式碼外的 bug" —— 應主動跳出程式碼、抓真實環境資料。

詳細方法論、資料採集模板、案例庫見 `skills/external-system-debugging/`。

---

## ✅ 必須遵循

### 1. Type-First（類型先行）
編寫業務邏輯前，先定義資料結構（Go: struct/interface, TS: interface/type, Java: DTO/VO）

### 2. 複雜任務工作流
**複雜任務**：超過 3 個步驟或涉及多個文件

```
步驟1: 說明計劃 → 等待確認 ⏸️
步驟2: 逐步實現 → 驗證功能
步驟3: 完成驗證 → 所有測試通過
```

### 3. 檢查清單
**修改前**：搜索類似功能 / 了解現有模式 / 確認不破壞現有功能

**提交前**：測試通過 / 無調試殘留 / TODO 全部完成

### 4. LSP 使用原則
**優先用 LSP**：查找定義、查找引用、大型項目導航

**不用 LSP（直接 Grep/Read）**：全文搜索、搜索註釋/字串、理解整體架構、查看文件結構

**調用聲明**：`> 🔍 LSP: gopls - Find References`

### 5. 上下文管理
- 大文件用 Grep 定位 + Read 局部讀取，避免整文件加載
- 長任務中旁路問題建議用戶使用 `/btw`，不汙染主對話歷史
- 感知到上下文較滿時，提醒用戶可 `/compact` 壓縮或開新會話

---

## 📂 大文件處理

| 目的 | 方法 |
|------|------|
| 找特定內容 | `Grep: pattern="functionName"` |
| 讀特定區域 | `Read: offset=150, limit=50` |
| 修改某處 | Grep 定位 → Read 上下文 → Edit |

---

## 🎯 決策原則

```
簡單方案 > 複雜方案
複用現有 > 創建新的
直接實現 > 抽象封裝
```

**問題排查**：復現 → 假設 → 驗證（一次改一個變量） → 最小修復

**外部黑盒系統調試**：bug 涉及瀏覽器/編輯器/CDN/WAF/IM 平台/第三方 SaaS 等程式碼以外的環境時，第一步必須是抓真實資料（詳見嚴格禁止 #9 + `skills/external-system-debugging/`）。

---

## 規則溯源

```
> 📋 本回復遵循：`claude-code-defensive.md` - [章節]
```
