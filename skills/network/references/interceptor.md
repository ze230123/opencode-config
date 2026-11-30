# 网络层：拦截器、限流、日志与多环境

## 1. 签名拦截器

公共 header 与签名在 `adapt` 统一注入，业务无感：

```swift
public final class RequestAdapter: RequestInterceptor {
    public func adapt(_ urlRequest: URLRequest, for session: Session,
                      completion: @escaping (Result<URLRequest, Error>) -> Void) {
        var request = urlRequest
        request.timeoutInterval = 30
        request.headers.add(.init(name: "x-token", value: App.token))
        request.headers.add(.init(name: "x-uid", value: App.uid))
        request.headers.add(.init(name: "x-version", value: App.version))
        request.setValue(signature(for: request), forHTTPHeaderField: "x-signature")
        completion(.success(request))
    }

    private func signature(for request: URLRequest) -> String {
        // 项目特定签名算法，按后端规范实现
    }
}
```

## 2. 频率限制

限流分两层：框架只定义协议，档位由项目实现。

```swift
public protocol RequestVerifiable {
    func invalid(api: String, parameter: String) -> Bool   // 是否超限
    func save(_ api: String, parameter: String)            // 记录请求
}
```

项目实现示例（三档 + GRDB 持久化）：

| 档位 | 维度 | 示例阈值 |
|------|------|---------|
| `apiAndParameter` | 接口 + 参数 | 1s / 8 次 |
| `api` | 接口 | 10s / 200 次 |
| `all` | 全局 | 60s / 1000 次 |

> 超限返回 `NTError.overload` 或降级读缓存，注入 `Server.validator`。

## 3. 日志监控

框架内置 `Logger` 类（`Server.init` 默认值，内部 `print` 且 `#if DEBUG`）。项目可替换为基于 `os.Logger` 的 `EventMonitor`：

```swift
public final class NetworkLogger: EventMonitor {
    private let logger = Logger(subsystem: "com.example.app", category: "Network")

    public func requestDidResume(_ request: Request) {
        logger.info("→ \(request, privacy: .public)")
    }

    public func request<Value>(_ request: DataRequest,
                               didParseResponse response: DataResponse<Value, AFError>) {
        switch response.result {
        case .success: logger.debug("✓ \(response, privacy: .public)")
        case .failure: logger.error("✗ \(response.error!, privacy: .public)")
        }
    }
}
```

> 隐私级别与分级规范见 `os-logger` skill。

## 4. 全局错误注入

```swift
extension App {
    static var uServer: Server = {
        Server(validator: RequestVerifier.default,
               interceptor: RequestAdapter(),
               logger: NetworkLogger(),
               catchError: ExceptionHandler.catchError)
    }()
}
```

`catchError` 不阻断 Rx 链，业务层仍在 `onFailure` 收 `NTError`。

## 5. BaseURL 与多环境

```swift
public enum Host {
    static var base: URL { URL(string: baseURLString)! }

    static var api: URL { base.appendingPathComponent("/api") }
    static var user: URL { base.appendingPathComponent("/user") }
    static var upload: URL { base.appendingPathComponent("/upload") }
}
```

| 配置方式 | 用途 |
|---------|------|
| Info.plist 字典（`URLHost`） | 不同 configuration 配不同域名 |
| `#if DEVELOP` | scheme 切换 http/https |
| `#if DEBUG` | `isProduction` |
| `#if APPSTORE` | `isAppStore` |

```swift
public enum Host {
    static var scheme: String {
        #if DEVELOP
        return "http"
        #else
        return "https"
        #endif
    }

    static var baseURLString: String {
        Bundle.main.object(forInfoDictionaryKey: "URLHost") as? String ?? ""
    }
}
```

## 6. 启动初始化

```swift
func application(_ application: UIApplication,
                 didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    Launch.run()   // 内部配置 UBase / UHUD / Router / ImageCache / AppDatabase 等
    return true
}
```

`App.uServer` 懒加载，首次访问才构造。

## 7. 规范

| 规则 | 说明 |
|------|------|
| 公共 header 在拦截器统一注入 | Api 层只声明业务专属 header |
| 签名走 `RequestInterceptor.adapt` | 业务无感 |
| 超时在 `adapt` 内统一设置 | `timeoutInterval` |
| 限流用 `RequestVerifiable` + 持久化 | 档位由项目实现 |
| 日志走 `EventMonitor` | 可换 os.Logger，隐私脱敏 |
| 全局错误用 `catchError` | Token 过期跳登录等 |
| 域名集中 `Host` | 派生用 `base + "/路径"` |
| 多环境用 Info.plist + `#if` | 禁止运行时判断 |
| 启动初始化集中在 `Launch.run()` | 不在 AppDelegate 散落 |
