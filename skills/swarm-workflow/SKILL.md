---
name: swarm-workflow
description: 由 Lulu 統籌 Swarm 開發、UI、測試與獨立驗收，依任務風險分工。
version: 4.3.0
---

# Swarm 開發與獨立驗收

## 指揮與分工

- Lulu 用目前對話的模型統一指揮、執行與彙整，重大工作也在原對話完成。日常 effort 用 medium 或 high，難題再調高。
- 只有 Jacky 點名，或需要大型平行研究時，才由 Lulu 另開 Codex `gpt-6.3-astra` Ultra 工作對話，交代範圍、授權、驗收條件，結果回原對話。已在 Ultra 時不重開。無法啟用就說明。保留成員預設，勿重複執行或自行擴權。
- 平常依交付目標、風險、額度與可用性選人和推理強度。小改動由 Lulu 直接做，或交一位開發者。有實益才分工。同一角色、同一任務優先延續對話，只補變更和必要證據。先核對角色與實際模型。新任務、需要隔離、舊模型已停用或不合適時開新對話。
- 開發預設在 Jacky.local 執行。Mac 會自動防休眠，不用手動開 `caffeinate`，也不要手動開關 SleepDisabled。只有脫離連線、會跑超過 30 分鐘的背景工作，才用 `caffeinate -i` 綁住該工作。用繁體中文（台灣）回報，保留技術術語。

## 設計與實作

- 先確認需求邊界、驗收條件與可改檔案。需要設計架構、API 契約、DB schema 或驗收條件時優先交 Claude-Spec。架構預設 Fable 5.2 High，額度不足才暫用 Opus 5.6 High，恢復後切回。先讀相關程式碼，核對實際資料格式。契約清楚時可平行，每個檔案只有一人修改。
- UI 可沿用既有設計。新設計優先由 Gemini-Design 使用官方 Stitch skills 產出畫面與 `DESIGN.md`。Stitch 不可用、缺 key 或需迭代時，由 Lulu 或負責的開發者沿用專案視覺規範補設計、實作或修正。保留設計依據，實作後用瀏覽器核對畫面及互動。
- 核心邏輯、跨模組整合、共用檔、DB、migration、權限、金流與併發優先交 Codex-Dev。frontend、契約清楚的低風險功能、文件可交 Gemini-Dev。Neon 不可用時由 Codex-Dev 接手。各自負責對應測試。
- 改共用檔前由指揮列出呼叫端，追到畫面、API 或帳本。專案有 `.codegraph/` 時優先用 CodeGraph 查依賴。合併後同一輪測過這些路徑才送驗。
- 送驗前實際啟動程式，操作受影響的路徑。專案或上層工作區有 `.claude/skills/verify/SKILL.md` 就照做。都沒有才把這次可行的步驟記到該專案的同一路徑，公司儲存庫只留在本機，不提交。派工與送驗都附上這份檔案的路徑、執行指令與結果，由驗收者自己重跑。
- 修 bug 先寫能重現的失敗測試並確認失敗，修完讓同一測試轉綠。依 Ponytail 原則做最小必要修改，保留輸入驗證、錯誤處理和安全檢查。使用 Headroom 時仍保留可核對的測試證據。

## 驗收與交付

- 測試通過後由 Claude-Accept 獨立驗收，對照契約、防禦規則及邊界反例，不改碼。主驗預設 Opus 5.6 High。主驗無法執行或 Jacky 指定時，由 Claude-QA（Claude 訂閱 Sonnet 5.6 High）接手。實作者用 Opus 時，改由 Claude-QA 或其他非 Opus 成員驗收，不交 Claude-Accept。兩者皆唯讀，不驗自己的實作，不例行重複驗收。共用額度不足時先確認可用性，兩者皆不可用時另選獨立驗收者，無人可驗則標示未驗。
- 僅權限、金流、schema migration、併發或風險不明時，加 Daybreak-Red 一次，只提供相關 diff。若舊對話綁定停用別名或舊模型，另開新對話。以 gpt-6-astra High 搭配單次 `--cyber-access-program daybreak_blue` 啟用 Daybreak Blue 唯讀加驗。核對帳號與模型支援、實際啟動參數、退出碼 0、`turn.completed` 與驗收結論。失敗或降級標示未驗，不得放行。額外 Claude-QA 複核或 Claude-Spec 加審只在 Jacky 點名時做。
- 退件須附能重現的測試或操作、預期和實際結果，否則列為建議。退回原開發者，複驗失敗項目與修正直接影響的路徑，依風險擴大回歸。必要驗收通過才回報完成，列出證據、未驗項目及剩餘風險。
- 工具無法派工時，說明缺少的角色及未驗範圍。自審不能代替獨立驗收。

## 交接紀錄

可沿用專案契約或在 `docs/specs/` 依需要記錄，避免重複撰寫。

- `<feature>.spec.md` 記需求邊界、資料流、API 請求與回應、DB 變更、檔案分工與行數預算、風險、可驗證的驗收條件。
- `<feature>.impl.md` 記變更檔、呼叫端、條件對照、測試指令與實際輸出、高風險 diff 和未測項目。
- `<feature>.verify.md` 記驗收版本、契約與反例結果、重現方式、檔案行號、修正影響與複驗結論。

## 規則溯源

`swarm-workflow` 與 Lulu 的 `swarm-development` 同步，平台名稱依安裝方式調整。
