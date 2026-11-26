---
name: urouter
description: "URouter 路由框架使用及命名规范（通用版）。包含 Routable 协议实现、路由注册、路由跳转、拦截器链、Port 权限扩展、Path 命名、参数传递、Transition 配置、自动注册机制。USE FOR: 新增路由、实现 Routable、路由跳转、拦截器开发、路由命名检查、参数传递、权限配置。DO NOT USE FOR: 功能实现、UI布局、日志、命名规范、非路由相关代码。"
license: MIT
metadata:
  author: youzy
  version: "2.1.0"
  scope: domain
---

# URouter 路由框架使用及命名规范

URouter 是基于 `Routable` 协议 + ObjC Runtime 自动注册的 Swift 路由框架，实现页面解耦与权限拦截。通过 SPM 引入，版本以各项目 `Package.swift` 为准。

## 1. 路由 URL 格式

> **`{scheme}://{host}:{port}/{模块名称}/{页面属性}?{参数}`**

示例：`myapp://example.com:300/college/detail?collegeId=123`

```
scheme: myapp            // App 标识，用于合法性校验
host:   example.com     // App 域名，用于合法性校验
port:   300             // 端口号，区分授权状态
path:   college/detail  // 页面路径
query:  collegeId=123   // 携带参数（可选，可有可无）
```

### 1.1 scheme 与 host

`scheme` / `host` 在 App 启动时通过 `Router.initialize(...)` 传入，框架用它们校验路由 URL 是否合规。

> 框架 `initialize` 的 `host` 参数默认值为 `eagersoft.com`（历史遗留），新项目应显式传入自己的 `host`，不要依赖默认值。

### 1.2 port（权限控制）

`Router.Port` 是 `OptionSet`，`rawValue` 为 `Int`。框架仅内置 3 个 Port：

| port 常量 | 值 | 含义 |
|-----------|------|------|
| `.none` | 200 | 无限制 |
| `.login` | 300 | 须登录 |
| `.score` | 400 | 需成绩数据 |

> 其余业务 Port（如 VIP、艺考分数、单招分数等）由各项目扩展 `Router.Port`，扩展方式见 §6。

### 1.3 Path 命名规范

| 规则 | 格式 | 示例 |
|------|------|------|
| 模块首页 | `/{模块名}/index` | `/college/index` |
| 模块列表 | `/{模块名}/list` | `/college/list` |
| 模块详情 | `/{模块名}/detail` | `/college/detail` |
| 模块功能页 | `/{模块名}/{功能}` | `/smartFill/engine` |
| 兼容别名 | 同一 VC 可注册多个 Path | `/article/detail` + `/news/detail` |

**Path 命名要点**：
- 全小写，多词用驼峰分隔：`/admissionProbability/index`
- 与项目模块名称保持一致
- 一个 VC 可注册多个 Path（`path` 为 `Set<Router.Path>`），用于兼容旧 URL

### 1.4 页面属性

| 属性 | 名称 | 说明 |
|------|------|------|
| `index` | 首页 | 模块入口页 |
| `list` | 列表页 | 列表浏览页 |
| `detail` | 详情页 | 详情展示页 |

## 2. Routable 协议实现

所有需要路由跳转的 ViewController 必须实现 `Routable` 协议。使用 `extension` 在文件末尾实现。

### 2.1 协议定义（框架内置）

```swift
public protocol Routable: UIViewController {
    static var path: Set<Router.Path> { get }
    static var port: Router.Port { get }
    static var transition: Router.Transition { get }
    static func creat(with parameters: [String: String]?) -> UIViewController?
}
```

### 2.2 实现模板

```swift
// MARK: - Routable
extension FooViewController: Routable {
    static var path: Set<Router.Path> {
        return [Router.Path(rawValue: "/foo/detail")]
    }

    static var port: Router.Port {
        return .none
    }

    static var transition: Router.Transition {
        return .push(animated: true)
    }

    static func creat(with parameters: [String: String]?) -> UIViewController? {
        guard let id = parameters?["id"] else { return nil }
        let vc = FooViewController(id: id)
        vc.fromSource = parameters?["fromSource"]
        return vc
    }
}
```

### 2.3 各属性填写规范

| 属性 | 规范 |
|------|------|
| `path` | 按 §1.3 命名规范，必须包含至少一个 Path |
| `port` | 根据页面权限选择，无限制用 `.none`，需登录用 `.login`，需成绩用 `.score`，其余用项目扩展 Port |
| `transition` | 标准页面用 `.push(animated: true)`，弹窗/模态用 `.present(animated: true)` |
| `creat(with:)` | 解析参数创建 VC，必选参数缺失时返回 `nil` |

### 2.4 creat 方法规范

| 规则 | 说明 |
|------|------|
| 必选参数缺失时返回 `nil` | 用 `guard` 检查必要参数 |
| 可选参数用 `parameters?["key"]` 直接取值 | 可能为 nil，赋值时自然处理 |
| 建议`fromSource` 参数统一传递 | 用于埋点追踪来源 |
| 参数从 `[String: String]?` 解析 | 所有值都是 String，需自行转换类型 |
| 建议复杂参数使用 `Parameter` 结构体 + Codable | 见 §2.5 |

