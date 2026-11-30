---
name: os-logger
description: "Apple os.Logger 日志 API 使用指南。涵盖 Logger 创建与配置、隐私控制、Subsystem/Category 设计、日志查看与过滤、OSLogStore 编程访问、测试中日志捕获、print/os_log 迁移。USE FOR: 添加系统日志、配置 subsystem/category、编写隐私标注日志、日志测试、print 替换、os_log 迁移。DO NOT USE FOR: 路由规范、命名检查、UI布局、功能实现、网络请求封装（见 network skill）。"
license: MIT
metadata:
  author: youzy
  version: "2.2.0"
  scope: domain
---

# os.Logger 使用指南

`os.Logger` 是 Apple 系统框架 `os` 提供的原生日志 API（iOS 14+ / macOS 11+），无需第三方依赖，底层走 `os_log`。

> Release 下 `print` 仍会输出（信息泄露风险），应使用 `os.Logger` 替代。

## 1. 何时写日志

- 函数 / 重要任务的开始与结束
- 有趣的事件发生时
- 重大错误发生时
- 重要或罕见的代码路径
- 多步骤任务的每一步之前

## 2. 级别

| 级别 | 方法 | 用途 | 持久化 |
|------|------|------|--------|
| `.debug` | `logger.debug()` | 开发调试 | 仅内存，不落盘 |
| `.info` | `logger.info()` | 运行时信息 | 仅 `log` 收集时落盘 |
| `.default`（Notice） | `logger.log(level: .default, ...)` | 排障必需信息 | 落盘（有上限） |
| `.error` | `logger.error()` | 可恢复错误 | 落盘（有上限） |
| `.fault` | `logger.fault()` | 不可恢复严重故障 | 落盘（有上限） |

- 低到高：debug < info < default < error < fault
- 正常操作不要用 `.error` / `.fault`；`.error` 仅可恢复错误，`.fault` 仅不可恢复故障
- 级别过滤由系统工具做（Console / `log stream` / Xcode），代码里不做级别判断

## 3. 隐私控制（重点）

默认规则：**整数、浮点、布尔明文；动态字符串和复杂对象私有（`<private>`）**。

| 写法 | 输出 |
|------|------|
| 不标注 | 等同 `.private` |
| `privacy: .public` | 始终明文 |
| `privacy: .private` | `<private>` |
| `privacy: .private(mask: .hash)` | 稳定哈希，可关联不可逆 |
| `privacy: .private(mask: .none)` | Debug 明文 / Release `<private>` |

```swift
logger.info("用户 \(userId, privacy: .public) 登录")
logger.info("密码 \(password, privacy: .private)")
logger.info("邮箱 \(email, privacy: .private(mask: .hash))")
```

原则：默认安全 → 最小公开 → 可追踪用 hash → 调试期用 `.none`。

**红线**：OTP / 密码 / token / 手机号 / 卡号**禁止进日志**（标 `.private` 也不写）。位置 / 性别 / 学校等弱 PII 用默认 private；年份 / 批次 / 枚举 / 类名 / 错误码可 `.public`。

## 4. 项目接入

- 统一入口用项目 `AppLog`（enum 命名空间），**禁止裸 `Logger(...)` 构造**：文件同时 `import UServer` 与 `import os` 时，`Logger` 有歧义
- subsystem 用 reverse-DNS；category 按功能领域划分（Network / Database / UI / Lifecycle / Cache …），同一 subsystem 下 ≤ 10 个
- 新增日志先归入现有 category，不够再新增
- 具体 subsystem、category 清单、项目文件路径见 `MEMORY.md` 与项目 `AGENTS.md`

```swift
enum AppLog {
    static let network = Logger(subsystem: "com.example.app", category: "Network")
    static let database = Logger(subsystem: "com.example.app", category: "Database")
    static let ui = Logger(subsystem: "com.example.app", category: "UI")
}
```

## 5. 常见坑

