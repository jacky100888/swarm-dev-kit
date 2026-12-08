---
name: cc-storage-url-safety
description: 當使用 MinIO/OSS/S3 等對象存儲、設計文件上傳下載功能時觸發。提供存儲 URL 策略選擇規範，防止 URL 過期、訪問失敗等問題。
---

# 存儲 URL 策略選擇規範

當使用 MinIO/OSS/S3 等對象存儲時，正確選擇 URL 生成策略。

---

## 陷阱 #1: 頭像等長期資源使用預簽名 URL

**場景**: 頭像、Logo、商品圖等需要長期訪問的資源

### 問題根因

預簽名 URL 有時效限制（MinIO/S3 最大 7 天），頭像等長期資源會過期導致無法訪問。

### 錯誤示例

```java
// ❌ 錯誤: 預簽名 URL 最大 7 天，頭像會過期
String avatarUrl = minioService.getPresignedUrl(filePath, 60 * 24 * 365);
// IllegalArgumentException: expiry must be minimum 1 second to maximum 7 days

// ❌ 錯誤: 即使設置 7 天，頭像也會在 7 天后失效
String avatarUrl = minioService.getPresignedUrl(filePath, 60 * 24 * 7);
// 7 天后用戶頭像顯示"圖片加載失敗"
```

### 正確做法

```java
// ✅ 方案1: 公開 URL（需配置 bucket 公開讀）
public String getPublicUrl(String filePath) {
    String endpoint = minioConfig.getEndpoint();
    if (endpoint.endsWith("/")) {
        endpoint = endpoint.substring(0, endpoint.length() - 1);
    }
    return endpoint + "/" + minioConfig.getBucketName() + "/" + filePath;
}

String avatarUrl = minioService.getPublicUrl(filePath);
// 返回: http://minio:9000/bucket/avatars/xxx.jpeg

// ✅ 方案2: CDN URL（生產環境推薦）
String avatarUrl = cdnService.getCdnUrl(filePath);
// 返回: https://cdn.example.com/avatars/xxx.jpeg
```

---

## URL 策略選擇表

| 資源類型 | 推薦策略 | 有效期 | 適用場景 | 示例 |
|---------|---------|-------|---------|------|
| 頭像/Logo | 公開 URL / CDN | 永久 | 需長期訪問 | 用戶頭像、企業 Logo |
| 商品圖片 | 公開 URL / CDN | 永久 | 需長期訪問 | 電商商品圖、文章配圖 |
| 公開文件 | 公開 URL / CDN | 永久 | 需長期訪問 | 用戶手冊、API 文件 |
| 臨時文件 | 預簽名 URL | 1h-7d | 下載憑證 | 導出的 Excel、臨時分享 |
| 私密文件 | 預簽名 URL | 15min-1h | 臨時授權 | 合同、財務報表 |
| 上傳憑證 | 預簽名 URL | 5min-30min | 客戶端直傳 | 前端直傳 OSS |

---

## 陷阱 #2: 公開 URL 的 Bucket 未配置公開讀

**場景**: 使用公開 URL 但 bucket 策略未配置

### 錯誤示例

```java
// ✅ 程式碼正確生成公開 URL
String avatarUrl = minioService.getPublicUrl(filePath);
// 返回: http://minio:9000/bucket/avatars/xxx.jpeg

// ❌ 但 bucket 未配置公開讀，訪問返回 403 Forbidden
```

### 正確做法

**MinIO 配置公開讀**:

```bash
# 方案1: 使用 mc 命令配置（推薦）
mc anonymous set download minio/bucket/avatars

# 方案2: 使用 bucket policy
mc admin policy attach minio readonly --user=public
```

**Bucket Policy 示例**:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {"AWS": ["*"]},
      "Action": ["s3:GetObject"],
      "Resource": ["arn:aws:s3:::bucket/avatars/*"]
    }
  ]
}
```

**阿里雲 OSS 配置**:

```bash
# 設置 bucket 公共讀
ossutil64 set-acl oss://bucket-name public-read

