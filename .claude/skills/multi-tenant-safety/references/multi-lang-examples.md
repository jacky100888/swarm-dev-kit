# 功能級授權 — 多語言完整示例

> 配套 `SKILL.md` 陷阱 #5「功能級授權 ≠ 資料級隔離」。
> 演示 endpoint 入口處獨立校驗"該租戶/角色/訂閱是否啟用該功能"的實現方式。
>
> **優先用方案 A（直接 if 校驗）；3 個以上 endpoint 同樣限制再考慮方案 B（AOP/middleware）。**

---

## 一、Java（Spring Boot）

### 方案 A：endpoint 入口直接校驗（**優先**，1-2 個 endpoint 用）

```java
@RestController
@RequestMapping("/orders/miniapp-shipping-template")
public class MiniappShippingTemplateExportController {

    private final TenantMiniAppConfigRepository configRepository;
    private final MiniappShippingTemplateExportService service;

    @PostMapping("/export")
    public ResponseEntity<byte[]> export(@RequestBody @Valid ExportRequest req) {
        Long tenantId = TenantContext.getTenantId();

        TenantMiniAppConfig config = configRepository.findByTenantId(tenantId)
            .orElseThrow(() -> new BusinessException(403, "未啟用小程序發貨模板導出"));
        if (!"YMHW".equalsIgnoreCase(config.getTenantCode())) {
            throw new BusinessException(403, "僅魚米好物租戶支持導出小程序發貨模板");
        }

        byte[] excel = service.export(tenantId, req.getOrderIds());
        return ResponseEntity.ok()
            .header("Content-Disposition", "attachment; filename=miniapp-shipping.xlsx")
            .body(excel);
    }
}
```

### 方案 B：自定義註解 + AOP（多個 endpoint 複用同一限制時用）

```java
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
public @interface RequireTenantCode {
    String[] value();
    String message() default "該功能未對當前租戶開放";
}

@Aspect
@Component
@RequiredArgsConstructor
public class TenantCodeAuthAspect {

    private final TenantMiniAppConfigRepository configRepository;

    @Before("@annotation(annotation)")
    public void check(JoinPoint joinPoint, RequireTenantCode annotation) {
        Long tenantId = TenantContext.getTenantId();
        TenantMiniAppConfig config = configRepository.findByTenantId(tenantId)
            .orElseThrow(() -> new BusinessException(403, annotation.message()));

        Set<String> allowed = Arrays.stream(annotation.value())
            .map(String::toUpperCase)
            .collect(Collectors.toSet());
        if (!allowed.contains(config.getTenantCode().toUpperCase())) {
            throw new BusinessException(403, annotation.message());
        }
    }
}

@PostMapping("/export")
@RequireTenantCode(value = "YMHW", message = "僅魚米好物租戶支持導出小程序發貨模板")
public ResponseEntity<byte[]> export(@RequestBody @Valid ExportRequest req) {
    return ResponseEntity.ok().body(service.export(TenantContext.getTenantId(), req.getOrderIds()));
}
```

---

## 二、Go（Gin）

### 方案 A：endpoint 入口直接校驗（**優先**）

```go
type ExportRequest struct {
    OrderIDs []int64 `json:"orderIds" binding:"required,min=1"`
}

func (h *MiniappShippingHandler) Export(c *gin.Context) {
    tenantID := middleware.GetTenantID(c)

    var config TenantMiniAppConfig
    if err := h.db.Where("tenant_id = ?", tenantID).First(&config).Error; err != nil {
        c.JSON(http.StatusForbidden, gin.H{
            "code": 403, "message": "未啟用小程序發貨模板導出",
        })
        return
    }
    if !strings.EqualFold(config.TenantCode, "YMHW") {
        c.JSON(http.StatusForbidden, gin.H{
            "code": 403, "message": "僅魚米好物租戶支持導出小程序發貨模板",
        })
        return
    }

    var req ExportRequest
    if err := c.ShouldBindJSON(&req); err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
        return
    }

    excel, err := h.svc.Export(c.Request.Context(), tenantID, req.OrderIDs)
    if err != nil {
        _ = c.Error(err)
        return
    }
    c.Header("Content-Disposition", "attachment; filename=miniapp-shipping.xlsx")
    c.Data(http.StatusOK, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", excel)
}
```

