# 网络层：响应与错误模型

## 1. 顶级响应

框架统一顶级响应 `HttpResult<Element>`，由封装层在 `responseDecodable` 内解码，业务层不直接构造。

| 字段 | 类型 | 处理方 |
|------|------|--------|
| `result` | `Element?` | **业务层只读此泛型** |
| `code` | `String`（非 Int） | 封装层 |
| `message` | `String` | 封装层 |
| `isSuccess` | `Bool`（后端返回的存储字段，非计算属性） | 封装层 |

> 封装层依据 `httpResult.isSuccess` 抛 `NTError.server(statusCode: httpResult.code, message: httpResult.message)`，**不是** `code == 200` 本地计算。业务层只解 `result`，失败已在封装层前置抛错。

## 2. 空响应

后端无 `result` 字段时，用 `VoidResult.self` 占位，避免 `nil` 解码失败：

```swift
App.uServer.request(api: News.Api.publish, type: VoidResult.self)
```

`VoidResult` 是框架内置空 `Codable` 结构体（实现 `VoidDataType.emptyValue()` 供缓存空值回填），业务层只取类型不构造。

## 3. 分页列表

```swift
public struct List<Element: Codable>: Codable {
    public var items: [Element] = []
    public var totalCount: Int = 0
    public init(items: [Element], totalCount: Int) { ... }
}
```

实现 `Collection` + `MutableCollection` 后可直接 `for in`、`map`、`count`、下标读写：

- `startIndex` / `endIndex` 用 `0..<items.count`
- `subscript` 必须同时有 get + set，否则退化为只读
- `index(after:)` 用 `i + 1`，不要用 `items.index(after:)`

## 4. 错误枚举

```swift
public enum NTError: Error {
    case noCache
    case resultEmpty
    case overload
    case timeout
    case noNetwork
    case httpOther(statusCode: Int, message: String)
    case server(statusCode: String, message: String)
    case serializationFailed(error: Error)
    case unknown(Error)
    case custom(message: String)
}
```

| 规则 | 说明 |
|------|------|
| 单一 `NTError` 覆盖所有错误 | 上层只判一种类型 |
| 实现 `LocalizedError` | UI 直接用 `error.localizedDescription` |
| 系统错误自动映射 | `URLError` / `AFError` → `NTError`，业务层不处理原始错误 |
| 业务失败前置抛错 | 封装层依 `isSuccess` 抛 `NTError.server` |
| 全局错误用 `catchError` 闭包 | Token 过期跳登录等，不阻断 Rx 链 |

## 5. 值类型建议

业务值类型响应建议用 `ValueResult`（`IntValueResult` / `BoolValueResult`），避免为单个值定义结构体。