# 或只設置特定目錄
ossutil64 set-acl oss://bucket-name/avatars/ public-read --recursive
```

---

## 陷阱 #3: 預簽名 URL 的有效期設置不當

**場景**: 臨時文件下載鏈接有效期過長或過短

### 規範

| 場景 | 推薦有效期 | 說明 |
|------|-----------|------|
| 客戶端直傳憑證 | 5-30 分鐘 | 上傳時間通常很短 |
| 臨時分享鏈接 | 1-24 小時 | 用戶可能稍後下載 |
| 導出文件下載 | 1-7 天 | 用戶可能多次下載 |
| 私密文件查看 | 15-60 分鐘 | 安全性要求高 |

### 錯誤示例

```java
// ❌ 錯誤: 客戶端直傳憑證有效期 7 天，安全風險高
String uploadUrl = minioService.getPresignedUrl(filePath, 60 * 24 * 7);

// ❌ 錯誤: 導出文件下載鏈接只有 5 分鐘，用戶可能來不及下載
String downloadUrl = minioService.getPresignedUrl(filePath, 5);
```

### 正確做法

```java
// ✅ 客戶端直傳憑證: 15 分鐘
String uploadUrl = minioService.getPresignedUrl(filePath, 15);

// ✅ 導出文件下載: 24 小時
String downloadUrl = minioService.getPresignedUrl(filePath, 60 * 24);

// ✅ 私密文件查看: 30 分鐘
String viewUrl = minioService.getPresignedUrl(filePath, 30);
```

---

## 陷阱 #4: 前端直傳時未校驗文件類型和大小

**場景**: 前端直傳 OSS，後端生成上傳憑證

### 錯誤示例

```java
// ❌ 錯誤: 未校驗文件類型和大小，任何文件都能上傳
@PostMapping("/upload/token")
public ApiResponse<String> getUploadToken(@RequestParam String filename) {
    String uploadUrl = minioService.getPresignedUrl("uploads/" + filename, 15);
    return ApiResponse.success(uploadUrl);
}
```

### 正確做法

```java
// ✅ 後端校驗文件類型和大小
@PostMapping("/upload/token")
public ApiResponse<UploadToken> getUploadToken(
    @RequestParam String filename,
    @RequestParam String contentType,
    @RequestParam Long fileSize) {

    // 校驗文件類型
    List<String> allowedTypes = Arrays.asList("image/jpeg", "image/png", "image/gif");
    if (!allowedTypes.contains(contentType)) {
        return ApiResponse.error("不支持的文件類型");
    }

    // 校驗文件大小（5MB）
    if (fileSize > 5 * 1024 * 1024) {
        return ApiResponse.error("文件大小不能超過 5MB");
    }

    // 生成安全的文件名（防止路徑遍歷）
    String safeFilename = UUID.randomUUID() + getExtension(filename);
    String filePath = "avatars/" + LocalDate.now() + "/" + safeFilename;

    String uploadUrl = minioService.getPresignedUrl(filePath, 15);
    return ApiResponse.success(new UploadToken(uploadUrl, filePath));
}
```

---

## 陷阱 #5: CDN 回源配置錯誤

**場景**: 使用 CDN 加速但回源配置不正確

### 錯誤示例

```java
// ✅ 程式碼正確返回 CDN URL
String avatarUrl = "https://cdn.example.com/avatars/xxx.jpeg";

// ❌ 但 CDN 回源配置錯誤:
// 1. 回源 Host 未設置為 MinIO endpoint
// 2. 回源協議未設置為 HTTP
// 3. 回源路徑未包含 bucket 名稱
// 導致 CDN 返回 404 或 403
```

### 正確做法

**阿里雲 CDN 回源配置**:

```
回源 Host: minio.example.com
回源協議: HTTP
回源地址: minio.example.com:9000
回源路徑: /bucket${uri}
```

**騰訊雲 CDN 回源配置**:

```
源站類型: 自有源
源站地址: minio.example.com:9000
回源協議: HTTP
回源 Host: minio.example.com
回源路徑: /bucket${uri}
```

---

## 陷阱 #6: 響應層 URL 補全邏輯散落在各 Service

**場景**: 資料庫存儲相對路徑（如 `images/4/2026-04/xxx.png`），多個 Service 各自寫一份 `resolveImageUrl` 方法將 path 轉為可訪問 URL

### 問題根因

當"資料庫存 path、響應時補全 URL"成為項目約定後，每個返回圖片字段的 Service 都需要做 URL 補全。如果沒有統一工具方法，就會出現：
- 7+ 個 Service 各寫一份幾乎相同的 `resolveImageUrl`
- 新增接口時容易忘記補全，導致前端拿到相對路徑無法顯示圖片
- 修復時逐個 Service 排查，形成"散彈式修復"

### 錯誤示例

```java
// ❌ 錯誤: 每個 Service 各寫一份
// ProductService.java
private String resolveImageUrl(String imageUrl) {
    if (imageUrl == null || imageUrl.startsWith("http")) return imageUrl;
    return minioService.getPresignedUrl(imageUrl, 60 * 24 * 7);
}

