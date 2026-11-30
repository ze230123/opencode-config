# os.Logger API 参考

## 1. 创建

```swift
import os
let logger = Logger(subsystem: "com.example.app", category: "Network")
```

静态属性存储（推荐）：

<!-- snippet: skip （片段：位于类型内部） -->
```swift
private static let logger = Logger(subsystem: "com.example.app", category: "Network")
```

默认 `Logger()` 使用系统默认 subsystem/category，无法按模块过滤，正式项目应显式指定。

## 2. 插值格式化

### 对齐

```swift
logger.debug("Shape: \(shapeType, align: .right(columns: 15)) Color: \(color, align: .left(columns: 10))")
```

### 整数

```swift
logger.debug("值: \(value, format: .hex)")
logger.debug("值: \(value, format: .octal)")
```

| 格式 | 类型 |
|------|------|
| `.decimal` | `OSLogIntegerFormatting`（默认） |
| `.hex` | `OSLogIntegerFormatting` |
| `.octal` | `OSLogIntegerFormatting` |

### 浮点

```swift
logger.info("大数: \(bigNumber, format: .exponential(precision: 10, explicitPositiveSign: true, uppercase: false))")
```

| 格式 | 类型 |
|------|------|
| `.fixed` | `OSLogFloatFormatting` |
| `.hex` | `OSLogFloatFormatting` |
| `.exponential` | `OSLogFloatFormatting` |
| `.hybrid` | `OSLogFloatFormatting` |

### 布尔

```swift
logger.debug("答案是 \(theAnswer, format: .answer)")   // yes / no
```

## 3. 查看与过滤

```bash
# 实时
log stream --predicate 'subsystem == "com.example.app"' --level debug

# 按 category
log stream --predicate 'subsystem == "com.example.app" AND category == "Network"'

# 只看错误
log stream --predicate 'subsystem == "com.example.app"' --level error

# 导出最近 1 小时
log show --predicate 'subsystem == "com.example.app"' --last 1h > app.log
```

Console.app：搜索 `subsystem:com.example.app`，Action → Include Info / Debug。

## 4. OSLogStore 读取（iOS 15+）

<!-- snippet: skip （iOS-only API，macOS 上无法 typecheck） -->
```swift
import os

func fetchRecentLogs(seconds: TimeInterval = 60) async throws -> [OSLogEntryLog] {
    let store = try OSLogStore(scope: .currentProcessIdentifier)
    let position = store.position(date: Date().addingTimeInterval(-seconds))
    let entries = try store.getEntries(at: position)
    return entries
        .compactMap { $0 as? OSLogEntryLog }
        .filter { $0.subsystem == "com.example.app" }
}
```

| 属性 | 类型 |
|------|------|
| `subsystem` | `String` |
| `category` | `String` |
| `level` | `OSLogEntryLogLevel` |
| `composedMessage` | `String` |
| `date` | `Date` |
| `process` | `String` |
| `thread` | `UInt64` |

> 读日志用 `OSLogEntryLogLevel`；写日志用 `OSLogType`，两者不要混用。

## 5. OSSignposter

```swift
import os

let signposter = OSSignposter(subsystem: "com.example.app", category: "Network")

func fetchUserData() async {
    let signpostID = signposter.makeSignpostID()
    let interval = signposter.beginInterval("FetchUser", id: signpostID)
    let userData = await api.fetchUser()
    signposter.endInterval("FetchUser", interval, "Fetched \(userData.count, privacy: .public) items")
}
```

| 场景 | 方法 |
|------|------|
| 一次性操作 | `beginInterval` + `endInterval` |
| 重复事件 | `emitEvent` |
| 并发区间区分 | `makeSignpostID()` |

## 6. Swift Concurrency / SwiftUI

```swift
actor DataStore {
    private static let logger = Logger(subsystem: "com.example.app", category: "Database")

    func save(_ item: Item) async throws {
        Self.logger.debug("开始保存数据")
        Self.logger.info("数据保存成功")
    }
}
```

```swift
struct ProfileView: View {
    private static let logger = Logger(subsystem: "com.example.app", category: "UI")

    var body: some View {
        List { /* ... */ }
            .onAppear { Self.logger.debug("ProfileView appeared") }
    }
}
```

## 7. 与 os_log 的关系

| 维度 | `os.Logger` | `os_log`（C API） |
|------|------------|-------------------|
| 语言 | Swift 原生 | C/ObjC 桥接 |
| 插值 | 字符串插值 | `%@` / `%{public}@` |
| 隐私 | 参数级 `.private` / `.public` | `%{public}@` 显式公开 |
| 类型安全 | 编译期检查 | 运行时 |
| 最低版本 | iOS 14+ | iOS 10+ |

新项目优先 `os.Logger`；需兼容 iOS 14 以下才用 `os_log`。

## 8. 最佳实践

- 库通过 `Loggable` 协议接受 Logger，便于测试注入；`os.Logger` 可安全自建
- 日志消息动词开头，描述动作：`logger.info("开始请求用户数据")`
- 避免在日志参数里写条件逻辑，用 `if/else` 分别记录
- `.fault` 会出现在崩溃报告中，应带关键上下文（期望 / 实际值）

## 9. 性能说明

- `.debug` 不落盘，未被采集时开销很低；不是「编译期删除」
- 字符串插值惰性求值，日志未输出时不求值
- 无需自定义后端或 `LoggingSystem.bootstrap`