### 方案 B：middleware 工廠（多個 endpoint 複用）

```go
func RequireTenantCode(db *gorm.DB, allowed ...string) gin.HandlerFunc {
    allowedSet := make(map[string]struct{}, len(allowed))
    for _, code := range allowed {
        allowedSet[strings.ToUpper(code)] = struct{}{}
    }

    return func(c *gin.Context) {
        tenantID := middleware.GetTenantID(c)
        var config TenantMiniAppConfig
        if err := db.Where("tenant_id = ?", tenantID).First(&config).Error; err != nil {
            c.AbortWithStatusJSON(http.StatusForbidden, gin.H{
                "code": 403, "message": "該功能未對當前租戶開放",
            })
            return
        }
        if _, ok := allowedSet[strings.ToUpper(config.TenantCode)]; !ok {
            c.AbortWithStatusJSON(http.StatusForbidden, gin.H{
                "code": 403, "message": "該功能未對當前租戶開放",
            })
            return
        }
        c.Next()
    }
}

router.POST("/orders/miniapp-shipping-template/export",
    RequireTenantCode(db, "YMHW"),
    handler.Export,
)
```

---

## 三、TypeScript（Express / NestJS）

### 方案 A：Express handler 直接校驗（**優先**）

```typescript
import { Router, Request, Response } from 'express';
import { TenantMiniAppConfigRepository } from './repositories';

router.post('/orders/miniapp-shipping-template/export', async (req: Request, res: Response) => {
  const tenantId = (req as any).tenantId as number;
  const config = await TenantMiniAppConfigRepository.findByTenantId(tenantId);
  if (!config) {
    return res.status(403).json({ code: 403, message: '未啟用小程序發貨模板導出' });
  }
  if (config.tenantCode.toUpperCase() !== 'YMHW') {
    return res.status(403).json({ code: 403, message: '僅魚米好物租戶支持導出小程序發貨模板' });
  }

  const excel = await exportService.export(tenantId, req.body.orderIds);
  res.setHeader('Content-Disposition', 'attachment; filename=miniapp-shipping.xlsx');
  res.send(excel);
});
```

### 方案 B：NestJS Guard + Decorator（多個 endpoint 複用）

```typescript
import { SetMetadata, CanActivate, ExecutionContext, Injectable, ForbiddenException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';

export const RequireTenantCode = (...codes: string[]) =>
  SetMetadata('require-tenant-code', codes);

@Injectable()
export class TenantCodeGuard implements CanActivate {
  constructor(
    private reflector: Reflector,
    private configRepo: TenantMiniAppConfigRepository,
  ) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    const allowed = this.reflector.get<string[]>('require-tenant-code', ctx.getHandler());
    if (!allowed?.length) return true;

    const req = ctx.switchToHttp().getRequest();
    const tenantId = req.tenantId as number;
    const config = await this.configRepo.findByTenantId(tenantId);

    if (!config || !allowed.map(c => c.toUpperCase()).includes(config.tenantCode.toUpperCase())) {
      throw new ForbiddenException('該功能未對當前租戶開放');
    }
    return true;
  }
}

@Controller('orders/miniapp-shipping-template')
@UseGuards(TenantCodeGuard)
export class MiniappShippingController {
  @Post('export')
  @RequireTenantCode('YMHW')
  async export(@Body() req: ExportRequest) {
    return this.service.export(req.orderIds);
  }
}
```

---

## 四、方案選擇速查

| 場景 | 推薦方案 |
|------|---------|
| 1-2 個 endpoint 專屬，邏輯簡單 | 方案 A：endpoint 入口直接 if 校驗 |
| 3+ 個 endpoint 同樣的租戶/角色限制 | 方案 B：註解 + AOP / middleware 工廠 / NestJS Guard |
| 複雜權限組合（角色 + 資料範圍 + 操作） | RBAC/ABAC 框架（Spring Security / Casbin / Cerbos） |