// MiniProductService.java — 又寫一份
private String resolveImageUrl(String imageUrl) { /* 同樣邏輯 */ }

// CartService.java — 又寫一份
private String resolveImageUrl(String imageUrl) { /* 同樣邏輯 */ }

// MiniOrderService.java — 又寫一份...
```

### 正確做法

```java
// ✅ 正確: 抽成共享工具類，所有 Service 複用
@Component
public class ImageUrlResolver {
    private final MinioService minioService;

    public String resolve(String imageUrl) {
        if (imageUrl == null || imageUrl.isBlank()) return imageUrl;
        if (imageUrl.startsWith("http://") || imageUrl.startsWith("https://")) {
            return imageUrl;
        }
        return minioService.getPresignedUrl(imageUrl, 60 * 24 * 7);
    }

    public List<String> resolveAll(List<String> urls) {
        if (urls == null) return List.of();
        return urls.stream().map(this::resolve).toList();
    }
}

// 各 Service 注入後直接用
@Service
public class ProductService {
    private final ImageUrlResolver imageUrlResolver;

    private ProductDTO convertToDTO(Product product) {
        return ProductDTO.builder()
            .mainImageUrl(imageUrlResolver.resolve(mainImagePath))
            .build();
    }
}
```

### 檢查清單

- [ ] 項目中是否有統一的圖片 URL 補全工具類
- [ ] 新增返回圖片字段的接口時，是否經過了統一補全
- [ ] 是否存在 3+ 個 Service 各自寫了相同的 URL 補全邏輯
- [ ] 修復圖片顯示問題時，是否先做全域掃描（grep `getImageUrl`）再一次性補齊

---

## 檢查清單（存儲 URL 策略）

**URL 策略選擇**:
- [ ] 頭像/Logo 是否使用公開 URL 或 CDN
- [ ] 臨時文件是否使用預簽名 URL
- [ ] 預簽名 URL 的有效期是否 ≤ 7 天
- [ ] 預簽名 URL 的有效期是否符合業務場景

**Bucket 配置**:
- [ ] 公開 URL 的 bucket 是否配置了公開讀策略
- [ ] 公開讀策略是否只針對特定目錄（如 avatars/）
- [ ] 是否配置了 CORS（前端直傳需要）

**CDN 配置**:
- [ ] 生產環境是否使用 CDN 加速
- [ ] CDN 回源 Host 是否正確
- [ ] CDN 回源路徑是否包含 bucket 名稱
- [ ] CDN 是否配置了快取規則

**安全性**:
- [ ] 前端直傳是否校驗文件類型和大小
- [ ] 文件名是否使用 UUID 防止路徑遍歷
- [ ] 私密文件是否使用預簽名 URL 而非公開 URL

**響應層 URL 補全**:
- [ ] 是否有統一的圖片 URL 補全工具類（而非各 Service 各寫一份）
- [ ] 新增圖片字段接口是否經過統一補全
- [ ] 修復圖片問題時是否先全域掃描再一次性補齊

---

## 適用範圍

- MinIO
- 阿里雲 OSS
- 騰訊雲 COS
- AWS S3
- 七牛雲 Kodo
- 華為雲 OBS

---

## 規則溯源

```
> 📋 本回復遵循：`cc-storage-url-safety` - 存儲 URL 策略選擇規範
```
