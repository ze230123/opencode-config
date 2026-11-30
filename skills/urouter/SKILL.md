---
name: urouter
description: "URouter 路由框架使用及命名规范（通用版）。包含 Routable 协议实现、路由注册、路由跳转、拦截器链、Port 权限扩展、Path 命名、参数传递、Transition 配置、自动注册机制。USE FOR: 新增路由、实现 Routable、路由跳转、拦截器开发、路由命名检查、参数传递、权限配置。DO NOT USE FOR: 功能实现、UI布局、日志（见 os-logger）、命名规范、非路由相关代码。"
license: MIT
metadata:
  author: youzy
  version: "2.2.0"
  scope: domain
---

# URouter 路由框架使用及命名规范

URouter 是 `Routable` 协议 + ObjC Runtime 自动注册的 Swift 路由框架，实现页面解耦与权限拦截。通过 SPM 引入，版本以项目 `Package.swift` 为准。

## 1. URL 格式

> `{scheme}://{host}:{port}/{模块名称}/{页面属性}?{参数}`

示例：`myapp://example.com:300/college/detail?collegeId=123`

| 部分 | 说明 |
|------|------|
| `scheme` | App 标识，启动时 `Router.initialize(...)` 传入 |
| `host` | App 域名，用于合法性校验；新项目必须显式传入，不要依赖默认值 |
| `port` | 权限控制，见下 |
| `path` | `{模块}/{页面}` |
| `query` | 参数，可选 |

### Path 命名

| 规则 | 格式 | 示例 |
|------|------|------|
| 模块首页 | `/{模块}/index` | `/college/index` |
| 模块列表 | `/{模块}/list` | `/college/list` |
| 模块详情 | `/{模块}/detail` | `/college/detail` |
| 模块功能页 | `/{模块}/{功能}` | `/smartFill/engine` |
| 兼容别名 | 同一 VC 可注册多个 Path | `/article/detail` + `/news/detail` |

- 全小写，多词驼峰：`/admissionProbability/index`
- 与项目模块名一致
- 一个 VC 可注册多个 Path（`path` 是 `Set<Router.Path>`），用于兼容旧 URL
- Path 不得重复：多个 VC 注册同一 Path 会冲突

### Port

`Router.Port` 是 `OptionSet`，`rawValue` 为 `Int`。框架仅内置 3 个：

| 常量 | 值 | 含义 |
|------|----|------|
| `.none` | 200 | 无限制 |
| `.login` | 300 | 须登录 |
| `.score` | 400 | 需成绩数据 |

其余业务 Port 由项目扩展，见 `references/advanced.md`。

## 2. Routable 实现

所有需要路由跳转的 VC 必须实现 `Routable`，用 `extension` 在文件末尾实现。

```swift
public protocol Routable: UIViewController {
    static var path: Set<Router.Path> { get }
    static var port: Router.Port { get }
    static var transition: Router.Transition { get }
    static func creat(with parameters: [String: String]?) -> UIViewController?
}
```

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

| 属性 | 规范 |
|------|------|
| `path` | 按 §1 命名，至少一个 Path |
| `port` | `.none` / `.login` / `.score`，或项目扩展 Port |
| `transition` | 标准页 `.push(animated: true)`；弹窗 `.present(animated: true)` |
| `creat(with:)` | 必选参数缺失返回 `nil`；可选参数直接取 |

> 框架方法名是 `creat`（不是 `create`），照抄拼写。

复杂参数（多字段、需要类型安全）用 `Parameter` 结构体 + Codable，见 `references/advanced.md`。

## 3. 跳转方式

```swift
// 按类名（推荐，编译期类型安全）
Router.open(action: .class(LoginViewController.self))
Router.open(action: .class(NewsDetailViewController.self), parameters: ["numId": id])
Router.open(action: .class(CollegeDetailController.self), parameters: ["code": code], form: self)

// 按 URL（H5 / 推送 / 后台配置）
Router.open(action: .url("myapp://example.com:200/college/detail?collegeId=123"))

// 系统 Scheme
Router.open(action: .scheme(.tel("10086")))
Router.open(action: .scheme(.setting))
Router.open(action: .scheme(.app("https://apps.apple.com/app/id123")))
```

其他 API：

```swift
let canOpen = try Router.canOpen(url: "myapp://example.com:200/college/detail")
let url = try Router.asURL(string: "myapp://example.com:200/college/detail?id=1")
let url1 = try Router.url(for: FooTipsViewController.self)
let url2 = try Router.url(for: LoginViewController.self,
                          parameters: [Router.Key.routerUrl: originalURL])
```

> `.class` 优先于 `.url`；URL 跳转只用于动态场景。`open` 的来源参数标签是 `form`（不是 `from`）。

## 4. 参数传递

| 规则 | 说明 |
|------|------|
| 参数类型为 `[String: String]?` | 结构体 / 复杂类型装不下 |
| 数值参数在 `creat` 中转换 | `parameters?["key"]?.intValue` |
| 必选参数用 `guard` 校验 | 缺失返回 `nil` |
| 复杂参数用 `Parameter` + Codable | JSON 序列化后传字符串 |
| 建议统一传 `fromSource` | 便于来源追踪与埋点 |

框架内置 Key：`Router.Key.url`（Web URL）、`Router.Key.routerUrl`（拦截后回跳原 URL）。

## 5. 自动注册

1. `Router.initialize(className: AppDelegate.self)` 传入启动类
2. 框架通过 `class_getImageName` 获取主程序镜像
3. 遍历镜像内所有类，筛选实现 `Routable` 的类
4. 读取 `path` 集合，建立 `Path -> 类名` 映射

**无需手动注册**，实现协议即可。前提：

| 条件 | 说明 |
|------|------|
| VC 必须继承 `UIViewController` | 协议约束 |
| VC 必须编译进主程序 | SPM 框架内的类不会被扫描 |
| `path` 不得重复 | 冲突时取后注册者 |

## 6. 注意事项

| 事项 | 说明 |
|------|------|
| `creat` 拼写 | 框架用 `creat`，不是 `create` |
| `open` 来源标签 | 是 `form`，不是 `from` |
| 拦截器顺序 | 登录拦截器须在最前，否则后续拦截器读不到用户状态 |
| present 需导航栏 | 在 `creat` 中包装项目自定义导航控制器 |
| SPM 类不被扫描 | 路由类必须编译进主程序，或手动注册 |
| host 显式传入 | 框架默认 `eagersoft.com` 是历史值，新项目必须传自己 host |

## 7. 深入阅读

| 需要什么 | 读哪个 |
|----------|--------|
| Transition 配置细节 | `references/advanced.md` |
| 拦截器链、自定义拦截器模板与规范 | `references/advanced.md` |
| 业务 Port 扩展 | `references/advanced.md` |
| `Parameter` 结构体复杂参数模式 | `references/advanced.md` |
| 需要登录的详情页 / 模态弹窗完整示例 | `references/advanced.md` |

## 8. 项目版值

真实 scheme / host / port 码表 / URouter 版本 / 参数签名约束 / 静默失败排查链见 `MEMORY.md`「URouter 路由」「URouter 路由参数类型限制」等条目，以及项目 `AGENTS.md`。
