# URouter 进阶：Transition、拦截器、Port 与完整示例

## 1. Transition

| 场景 | 配置 | 说明 |
|------|------|------|
| 标准页面 | `.push(animated: true)` | 大多数页面 |
| 模态弹窗 | `.present(animated: true)` | VIP / 支付 / 活动弹窗 |
| 静默模态 | `.present(animated: false)` | 微信跳转、小程序提示 |
| 带导航栏的 present | 在 `creat` 中包装自定义导航控制器 | 需导航的模态页 |

<!-- snippet: skip （片段：位于 Routable extension 内） -->
```swift
static func creat(with parameters: [String: String]?) -> UIViewController? {
    let vc = VipViewController(action: .view)
    return CustomNavigationController(rootViewController: vc)
}
```

## 2. 拦截器链

拦截器在跳转前按顺序执行，可拦截并重定向。框架自动在最前面追加 `SchemeInterceptor` 做 scheme 校验，项目只注册业务拦截器。

注册顺序（启动时）：

```swift
let interceptors: [UInterceptor] = [
    LoginInterceptor(),       // 1. 登录拦截
    // 其余业务拦截器按优先级追加
]
Router.initialize(className: AppDelegate.self, scheme: "myapp",
                  host: "example.com", interceptors: interceptors)
```

协议：

```swift
public protocol UInterceptor {
    func intercept(url: URL, scheme: String) throws -> URL
}
```

- 返回原 URL：放行
- 返回新 URL：重定向，后续拦截器基于新 URL 继续
- 抛错：终止路由

模板：

```swift
struct FooInterceptor: UInterceptor {
    func intercept(url: URL, scheme: String) throws -> URL {
        guard let value = url.port else { return url }
        let port = Router.Port(rawValue: value)
        guard port == .foo else { return url }
        guard App.foo.isRequired else { return url }
        return try Router.url(for: FooTipsViewController.self)
    }
}
```

规范：

| 规则 | 说明 |
|------|------|
| 必须是 `struct` | 轻量无状态 |
| 先判断 port | 不匹配直接返回原 URL |
| 用 `guard` 尽早返回 | 保持逻辑清晰 |
| 重定向用 `Router.url(for:)` | 保持 URL 格式统一 |
| 新拦截器注册到初始化处 | 按优先级顺序添加 |

## 3. Port 扩展

```swift
extension Router.Port {
    /// 需要 VIP
    static let vip = Router.Port(rawValue: 403)
    /// 需要付费
    static let paid = Router.Port(rawValue: 404)
}
```

> Port 值需全局唯一，避免与框架内置值及其他扩展冲突。

## 4. 复杂参数（Parameter 结构体）

多字段、需要类型安全时：

```swift
extension VipViewController: Routable {
    struct Parameter: Codable {
        var tab: Tab?
        var subTab: SubTab?

        static let defaultVip = Parameter(tab: .zy, subTab: .intro)

        func toParameters() -> [String: String] {
            guard let data = try? JSONEncoder().encode(self),
                  let item = try? JSONSerialization.jsonObject(with: data) as? [String: String]
            else { return [:] }
            return item
        }
    }

    static func creat(with parameters: [String: String]?) -> UIViewController? {
        guard let parameters else {
            return VipViewController(action: .view)
        }
        if let data = try? JSONSerialization.data(withJSONObject: parameters),
           let item = try? JSONDecoder().decode(Parameter.self, from: data) {
            return VipViewController(action: item.tab?.action ?? .view,
                                     subTab: item.subTab ?? .intro)
        }
        return nil
    }
}
```

调用：

```swift
Router.open(action: .class(VipViewController.self),
            parameters: VipViewController.Parameter.defaultVip.toParameters())
```

## 5. 完整示例：需要登录的详情页

```swift
// MARK: - Routable
extension ScoreReportViewController: Routable {
    static var path: Set<Router.Path> {
        return [Router.Path(rawValue: "/score/report")]
    }

    static var port: Router.Port {
        return .login
    }

    static var transition: Router.Transition {
        return .push(animated: true)
    }

    static func creat(with parameters: [String: String]?) -> UIViewController? {
        guard let id = parameters?["id"] else { return nil }
        let vc = ScoreReportViewController(id: id)
        vc.fromSource = parameters?["fromSource"]
        return vc
    }
}
```

```swift
Router.open(action: .class(ScoreReportViewController.self), parameters: ["id": "123"])
Router.open(action: .url("myapp://example.com:300/score/report?id=123"))
```

## 6. 完整示例：模态弹窗

```swift
// MARK: - Routable
extension ActivityAlertViewController: Routable {
    static var path: Set<Router.Path> {
        return [Router.Path(rawValue: "/activity/alert")]
    }

    static var port: Router.Port {
        return .none
    }

    static var transition: Router.Transition {
        return .present(animated: true)
    }

    static func creat(with parameters: [String: String]?) -> UIViewController? {
        let vc = ActivityAlertViewController()
        vc.urlString = parameters?["url"]
        return vc
    }
}
```
