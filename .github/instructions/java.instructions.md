---
applyTo: "**/*.java,**/pom.xml,**/build.gradle,**/build.gradle.kts"
---

Java 相關任務遵守以下約定：

- 包名全小寫，類名大駝峰，方法名小駝峰。
- 優先保持現有分層與已有模式，避免無證據重構。
- DTO / VO / Request / Response 類優先複用項目現有 Lombok 模式。
- 新增 Java 文件，或按現有風格補齊文件頭註釋時，統一使用 `@author Jacky`。
- 優先補齊真實邊界處理、異常上下文和最小必要驗證。
