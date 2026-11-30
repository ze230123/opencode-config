# 网络层：缓存策略

## 1. 四种策略

```swift
public enum CacheStrategy {
    case noCache            // 不缓存
    case cacheAndRequest    // 先返回缓存，再请求最新（concat + distinctUntilChanged）
    case firstCache         // 优先缓存，为空才请求（ifEmpty switchTo）
    case firstRequest       // 优先请求，失败回退缓存（remote.catch → cache）
}
```

| 策略 | 适用 | 行为 |
|------|------|------|
| `noCache` | 实时性要求高（发布、支付） | 每次都请求 |
| `cacheAndRequest` | 列表页（先秒开缓存再刷新） | 缓存 + 最新，去重 |
| `firstCache` | 配置类（可用旧值兜底） | 命中直接返回，否则请求 |
| `firstRequest` | 离线可用类 | 请求失败才读缓存 |

## 2. 配置三要素

```swift
public struct CacheConfiguration {
    var strategy: CacheStrategy
    var expiry: Expiry
    var module: String          // 版本模块（用于整批失效），必填非可选

    public init(strategy: CacheStrategy, expiry: Expiry, module: String) { ... }
}
```

```swift
var configuration: CacheConfiguration {
    .init(strategy: .firstCache, expiry: .time(.month(1)), module: CacheVersion.college)
}
```

## 3. 缓存 key

```
key = path + parameters(MD5) + module
```

参数进 key，避免同接口不同参数冲突；`module` 用于版本化整批失效。

## 4. Expiry

```swift
public enum Expiry {
    case never
    case time(Time)        // 嵌套 Time 枚举
    case date(Date)

    var date: Date { ... }
}

extension Expiry {
    public enum Time {
        case seconds(Int)  // Int，非 TimeInterval
        case minute(Int)
        case hour(Int)
        case day(Int)
        case month(Int)
        case year(Int)
    }
}
```

用法（照抄可编译）：

<!-- snippet: skip （片段：只展示 expiry 取值） -->
```swift
expiry: .never
expiry: .time(.month(1))     // 注意 .time(...) 包裹
expiry: .date(someDate)
```

## 5. 规范

| 规则 | 说明 |
|------|------|
| 每个接口显式声明 `CacheConfiguration` | 不依赖全局默认 |
| key 含 `path + parameters + module` | 参数进 key |
| 过期时间用语义化 `Expiry` | 禁裸 `TimeInterval`；不缓存用 `.never`，不是 `.none` |
| 空集合不缓存 | `Collection.isEmpty` 跳过，避免脏数据 |
| 版本化用 `module` | 后端推版本后整批失效 |
| 主动失效用 `removeCache(for:)` | 数据变更后清理对应接口 |

```swift
App.uServer.removeCache(for: News.Api.list(index: 1, items: 20))
```
