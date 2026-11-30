---
name: network
description: "iOS 网络层架构与使用规范（基于 Alamofire + RxSwift + UServer）。涵盖门面模式、ApiType 协议化接口定义、统一响应/错误模型、Observable 异步范式、缓存策略、拦截器/限流/日志、多环境配置、文件组织约定。USE FOR: 新增网络接口、定义 API、封装请求、缓存配置、拦截器开发、错误处理、网络层重构、多环境配置。DO NOT USE FOR: 路由规范、UI 布局、命名检查、业务逻辑实现、数据库设计、日志规范（见 os-logger skill）。"
license: MIT
metadata:
  author: youzy
  version: "1.3.0"
  scope: domain
---

# iOS 网络层架构与使用规范

业务层只接触 `App.uServer`（门面）+ 项目适配层（拦截器/限流/日志），**禁止直接调用 Alamofire / URLSession**。全链路以 `Observable` 驱动，接口用 `ApiType` 协议化声明。

> 本文件只放「每次写网络代码都必须遵守的规则 + 最小模板」。完整 API、缓存、拦截器、错误映射与完整示例在 `references/`，需要时按 §5 索引读取。

## 1. 必守规则

| # | 规则 |
|---|------|
| 1 | 只通过 `App.uServer` 发请求；模块可持有 `private static let server = App.uServer` 别名，禁止自行 new |
| 2 | 一个接口一个 `case`，参数用关联值；禁止全局可变参数 |
| 3 | `path` 全小写、多词驼峰；`method` 与编码器配对（GET → query，POST/PUT → JSON） |
| 4 | 请求参数必须 `Encodable`；禁止 `[String: Any]`（`Any` 不满足 `Encodable`） |
| 5 | 每个接口显式声明 `CacheConfiguration`（`strategy` / `expiry` / `module` 均必填） |
| 6 | 公共 header、签名、超时由 `RequestInterceptor.adapt` 统一注入；Api 只写业务专属 header |
| 7 | 业务层只处理 `NTError`；`URLError` / `AFError` 由框架映射 |
| 8 | 全 `Observable`，用 `uSubscribe` / `Observer` 订阅，`DisposeBag` 管理生命周期 |
| 9 | 调用时 `case` 必须全限定：`Login.Api.login(input)`；隐式成员 `.login(input)` 编译不过 |
| 10 | 缓存 key = path + parameters(MD5) + module；空集合不缓存 |
| 11 | 主动失效用 `App.uServer.removeCache(for:)` |
| 12 | 上传非 PNG 图片不能用框架 `upload`（硬编码 `image/png`），改用 `asyncUpload` 走原生 `AF.upload` |

## 2. 最小接口模板

```swift
extension News {
    enum Api: ApiType {
        case list(index: Int, items: Int)
        case publish(title: String, content: String)

        var baseURL: URL { Host.base }              // 集中管理，禁止散落字符串
        var headers: HTTPHeaders? { nil }           // 业务专属 header；公共 header 由拦截器加

        var path: String {
            switch self {
            case .list:    return "/news/list"
            case .publish: return "/news/publish"
            }
        }

        var method: HTTPMethod {
            switch self {
            case .list:    return .get
            case .publish: return .post
            }
        }

        var task: UTask {
            switch self {
            case .list(let index, let items):
                return .requestParameters(parameters: ["index": index, "items": items],
                                          encoder: URLEncodedFormParameterEncoder.queryString)
            case .publish(let title, let content):
                return .requestParameters(parameters: ["title": title, "content": content],
                                          encoder: JSONParameterEncoder.default)
            }
        }

        var configuration: CacheConfiguration {
            .init(strategy: .noCache, expiry: .never, module: "news")
        }
    }
}
```

> 无参请求用 `.requestPlan`；原始 body 用 `.requestData(Data)`。

## 3. 调用与错误

```swift
App.uServer
    .request(api: News.Api.list(index: 1, items: 20), type: List<NewsItem>.self)
    .uSubscribe(onSuccess: { list in
        // 主线程回调，直接更新 UI
    }, onFailure: { error in
        UHUD.showError(error, inView: view)
    })
    .disposed(by: disposeBag)
```

| 场景 | 写法 |
|------|------|
| 无 `result` 字段 | `type: VoidResult.self` |
| 列表 | `List<Element>`（框架内置 `Collection`，可直接 `for in` / `map`） |
| 错误展示 | 只接 `NTError`，用 `error.localizedDescription` |
| 多接口聚合 | `Observable.zip` / `.flatMap` / `.catchAndReturn` |

## 4. 文件组织

```
Module/News/
├── Api/News+Api.swift        # enum Api + ApiType 实现 + 请求参数模型
├── Server/News+Server.swift  # struct Server + static func + 多接口组合
├── Controllers/...
└── Models/NewsItem.swift     # 响应模型（Codable）
```

- Server 方法用 `static func`，不持状态
- 跨库类型用 `typealias` 简化（项目侧 `UServer+Extension.swift`）

## 5. 深入阅读（按需）

| 需要什么 | 读哪个 |
|----------|--------|
| 完整 `ApiType` / `UTask` / 参数编码器 / 接口声明模板 | `references/api-type.md` |
| `HttpResult` / `VoidResult` / `List` / `NTError` 语义 | `references/response-error.md` |
| 四种缓存策略、`Expiry`、缓存 key、主动失效 | `references/cache.md` |
| 拦截器、限流、日志、多环境与启动配置 | `references/interceptor.md` |
| 订阅方式、Server 模板、新增接口 / 上传完整示例 | `references/examples.md` |

## 6. 项目版值

subsystem、域名、签名算法、缓存版本枚举等项目专属值见 `MEMORY.md` 与项目 `AGENTS.md`。本文用 `Host.base`、`module: "news"` 等占位符，实际使用时替换为目标项目的具体值。

## 7. 注意事项

- 证书锁定默认未配置；金融/敏感项目应在 `Session` 注入 `ServerTrustManager`
- 框架 `upload` 硬编码 `mimeType: "image/png"`，非 PNG 上传需走 `asyncUpload`
- SPM 框架内的数据缓存路径基于主程序，需单独确认
