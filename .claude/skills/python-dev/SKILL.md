---
name: python-dev
description: Python 開發規範，包含 PEP 8 風格、類型註解、異常處理、測試規範等
version: v3.0
paths:
  - "**/*.py"
  - "**/pyproject.toml"
  - "**/requirements.txt"
  - "**/setup.py"
  - "**/Pipfile"
---

# Python 開發規範

> 參考來源: PEP 8、Google Python Style Guide

---

## 工具鏈

```bash
# 格式化
black .                              # 程式碼格式化
isort .                              # import 排序

# 類型檢查
mypy .                               # 靜態類型檢查
pyright .                            # 備選

# 程式碼檢查
ruff check .                         # 快速 linter（推薦）
flake8 .                             # 傳統 linter

# 測試
pytest -v                            # 運行測試
pytest --cov=src                     # 覆蓋率
```

---

## 命名約定

| 類型 | 規則 | 示例 |
|------|------|------|
| 模組/包 | 小寫下劃線 | `user_service.py` |
| 類名 | 大駝峰 | `UserService`, `HttpClient` |
| 函數/變量 | 小寫下劃線 | `get_user_by_id`, `user_name` |
| 常量 | 全大寫下劃線 | `MAX_RETRY_COUNT` |
| 私有 | 單下劃線前綴 | `_internal_method` |

---

## 類型註解

```python
from typing import Optional, List, Dict, Union
from dataclasses import dataclass

@dataclass
class User:
    id: int
    name: str
    email: Optional[str] = None

def find_user_by_id(user_id: int) -> Optional[User]:
    """根據 ID 查找用戶"""
    ...

def process_items(items: List[str]) -> Dict[str, int]:
    """處理項目列表"""
    return {item: len(item) for item in items}

# Python 3.10+ 可用新語法
def greet(name: str | None = None) -> str:
    return f"Hello, {name or 'World'}"
```

---

## 異常處理

```python
# ✅ 好：捕獲具體異常
try:
    user = repository.find_by_id(user_id)
except DatabaseError as e:
    logger.error(f"Failed to find user {user_id}: {e}")
    raise ServiceError(f"Database error: {e}") from e

# ✅ 好：上下文管理器
with open("file.txt", "r") as f:
    content = f.read()

# ❌ 差：裸 except
try:
    do_something()
except:  # 永遠不要這樣做
    pass
```

---

## 自定義異常

```python
class ServiceError(Exception):
    """服務層異常基類"""
    def __init__(self, message: str, code: str = "UNKNOWN"):
        super().__init__(message)
        self.code = code

class UserNotFoundError(ServiceError):
    """用戶不存在"""
    def __init__(self, user_id: int):
        super().__init__(f"User {user_id} not found", "USER_NOT_FOUND")
        self.user_id = user_id
```

---

## 日誌規範

```python
import logging

logger = logging.getLogger(__name__)

# ✅ 好：使用參數化日誌
logger.debug("Finding user by id: %s", user_id)
logger.info("User %s logged in successfully", username)
logger.error("Failed to process order %s", order_id, exc_info=True)

# ❌ 差：f-string（即使不輸出也會計算）
logger.debug(f"Finding user by id: {user_id}")
```

---

## 測試規範（pytest）

```python
import pytest
from unittest.mock import Mock, patch

class TestUserService:
    @pytest.fixture
    def user_service(self):
        repository = Mock()
        return UserService(repository)

    def test_find_by_id_returns_user(self, user_service):
        # given
        expected = User(id=1, name="test")
        user_service.repository.find_by_id.return_value = expected

        # when
        result = user_service.find_by_id(1)

        # then
        assert result == expected
        user_service.repository.find_by_id.assert_called_once_with(1)

    def test_find_by_id_raises_when_not_found(self, user_service):
        # given
        user_service.repository.find_by_id.return_value = None

        # when/then
        with pytest.raises(UserNotFoundError):
            user_service.find_by_id(999)

# 參數化測試
@pytest.mark.parametrize("input,expected", [
    (1, 1),
    (2, 4),
    (3, 9),
])
def test_square(input, expected):
    assert square(input) == expected
```

---

## 非同步編程

```python
import asyncio
from typing import List

async def fetch_user(user_id: int) -> User:
    """非同步獲取用戶"""
    async with aiohttp.ClientSession() as session:
        async with session.get(f"/api/users/{user_id}") as response:
            data = await response.json()
            return User(**data)

async def fetch_all_users(user_ids: List[int]) -> List[User]:
    """併發獲取多個用戶"""
    tasks = [fetch_user(uid) for uid in user_ids]
    return await asyncio.gather(*tasks)

# 限制併發數
async def fetch_with_limit(user_ids: List[int], limit: int = 10) -> List[User]:
    semaphore = asyncio.Semaphore(limit)

    async def fetch_one(uid: int) -> User:
        async with semaphore:
            return await fetch_user(uid)

    return await asyncio.gather(*[fetch_one(uid) for uid in user_ids])
```

---

## 項目結構

```
project/
├── src/
│   └── myproject/
│       ├── __init__.py
│       ├── models/
│       ├── services/
│       ├── repositories/
│       └── utils/
├── tests/
│   ├── __init__.py
│   ├── conftest.py
│   └── test_*.py
├── pyproject.toml
├── requirements.txt
└── README.md
```

---

## 依賴管理

```toml
# pyproject.toml (推薦)
[project]
name = "myproject"
version = "1.0.0"
dependencies = [
    "fastapi>=0.100.0",
    "sqlalchemy>=2.0.0",
]

[project.optional-dependencies]
dev = [
    "pytest>=7.0.0",
    "black>=23.0.0",
    "mypy>=1.0.0",
]
```

---

## 性能優化

| 場景 | 方案 |
|------|------|
| 大資料處理 | 使用生成器 `yield` |
| 字串拼接 | 使用 `''.join()` |
| 查找操作 | 使用 `set` 或 `dict` |
| 併發 I/O | 使用 `asyncio` |
| CPU 密集 | 使用 `multiprocessing` |

```python
# ✅ 使用生成器
def read_large_file(file_path: str):
    with open(file_path, 'r') as f:
        for line in f:
            yield line.strip()

# ✅ 高效字串拼接
result = ''.join(strings)  # 而不是 += 循環
```

---

> 📋 本回復遵循：`python-dev` - [具體章節]
