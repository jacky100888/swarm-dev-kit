# .codex/instructions

本目錄存放供 Codex profile 通過 `model_instructions_file` 引用的項目級說明文件。

- 只放 profile 級說明，不替代 `global/AGENTS.md`、`global/rules/` 或 `skills/` 的分層職責。
- 建議一份說明文件對應一個明確用途，避免把無關場景混在同一個文件裡。
- profile 內統一使用相對路徑引用，例如 `./instructions/custom.md`；同步後 profile 位於 `~/.codex/{profile}.config.toml`。
- 通過 `tools/sync-config.sh` 或 `tools\sync-config.bat` 同步後，用戶級落點為 `~/.codex/instructions/`。
- 不寫入項目私有絕對路徑。
