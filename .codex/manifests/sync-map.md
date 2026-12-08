# .codex 同步映射

本目錄是項目級權威源，不直接作為 Codex 原生倉庫入口使用。當前 `tools/sync-config.sh` 已按以下映射部署：

| 源路徑 | 目標路徑 | 策略 |
|------|------|------|
| `.codex/global/AGENTS.md` | `~/.codex/AGENTS.md` | 受管區塊合併，不整文件覆蓋 |
| `.codex/global/rules/*.rules` | `~/.codex/rules/` | 增量複製，文件名保留 `cc-` 前綴 |
| `.codex/instructions/*.md` | `~/.codex/instructions/` | 增量複製，清理當前項目受管文件 |
| `.codex/skills/*` | `~/.agents/skills/` | 增量複製，保留目錄名 |
| `.codex/templates/` | `~/.codex/templates/` | 增量複製，供 workflow skill 複用模板 |
| `.codex/tasks/` | `~/.codex/tasks/` | 僅同步目錄骨架與佔位文件，保證其他項目可繼承任務目錄 |
| `.codex/{tasks,templates}` 骨架 | `~/.codex/project-template/.codex/` | 為其他項目提供可複製的項目級 `.codex` 目錄骨架 |
| `.codex/profiles/*.toml` | `~/.codex/{profile}.config.toml` | 增量複製，文件名從 `{profile}.toml` 轉為 `{profile}.config.toml` |

## 不同步內容

- `.codex/manifests/`
- `.codex/.env`（本地實際代理配置，已加入 `.gitignore`）
- `.codex/.env.example`（僅作為可選代理模板，避免自動覆蓋用戶本地 `~/.codex/.env`）

## 特殊同步說明

- `tools/sync-config.sh` 會確保 `~/.codex/templates/` 與 `~/.codex/tasks/` 存在
- `~/.codex/tasks/` 僅同步目錄骨架與佔位文件，不覆蓋其他項目運行時新增的任務文件
- `tools/sync-config.sh` 還會生成 `~/.codex/project-template/.codex/`，供其他項目直接複製項目級 `.codex` 骨架
- `tools/sync-config.sh` 會移除舊版 `~/.codex/config.toml` 中的 swarm-dev-kit profiles 受管區塊，並改用 Codex 0.134.0+ 支持的獨立 profile 文件
- 其他項目若未自帶 `.codex/tasks/`，應先複製該骨架到項目根目錄，再使用 `new-feature`

## 明確禁止

- 不刪除 `~/.codex/` 運行態文件
- 不覆蓋 `~/.codex/auth.json`
- 不覆蓋 `~/.codex/history.jsonl`
- 不覆蓋日誌、sqlite、cache
- 不改用戶現有預設 provider/model/base_url
- 不寫入項目私有絕對路徑
- 不覆蓋用戶已有非 swarm-dev-kit profile 文件