| 坑 | 处理 |
|----|------|
| 插值不支持 printf（`%.3f`） | 先 `String(format:)` 再插值 |
| 插值里引用实例属性要求 `self.` | autoclosure 上下文强制 `self.`，批量快照先取局部 `let` |
| 想按级别过滤 | 用 Console / `log stream`，不要写 `if logger.isEnabled` |
| 日志里写三元表达式 | 拆成 `if/else` 分别记录，信息更明确 |
| 用 `print` 输出敏感信息 | 迁移到 `logger` + 隐私标注 |

## 6. 测试注入

`os.Logger` 没有内存捕获，推荐协议抽象 + 注入：

<!-- snippet: typecheck （purpose: 校验 Loggable / SystemLogger / InMemoryLogger 的 API 用法） -->
```swift
import Foundation
import os

protocol Loggable: Sendable {
    func debug(_ message: String)
    func info(_ message: String)
    func log(level: OSLogType, _ message: String)
    func error(_ message: String)
    func fault(_ message: String)
}

struct SystemLogger: Loggable {
    private let logger: os.Logger

    init(subsystem: String, category: String) {
        self.logger = os.Logger(subsystem: subsystem, category: category)
    }

    func debug(_ message: String) { logger.debug("\(message, privacy: .public)") }
    func info(_ message: String) { logger.info("\(message, privacy: .public)") }
    func log(level: OSLogType, _ message: String) {
        logger.log(level: level, "\(message, privacy: .public)")
    }
    func error(_ message: String) { logger.error("\(message, privacy: .public)") }
    func fault(_ message: String) { logger.fault("\(message, privacy: .public)") }
}

final class InMemoryLogger: Loggable, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [(level: String, message: String)] = []

    var entries: [(level: String, message: String)] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    private func append(_ level: String, _ message: String) {
        lock.lock()
        defer { lock.unlock() }
        storage.append((level, message))
    }

    func debug(_ message: String) { append("debug", message) }
    func info(_ message: String) { append("info", message) }
    func log(level: OSLogType, _ message: String) { append("log(\(level.rawValue))", message) }
    func error(_ message: String) { append("error", message) }
    func fault(_ message: String) { append("fault", message) }
}
```

> `Loggable` 的 `level` 用 `OSLogType`（写日志），不要用 `OSLogEntryLogLevel`（读日志）。`SystemLogger` 默认 `.public`，因为调用方已在消息里做隐私标注。
>
> 测试替身用 `final class` + `NSLock`，不要用 `actor`：Swift 6 下 actor 的隔离方法无法满足非隔离协议要求（`ConformanceIsolation` 报错）。

## 7. print / os_log 迁移

| 维度 | `print` | `os.Logger` |
|------|---------|-------------|
| Release | 仍输出，泄露信息 | 受系统管理，`.debug` 不落盘 |
| 隐私 | 全明文 | 默认 `<private>` |
| 性能 | 同步 I/O | 异步，插值惰性求值 |
| 过滤 | 无 | subsystem / category / 级别 |

```swift
// Before
print("用户登录: \(userId)")
os_log("请求失败: %{public}@", error.localizedDescription)

// After
logger.info("用户 \(userId, privacy: .public) 登录")
logger.error("请求失败: \(error.localizedDescription)")
```

迁移检查：全量搜 `print(` / `os_log(` → 替换为对应级别 → `%{public}@` 改 `privacy: .public` → 补隐私标注。

## 8. 深入阅读

| 需要什么 | 读哪个 |
|----------|--------|
| 插值格式化（对齐 / 整数 / 浮点 / 布尔） | `references/os-logger-api.md` |
| Console / `log stream` / `log show` 过滤命令 | `references/os-logger-api.md` |
| `OSLogStore` 编程读取、`OSSignposter` | `references/os-logger-api.md` |
| Swift Concurrency / SwiftUI 场景 | `references/os-logger-api.md` |