### 2.5 复杂参数模式（Parameter 结构体）

当 VC 需要多个关联参数时，推荐定义 `Parameter` 结构体：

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
            return VipViewController(action: item.tab?.action ?? .view, subTab: item.subTab ?? .intro)
        }
        return nil
    }
}
```

> 调用时：`Router.open(action: .class(VipViewController.self), parameters: VipViewController.Parameter.defaultVip.toParameters())`

## 3. 路由跳转方式

### 3.1 按类名跳转（推荐，最常用）

```swift
// 无参数
Router.open(action: .class(LoginViewController.self))

// 带参数
Router.open(action: .class(NewsDetailViewController.self), parameters: ["numId": id])

// 指定来源 VC（注意标签为 form）
Router.open(action: .class(CollegeDetailController.self), parameters: ["code": code], form: self)
```

> **推荐优先使用 `.class` 方式**，编译期类型安全，重构时 Xcode 可追踪。

### 3.2 按 URL 跳转

```swift
Router.open(action: .url("myapp://example.com:200/college/detail?collegeId=123"))
```

> 适用于 H5 跳原生、推送跳转、后台配置跳转等动态场景。

### 3.3 系统 Scheme

```swift
// 拨打电话
Router.open(action: .scheme(.tel("10086")))

// 打开系统设置
Router.open(action: .scheme(.setting))

// 打开 App Store 或其他 App
Router.open(action: .scheme(.app("https://apps.apple.com/app/id123")))
```

### 3.4 其他 API

```swift
// 判断路径是否已注册
let canOpen = try Router.canOpen(url: "myapp://example.com:200/college/detail")

// 字符串转 URL
let url = try Router.asURL(string: "myapp://example.com:200/college/detail?id=1")

// 构造路由 URL（拦截器中常用）
let url1 = try Router.url(for: FooTipsViewController.self)
let url2 = try Router.url(for: LoginViewController.self, parameters: [Router.Key.routerUrl: originalURL])
```

## 4. Transition 配置

| 场景 | 配置 | 说明 |
|------|------|------|
| 标准页面跳转 | `.push(animated: true)` | 大多数页面 |
| 模态弹窗 | `.present(animated: true)` | VIP 页、支付、活动弹窗 |
| 静默模态 | `.present(animated: false)` | 微信跳转、小程序提示 |
| 带导航栏的 present | 在 `creat` 中包装自定义导航控制器 | 需导航的模态页 |

```swift
// present 且需要导航栏的场景
static func creat(with parameters: [String: String]?) -> UIViewController? {
    let vc = VipViewController(action: .view)
    return CustomNavigationController(rootViewController: vc)
}
```

## 5. 拦截器链

拦截器在路由跳转前按顺序执行，可拦截请求并重定向到其他页面。框架自动在最前面追加 `SchemeInterceptor` 做 scheme 校验，项目只需注册业务拦截器。

### 5.1 注册顺序（App 启动时）

```swift
let interceptors: [UInterceptor] = [
    LoginInterceptor(),       // 1. 登录拦截
    // 其余业务拦截器按优先级追加...
]
Router.initialize(className: AppDelegate.self, scheme: "myapp", host: "example.com", interceptors: interceptors)
```

> 登录类拦截器通常注册在最前，以便后续拦截器读取用户状态。

### 5.2 拦截器协议（框架内置）

```swift
public protocol UInterceptor {
    func intercept(url: URL, scheme: String) throws -> URL
}
```

- 返回原 URL：放行，继续下一个拦截器
- 返回新 URL：重定向，后续拦截器基于新 URL 继续执行
- 抛出错误：终止路由

### 5.3 自定义拦截器模板

```swift
struct FooInterceptor: UInterceptor {
    func intercept(url: URL, scheme: String) throws -> URL {
        guard let value = url.port else { return url }
        let port = Router.Port(rawValue: value)
        // 仅拦截特定 Port
        guard port == .foo else { return url }
        // 判断条件
        guard App.foo.isRequired else { return url }
        // 重定向
        return try Router.url(for: FooTipsViewController.self)
    }
}
```

### 5.4 拦截器开发规范

| 规则 | 说明 |
|------|------|
| 拦截器必须是 `struct` | 轻量无状态 |
| 先判断 port 是否匹配 | 不匹配直接返回原 URL，避免不必要的处理 |
| 使用 `guard` 尽早返回 | 保持逻辑清晰 |
| 重定向时用 `Router.url(for:)` | 保持 URL 格式统一 |
| 新增拦截器需注册到初始化处 | 按优先级顺序添加 |

## 6. Port 权限扩展

框架内置 `.none` / `.login` / `.score` 三个 Port，其余业务 Port 由各项目扩展 `Router.Port`：

```swift
extension Router.Port {
    /// 需要 VIP
    static let vip = Router.Port(rawValue: 403)
    /// 需要付费
    static let paid = Router.Port(rawValue: 404)
}
```

> Port 值需全局唯一，避免冲突。

## 7. 参数传递规范

### 7.1 框架内置 Key

| Key | 用途 |
|-----|------|
| `Router.Key.url` | Web 页面 URL |
| `Router.Key.routerUrl` | 拦截后回跳的原路由 URL |

### 7.2 参数传递规范

| 规则 | 说明 |
|------|------|
| 参数值统一为 `String` 类型 | 路由参数类型为 `[String: String]?` |
| 数值参数需在 `creat` 中转换 | `parameters?["key"]?.intValue` |
| 使用 `guard` 验证必选参数 | 缺失返回 `nil` |
| 建议复杂参数用 `Parameter` 结构体 + Codable 序列化 | 保持类型安全 |
| 建议`fromSource` 参数统一传递 | 便于来源追踪 |

> 参数辅助方法（如 `Dictionary.asURL()`、`asMiniParameters()` 等扩展）由各项目自行提供，非框架内置 API。

## 8. 自动注册机制

URouter 使用 ObjC Runtime 自动发现并注册所有 `Routable` 实现类：

1. `Router.initialize(className:)` 传入 `AppDelegate.self`
2. 框架通过 `class_getImageName` 获取主程序二进制镜像
3. 遍历镜像中所有类，筛选符合 `Routable` 的类
4. 读取每个类的 `path` 集合，建立 `Path -> 类名` 映射表

> **无需手动注册路由**，只需实现 `Routable` 协议即可自动注册。

### 注册前提条件

| 条件 | 说明 |
|------|------|
| VC 必须继承 `UIViewController` | `Routable` 协议约束 |
| VC 类必须被编译到主程序中 | SPM 框架中的类不会被自动扫描 |
| `path` 不得重复 | 多个 VC 注册同一 Path 会导致冲突 |

## 9. 完整示例

### 9.1 新增一个需要登录的详情页路由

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

调用：

```swift
// 按类名跳转（推荐）
Router.open(action: .class(ScoreReportViewController.self), parameters: ["id": "123"])

// 按 URL 跳转（H5/推送场景）
Router.open(action: .url("myapp://example.com:300/score/report?id=123"))
```

### 9.2 新增一个模态弹窗路由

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

## 10. 注意事项

| 事项 | 说明 |
|------|------|
| Path 不可重复 | 两个 VC 注册同一 Path 会冲突，框架取后注册者 |
| `.class` 优先于 `.url` | 类名跳转编译期安全，URL 跳转仅用于动态场景 |
| 拦截器顺序敏感 | 登录拦截器须在最前，否则其他拦截器可能读取不到用户状态 |
| `creat` 拼写 | 框架使用 `creat`（非 `create`），实现时注意拼写 |
| `open` 的来源参数标签为 `form` | `Router.open(action:parameters:form:)`，`form` 即框架实际标签 |
| present 页面需导航栏时 | 在 `creat` 中包装项目自定义导航控制器 |
| SPM 类不被自动扫描 | `Routable` 实现类必须编译进主程序，SPPM 框架内类需手动注册或移至主程序 |
| `host` 显式传入 | 框架 `initialize` 的 `host` 默认值为 `eagersoft.com`，新项目应传入自身 host |

## 项目版值（优志愿 iOS，实测值详见 MEMORY「URouter 路由」「URouter 路由参数类型限制」节）

- **URL 形态**：`youzy://eagersoft.com:{port}/{模块}/{页面}`——`Router.initialize(className: AppDelegate.self, scheme: "youzy", ...)`（`Launch.swift:70`）；port 权限码与 Flutter 模块 RouteAuthority 同码表（200 开放 / 300 登录 / 403 VIP …），业务扩展 Port 见 §6
- **版本**：项目锁 **URouter 0.3.4**（0.3.5 已发布未升，见 MEMORY「自研 SPM 库本地仓库」节；源码在 `~/Eager/Frameworks/URouter`，DerivedData checkouts 只读勿改）
- **参数签名约束**：`Router.open(action:parameters:form:)` 的 `parameters` 是 **`[String: String]?`**——结构体/复杂类型装不下，需 JSON 序列化或目标页自拉数据；`form:` 是来源参数标签（非 `from`），决定 push 宿主
- **参数编码**：透传链 `URLQueryItem` → `URLComponents` 自动 percent-encode/decode 对称，`&` / `=` / 空格 / 中文 / `+` 均不丢真，业务侧无需编码防御
- **「零调用方」判定必补 `.class(X.self)` 扫描**：`Router.open(action: .class(X.self))` 类引用调用只 grep 深链 URL 查不到；壳化/Routable 类处置前必须跑 `rg '\.class\(X\.self\)'` 全项目扫描
- **静默失败排查链**：拦截器日志全过 →「URouter 跳转地址」打印后无下文 → 依次查 ① 路由表注册（`Router.canOpen(url:)`）② `creat(with:)` 返回 nil ③ `appTopVC.navigationController` 为 nil
- **Flutter 壳类红线（跳板壳模式）**：直继 fusion 容器类不进 `__objc_classlist` → 路由静默失败；正确做法是跳板壳模式——壳类（继承 UIViewController）实现 `Routable` 持路由，body 交给 Flutter 渲染，不直继 fusion 容器
