---
name: network
description: "iOS 网络层架构与使用规范（通用版）。基于 Alamofire + RxSwift 的三层网络架构，涵盖门面模式、ApiType 协议化接口定义、统一响应/错误模型、Observable 异步范式、缓存策略、拦截器/限流/日志、多环境配置、文件组织约定。USE FOR: 新增网络接口、定义 API、封装请求、缓存配置、拦截器开发、错误处理、网络层重构、多环境配置。DO NOT USE FOR: 路由规范、UI 布局、命名检查、业务逻辑实现、数据库设计。"
license: MIT
metadata:
  author: youzy
  version: "1.1.0"
---

# iOS 网络层架构与使用规范

基于 `Alamofire`（底层网络）+ `RxSwift`（异步范式）+ 磁盘缓存的自研网络层设计规范。全链路以 `Observable` 驱动，接口协议化定义，统一响应与错误模型，缓存策略对象化，拦截器可插拔。

> 文中 `BaseURL`、`签名算法`、`错误码`、`业务 Token` 等为占位符，实际使用时替换为目标项目的具体值。

## 1. 三层架构

```
┌─ 底层网络库 ──────────────┐
│  Alamofire（HTTP/上传/下载） │   不直接使用，由封装层隔离
└────────────┬──────────────┘
             │
┌─ 自研封装层 ──────────────┐
│  Server 门面 + Strategy 缓存 │   对外唯一入口，组合 Session/Cache/Validator/Logger
│  + ApiType 协议 + 响应模型   │
└────────────┬──────────────┘
             │
┌─ 项目适配层 ──────────────┐
│  RequestAdapter 签名拦截器   │   项目特定：签名/公共 header/限流/日志/全局错误
│  + Verifier 限流 + Logger   │
└───────────────────────────┘
```

| 层 | 职责 | 可替换性 |
|----|------|---------|
| 底层网络库 | HTTP 协议、序列化、上传下载 | 封装层隔离，可换 URLSession/其他 |
| 自研封装层 | 门面、协议、响应模型、缓存策略、Rx 桥接 | 核心稳定，跨项目复用 |
| 项目适配层 | 签名、限流、日志、全局错误、环境配置 | 项目特定，随项目定制 |

**原则**：业务层只接触「自研封装层 + 项目适配层」，禁止直接调用 Alamofire；每层职责单一，可独立替换。

## 2. 门面模式（Server）

对外只暴露一个 `Server` 结构体，构造时注入所有依赖，全局唯一实例。

### 2.1 门面定义

```swift
public struct Server {
    public typealias CatchError = ((NTError) throws -> Void)    // throws 闭包，非 ((NTError) -> Void)

    public let cache: RxCache = RxCache()          // 唯一对外存储属性（public let）
    private let validator: RequestVerifiable        // private，非可选，必填
    private let catchError: CatchError?            // private，throws 闭包
    private let session: Session                   // private

    public func upload(api: ApiType) -> Observable<String> { ... }   // 取 URL 版，仅 api 参数

    public init(validator: RequestVerifiable,                     // 必填，无默认值
                interceptor: RequestInterceptor?,                  // 非 Server 存储属性，注入 Session
                logger: EventMonitor = Logger(),                    // 默认框架内置 Logger()，非 nil
                catchError: CatchError? = nil) {
        self.validator = validator
        self.catchError = catchError
        session = Session(interceptor: interceptor, eventMonitors: [logger])   // interceptor/logger 进 Session
    }
}
```

> **关键厘清**：
> - `cache` 是唯一对外存储属性（`public let`）；`validator`/`catchError`/`session` 均为 `private`。
> - `interceptor`/`logger` 是 `init` 参数，注入 `Session(interceptor:logger:)`，**非 Server 属性**。
> - `catchError` 是 `throws` 闭包（`typealias CatchError = ((NTError) throws -> Void)`）。
> - `validator` 必填无默认值；`logger` 默认框架内置 `Logger()`。

### 2.2 核心方法

| 方法 | 签名 | 用途 |
|------|------|------|
| 请求 | `func request<T: Codable>(api: ApiType, type: T.Type) -> Observable<T>` | 标准数据请求 |
| 上传解析模型 | `func upload<T: Codable>(api: ApiType, data: Data, name: String, type: T.Type = T.self) -> Observable<T>` | 文件/图片上传，解析为模型 |
| 上传取 URL | `func upload(api: ApiType) -> Observable<String>` | 仅 `api` 参数，上传后返回资源 URL |
| 删缓存 | `func removeCache(for api: ApiType)` | 主动失效某接口缓存 |

> 两个 `upload` 重载别混淆：取 URL 版只接 `api`，解析模型版带 `data/name/type`。

### 2.3 单例与别名约定

```swift
// 全局懒加载单例
static var uServer: Server = {
    Server(validator: RequestVerifier.default,
           interceptor: RequestAdapter(),
           logger: NetworkLogger(),    // 项目自定义 EventMonitor，框架默认为 Logger()
           catchError: ExceptionHandler.catchError)
}()

// 各模块持有别名，减少重复访问
private static let server = App.uServer
```

> **强制**：全局唯一 `Server` 实例，模块通过 `private static let server = App.uServer` 持有别名，禁止自行 new。

## 3. ApiType 协议化接口定义

所有接口通过协议约束声明，一个接口一个 `case`，参数随 `case` 关联值传入。

### 3.1 协议定义

```swift
public protocol ApiType: URLRequestConvertible {
    var baseURL: URL { get }              // 域名
    var path: String { get }              // 接口路径
    var method: HTTPMethod { get }        // HTTP 方法
    var headers: HTTPHeaders? { get }    // 业务专属 header（公共 header 由拦截器注入）
    var task: UTask { get }               // 请求参数任务
    var configuration: CacheConfiguration { get }  // 缓存配置
}
```

`asURLRequest()` 由协议默认实现统一拼接 `baseURL.appendingPathComponent(path)`、设置 `method/headers`、调用 `task.encodeParamters(into:)`，业务无需重复实现。

### 3.2 UTask 参数任务

```swift
public enum UTask {
    case requestPlan                                          // 无参请求
    case requestParameters(parameters: Encodable, encoder: ParameterEncoder)  // 带参，Encodable 非 [String: Any]
    case requestData(Data)                                    // 原始 body
}
```

> 参数需 `Encodable`，框架内部用 `AnyEncodable(parameters)` 擦除 `Encodable` 具体类型后交给 Alamofire `ParameterEncoder` 编码；业务侧传 `Encodable` 结构体或字典字面量（如 `["index": index, "items": items]` 推演为 `[String: Int]`）即可，**禁用 `[String: Any]`**（`Any` 不 `Encodable`，照抄编译失败）。

| 任务 | 编码器 | 适用 |
|------|--------|------|
| 无参 | — | GET 查询配置、POST 无 body |
| JSON body | `JSONParameterEncoder.default` | POST/PUT 提交 JSON |
| Query 参数 | `URLEncodedFormParameterEncoder.queryString` | GET 查询、表单上传 |
| 原始 Data | — | 二进制 body |

### 3.3 接口声明模板

```swift
// MARK: - Api
extension News {
    enum Api: ApiType {
        case newsList(index: Int, items: Int)        // 列表（带参）
        case newsDetail(id: String)                  // 详情
        case publish                                 // 发布（无参）

        var baseURL: URL { URL(string: Host.base)! }
        var headers: HTTPHeaders? { nil }            // 业务专属 header，公共 header 由拦截器加
        var configuration: CacheConfiguration { .init(strategy: .noCache, expiry: .never, module: "news") }

        var path: String {
            switch self {
            case .newsList:   return "/news/list"
            case .newsDetail:  return "/news/detail"
            case .publish:      return "/news/publish"
            }
        }

        var method: HTTPMethod {
            switch self {
            case .newsList, .newsDetail: return .get
            case .publish:               return .post
            }
        }

        var task: UTask {
            switch self {
            case .newsList(let index, let items):
                return .requestParameters(parameters: ["index": index, "items": items],
                                          encoder: URLEncodedFormParameterEncoder.queryString)
            case .newsDetail(let id):
                return .requestParameters(parameters: ["id": id],
                                          encoder: URLEncodedFormParameterEncoder.queryString)
            case .publish:
                return .requestPlan
            }
        }
    }
}
```

### 3.4 接口定义规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 一个接口一个 `case` | 参数用关联值传入，禁止全局可变参数 | 强制 |
| `path` 集中在 `switch` 声明 | 全小写，多词驼峰 `/news/detail` | 强制 |
| `method` 与 `task` 配对 | GET 用 query encoder，POST 用 JSON encoder | 强制 |
| 业务专属 header 才写 `headers` | 公共 header（token/uid/版本）由拦截器统一注入 | 强制 |
| 每个接口显式声明 `configuration` | 不依赖全局默认缓存策略 | 强制 |
| `baseURL` 从集中管理的 `Host` 取 | 禁止散落字符串，见 §9 | 强制 |

## 4. 统一响应模型

### 4.1 顶级响应

```swift
public struct HttpResult<Element: Codable>: Codable {
    public var message: String = ""
    public var result: Element?
    public var code: String = ""        // String，非 Int；var 非 let；默认 ""
    public var isSuccess: Bool = false   // 存储属性，后端返回，非计算属性

    init(message: String, result: Element?, code: String, isSuccess: Bool) { ... }   // internal，业务层只解码不构造
}

public struct HttpNoneResult: Codable {           // 无 result 字段的响应
    var message: String = ""
    var code: String = ""               // String
    var isSuccess: Bool = false          // 存储属性，后端返回
}
```

> `isSuccess` 是后端返回的存储字段（封装层在 `responseDecodable` 内依 `httpResult.isSuccess` 抛 `NTError.server(statusCode: httpResult.code, message: httpResult.message)`），**不是** `code == 200` 本地计算。**业务层只关心 `result` 泛型**，`message/code/isSuccess` 由封装层统一处理。

### 4.2 空响应占位

后端返回无 `result` 字段时，用 `VoidResult` 占位避免 `nil` 解码失败：

```swift
public protocol VoidDataType {           // 无 Codable 约束
    static func emptyValue() -> Self
}

public struct VoidResult: Codable { public init() {} }

extension VoidResult: VoidDataType {
    public static func emptyValue() -> VoidResult { VoidResult() }
}
```

请求时用 `VoidResult.self`：`server.request(api: .publish, type: VoidResult.self)`。

### 4.3 分页列表模型

```swift
public struct List<Element: Codable>: Codable {
    public var items: [Element] = []
    public var totalCount: Int = 0
    public init(items: [Element], totalCount: Int) { ... }
}

extension List: Collection {
    public var count: Int { items.count }
    public var isEmpty: Bool { items.isEmpty }
    public var startIndex: Int { 0 }                 // 非 items.startIndex
    public var endIndex: Int { items.count }         // 非 items.endIndex
}

extension List: MutableCollection {                  // 漏则 subscript 缺 set
    public subscript(position: Int) -> Element {
        get { items[position] }
        set { items[position] = newValue }            // set 不可缺
    }
    public func index(after i: Int) -> Int {
        return i + 1 <= endIndex ? i + 1 : endIndex  // 非 items.index(after:)
    }
}
```

> 实现 `Collection` + `MutableCollection`，列表可直接用 `for in`、`map`、`count`、下标读写等语法。

### 4.4 响应模型规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 统一顶级响应 `HttpResult<T>` | 业务层只解 `result`，`isSuccess` 由后端字段决定，非本地 code 判断 | 强制 |
| 空响应用 `VoidResult` 占位 | 避免 `result == nil` 解码失败 | 强制 |
| 列表用 `List<T>` | 内置 `Collection` + `MutableCollection`，复用遍历语法 | 强制 |
| `isSuccess` 在封装层前置校验 | 依据后端返回的 `isSuccess` 字段，失败抛 `NTError.server(statusCode:message:)` | 强制 |
| 业务值类型用 `ValueResult` | `IntValueResult`/`BoolValueResult` 通用值响应 | 推荐 |

## 5. 统一错误模型

### 5.1 错误枚举收敛

```swift
public enum NTError: Error {
    case noCache                                       // 无缓存
    case resultEmpty                                   // 结果为空
    case overload                                      // 频率限制
    case timeout                                       // 超时
    case noNetwork                                     // 无网络
    case httpOther(statusCode: Int, message: String)  // HTTP 其他错误（statusCode 为 Int）
    case server(statusCode: String, message: String)  // 业务状态码错误（statusCode 为 String，多 message 关联值）
    case serializationFailed(error: Error)             // 带关联值
    case unknown(Error)                                // 带关联值
    case custom(message: String)                       // 标签 message
}
```

### 5.2 本地化描述

```swift
extension NTError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .noCache:                       return "未找到缓存"
        case .resultEmpty:                   return "服务器返回为空"
        case .overload:                      return "请求过于频繁"
        case .timeout:                       return "连接超时"
        case .noNetwork:                     return "世界最遥远的距离是你我断联，请检查网络！"
        case .httpOther(let statusCode, let message):
            return "http status code: \(statusCode), \(message)"
        case let .server(_, message):        return message
        case .serializationFailed(let error): return "序列化错误 \(error)"
        case .unknown(let error):           return error.localizedDescription
        case .custom(let message):          return message
        }
    }
}
```

> 以上文案逐字保留自 UServer 源码（含口语化"世界最遥远的距离是你我断联"），定位为 UServer 使用规范，不改成通用文案。

### 5.3 错误统一映射

```swift
public class ApiExceptionHandler {              // class，非 enum
    static func mapNTError(_ error: Error) -> NTError {   // static，无 public（internal）
        do {
            return try error.mapNTError()       // 先尝试实例方法（NTError 直传）
        } catch URLError.timedOut {
            return NTError.timeout
        } catch URLError.notConnectedToInternet {    // 非 notConnectedToNetwork
            return NTError.noNetwork
        } catch AFError.responseValidationFailed(reason: .unacceptableStatusCode(code: let code)) {
            let msg = HTTPURLResponse.localizedString(forStatusCode: code)
            return NTError.httpOther(statusCode: code, message: msg)
        } catch AFError.sessionTaskFailed(let error) {
            return mapNTError(error)            // 递归
        } catch {
            return NTError.unknown(error)
        }
    }
}
```

> **可见性**：`ApiExceptionHandler.mapNTError` 为 `internal`，业务层**不直接调用**——`Observer.on` 与 `uSubscribe` 内部自动调用，业务层只接收 `NTError`。

### 5.4 错误处理规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 单一 `NTError` 枚举覆盖所有错误 | 上层只判一种类型 | 强制 |
| 实现 `LocalizedError` | 统一中文描述，UI 直接展示 | 强制 |
| `URLError/AFError` → `NTError` 统一映射 | `ApiExceptionHandler.mapNTError` 收口（internal，框架内部 Observer/uSubscribe 自动调） | 强制 |
| 业务失败（`isSuccess == false`）前置抛错 | 在 `responseDecodable` 内依 `httpResult.isSuccess` 抛 `NTError.server(statusCode:message:)` | 强制 |
| 全局错误用 `catchError` 闭包注入 | 不阻断 Rx 链，见 §6.3 | 强制 |
| UI 提示用 `error.localizedDescription` | 不暴露原始 Error | 推荐 |

## 6. Observable 异步范式

全链路 `Observable<T>` 驱动，禁止混用闭包回调与 async/await（上传可单独适配 async）。

### 6.1 请求返回 Observable

```swift
server.request(api: News.Api.newsList(index: 1, items: 20), type: List<NewsItem>.self)
// 返回 Observable<List<NewsItem>>，业务层只拿 Element
```

### 6.2 两种订阅方式

#### 方式 A：闭包式（最常用，一次性请求）

```swift
server
    .request(api: News.Api.newsDetail(id: id), type: NewsDetail.self)
    .uSubscribe(onSuccess: { detail in
        self.updateUI(with: detail)
    }, onFailure: { error in
        UHUD.showError(error, inView: self.view)
    })
    .disposed(by: disposeBag)
```

#### 方式 B：协议式（列表/分页/多请求复用）

`ObserverHandler` 协议完整签名：

```swift
public protocol ObserverHandler where Self: NSObject {   // 实现方必须是 NSObject 子类（VC 适用）
    associatedtype Element                                  // 由 onSuccess 参数推演
    func onSuccess(_ item: Element)
    func onFailure(_ error: NTError)
}
```

VC 持有 observer，实现 `ObserverHandler` 协议：

```swift
class NewsListViewController: ObserverHandler {
    private(set) lazy var observer = Observer(observer: self)

    func onSuccess(_ item: [NewsItem]) {
        dataSource.append(contentsOf: item)
        tableView.reloadData()
    }

    func onFailure(_ error: NTError) {
        UHUD.showError(error, inView: view)
    }

    func loadMore() {
        News.Server.newsList(index: pageIndex, items: 20,
                             disposeBag: disposeBag, observer: observer)
    }
}
```

模块 Server 内部：
```swift
extension News {
    struct Server {
        static func newsList(index: Int, items: Int, disposeBag: DisposeBag, observer: Observer<List<NewsItem>>) {
            App.uServer
                .request(api: Api.newsList(index: index, items: items), type: List<NewsItem>.self)
                .subscribe(observer)
                .disposed(by: disposeBag)
        }
    }
}
```

### 6.3 全局错误注入

```swift
// Server 内部 toObservable：strategy.execute 是四策略分发入口，负责限流判断 + 缓存读写 + .map{$0.result} 剥离 CacheResult
func toObservable<T: Codable>(_ observable: Observable<CacheResult<T>>, strategy: BaseStrategy) -> Observable<T> {
    return strategy.execute(cache, validator: validator, observable: observable)
        .observe(on: ConcurrentDispatchQueueScheduler(qos: .default))   // .default 非 .utility
        .do(onError: { try catchError?(try $0.mapNTError()) })           // 实例方法 mapNTError()，双重 try
}
```

> **缓存执行链路**：`strategy.execute(cache, validator:validator, observable:observable)` 是四策略（`NoCacheStrategy`/`CacheAndRemoteDistinctStrategy`/`FirstCacheStrategy`/`FirstRequestStrategy`）分发入口，各自实现限流判断 + 缓存读写 + `.map { $0.result }` 剥离 `CacheResult`，返回 `Observable<T>`。

**两个 `mapNTError` 必须厘清**：
1. **`Error` 实例方法** `mapNTError() throws -> NTError`：`guard let error = asNTError else { throw self }; return error`。`toObservable` 用的是**这个**（`try $0.mapNTError()`，双重 try）——先尝试把 `Error` 转回 `NTError`，转换失败则 `throw self` 由外层 `catchError?` 接住。
2. **`ApiExceptionHandler` 静态方法** `static func mapNTError(_ error: Error) -> NTError`（internal 非 public）：do-catch 把 `URLError`/`AFError` 系统错误映射成 `NTError`。`Observer.on`/`uSubscribe` 内部用**这个**（见 §5.3）。

### 6.4 Rx 组合操作（推荐用法）

| 操作 | 场景 | 示例 |
|------|------|------|
| `Observable.zip` | 多接口并发，全部成功才回调 | 配置类多接口聚合 |
| `.catchAndReturn` | 失败降级到本地缓存/默认值 | 兜底本地缓存 |
| `.retry(when:)` | 自定义重试节奏 | 弱网重试 |
| `.flatMap` | 串接多请求 | 登录后拉取用户信息 |
| `ifEmpty(switchTo:)` | 缓存为空切请求 | `firstCache` 策略内部 |

```swift
// 多接口并发 + 失败兜底
let version = server.request(api: .version, type: ConfigResult.self)
let tabbar = server.request(api: .tabbar, type: ConfigResult.self)
    .catchAndReturn(ConfigResult(cache: App.Cache.tabbar))  // 失败用本地缓存

Observable.zip(version, tabbar)
    .map { Config(version: $0, tabbar: $1) }
    .uSubscribe(onSuccess: onSuccess, onFailure: onFailure)
    .disposed(by: disposeBag)
```

### 6.5 异步范式规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 全 `Observable<T>` 驱动 | 禁止混用闭包回调/async-await（上传例外） | 强制 |
| 主线程回调统一收口 | `uSubscribe` 用 `observe(on: MainScheduler.asyncInstance)`；`Observer.on` 用 `DispatchQueue.main.async` 包裹；两者内部均调 `ApiExceptionHandler.mapNTError` | 强制 |
| 生命周期用 `DisposeBag` | VC/BaseController 持有，随生命周期释放 | 强制 |
| fire-and-forget 用 `_ = ` 丢弃订阅 | 埋点/日志上传，不持引用 | 推荐 |
| 全局错误用 `.do(onError:)` 注入 | `toObservable` 内 `.do(onError:)` 调实例 `mapNTError()` 后注入 `catchError` | 强制 |
| 错误透传统一 `mapNTError` | 订阅前转换 | 强制 |

## 7. 缓存策略

### 7.1 四策略枚举

```swift
public enum CacheStrategy {
    case noCache            // 不缓存
    case cacheAndRequest   // 先返回缓存，再请求最新（concat + distinctUntilChanged）
    case firstCache        // 优先缓存，为空才请求（ifEmpty switchTo）
    case firstRequest      // 优先请求，失败回退缓存（remote.catch → cache）
}
```

| 策略 | 适用 | 行为 |
|------|------|------|
| `noCache` | 实时性要求高（发布、支付） | 每次都请求 |
| `cacheAndRequest` | 列表页（先秒开缓存再刷新） | 缓存 + 最新，去重 |
| `firstCache` | 配置类（可用旧值兜底） | 缓存命中直接返回，否则请求 |
| `firstRequest` | 离线可用类 | 请求失败才读缓存 |

### 7.2 缓存配置三要素

```swift
public struct CacheConfiguration {
    var strategy: CacheStrategy   // 策略
    var expiry: Expiry            // 过期时间
    var module: String            // 版本模块（用于整批失效），必填非可选

    public init(strategy: CacheStrategy, expiry: Expiry, module: String) { ... }
}
```

```swift
var configuration: CacheConfiguration {
    .init(strategy: .firstCache, expiry: .time(.month(1)), module: CacheVersion.college)
}
```

> `module` 非 `String?`，必填；示例用项目 `CacheVersion.college`（项目缓存版本枚举，整批失效用）。

### 7.3 缓存 key

```
key = path + parameters(MD5) + module
```

> 参数进 key，避免同接口不同参数缓存冲突；`module` 用于版本化整批失效。

### 7.4 过期时间语义化

```swift
public enum Expiry {
    case never
    case time(Time)        // 嵌套 Time 枚举
    case date(Date)

    var date: Date { ... }
}

extension Expiry {
    public enum Time {            // Expiry.Time，非 Expiry
        case seconds(Int)        // Int，非 TimeInterval
        case minute(Int)
        case hour(Int)
        case day(Int)
        case month(Int)
        case year(Int)
    }
}
```

> **用法（嵌套语义化，照抄编译）**：
> - `expiry: .never`（永久）
> - `expiry: .time(.month(1))`（1 个月，注意 `.time(...)` 包裹）
> - `expiry: .date(someDate)`

### 7.5 缓存规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 每个接口显式声明 `CacheConfiguration` | 不依赖全局默认 | 强制 |
| 缓存 key 含 `path + parameters + module` | 参数进 key 避免冲突 | 强制 |
| 过期时间用语义化 `Expiry` | `Expiry.time(.hour(1))` 嵌套语义化，禁裸 `TimeInterval`；无缓存用 `.never`，非 `.none` | 强制 |
| 空集合不缓存 | `Collection.isEmpty` 跳过，避免脏数据 | 强制 |
| 缓存版本化用 `module` | 响应头驱动，后端推版本整批失效 | 推荐 |
| 主动失效用 `removeCache(for:)` | 数据变更后清理对应接口缓存 | 强制 |

```swift
// 主动失效缓存
App.uServer.removeCache(for: News.Api.newsList(index: 1, items: 20))
```

## 8. 拦截器 / 限流 / 日志

### 8.1 签名拦截器（RequestInterceptor）

公共 header 与签名在 `adapt` 统一注入，业务无感：

```swift
public final class RequestAdapter: RequestInterceptor {
    public func adapt(_ urlRequest: URLRequest, for session: Session, completion: @escaping (Result<URLRequest, Error>) -> Void) {
        var request = urlRequest
        request.timeoutInterval = 30                              // 统一超时
        request.headers.add(.init(name: "x-token", value: App.token))  // 公共 header
        request.headers.add(.init(name: "x-uid", value: App.uid))
        request.headers.add(.init(name: "x-version", value: App.version))
        request.setValue(signature(for: request), forHTTPHeaderField: "x-signature")  // 签名
        completion(.success(request))
    }

    private func signature(for request: URLRequest) -> String {
        // 项目特定签名算法，按后端规范实现
    }
}
```

### 8.2 频率限制（RequestVerifiable）

限流分两层，框架协议与项目实现区分清楚：

**框架层**（`RequestVerifiable` 协议，仅两个方法，框架不内置档位）：
```swift
public protocol RequestVerifiable {
    func invalid(api: String, parameter: String) -> Bool   // 是否超限
    func save(_ api: String, parameter: String)            // 记录请求
}
```

**项目实现示例**（三档档位 + GRDB 持久化，属项目 `RequestVerifier`，非框架内置）：

| 档位 | 维度 | 示例阈值 |
|------|------|---------|
| `apiAndParameter` | 接口 + 参数 | 1s / 8 次 |
| `api` | 接口 | 10s / 200 次 |
| `all` | 全局 | 60s / 1000 次 |

> 记录持久化用 GRDB（跨进程生效）。项目 `RequestVerifier` 实现 `RequestVerifiable` 协议，超限返回 `NTError.overload` 或降级读缓存，注入 `Server.validator`。

### 8.3 日志监控（EventMonitor）

**框架内置 `Logger` 类**（`Server.init` 默认值 `logger: EventMonitor = Logger()`），内部用 `print` 输出（`#if DEBUG` 限定）。项目可用自定义 `EventMonitor`（如基于 `os.Logger` 的实现）替换。

基于 Alamofire `EventMonitor` 监听请求生命周期，不侵入业务：

```swift
public final class NetworkLogger: EventMonitor {   // 项目自定义版，非框架默认（默认为 Logger()）
    let logger = Logger(subsystem: "com.example.app", category: "Network")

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

> 敏感字段用 `.private` 脱敏，概要 `.info`、详情 `.debug`、失败 `.error`。详见 `os-logger` skill。

### 8.4 拦截器规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 公共 header 在拦截器统一注入 | Api 层只声明业务专属 header | 强制 |
| 签名走 `RequestInterceptor.adapt` | 业务无感，按后端规范计算 | 强制 |
| 超时在 `adapt` 内统一设置 | `timeoutInterval` | 强制 |
| 限流用 `RequestVerifiable` + 持久化记录 | 框架协议仅 `invalid/save`，档位由项目实现 | 推荐 |
| 日志走 `EventMonitor` | 框架默认 `Logger()`，项目可换 os.Logger 分级 + 隐私脱敏 | 强制 |
| 全局错误用 `catchError` 闭包 | Token 过期跳登录等，见 §5.4 | 强制 |

## 9. 配置与多环境

### 9.1 BaseURL 集中管理

```swift
public enum Host {
    static var base: URL { URL(string: baseURLString)! }

    // 派生域名用 base + 路径
    static var api: URL { base.appendingPathComponent("/api") }
    static var user: URL { base.appendingPathComponent("/user") }
    static var upload: URL { base.appendingPathComponent("/upload") }
}
```

### 9.2 多环境靠 Info.plist + 编译标志

| 配置方式 | 用途 |
|---------|------|
| Info.plist 字典（`URLHost`） | 不同 configuration 配不同 Info.plist，域名随包切换 |
| `#if DEVELOP` | scheme 切换 http/https、测试环境 |
| `#if DEBUG` | `isProduction` |
| `#if APPSTORE` | `isAppStore` |

```swift
public enum Host {
    static var scheme: String {
        #if DEVELOP
        return "http"   // 开发环境，notify 强制 https
        #else
        return "https"
        #endif
    }

    static var baseURLString: String {
        Bundle.main.object(forInfoDictionaryKey: "URLHost") as? String ?? ""
    }
}
```

### 9.3 启动初始化

```swift
// AppDelegate / Launch 流程
func application(_ application: UIApplication, didFinishLaunchingWithOptions _) -> Bool {
    Launch.run()   // 内部配置 UBase/UHUD/Router/ImageCache/AppDatabase 等
    return true
}

// App.uServer 懒加载，首次访问才构造
extension App {
    static var uServer: Server = { Server(...) }()
}
```

### 9.4 配置规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 域名在 `Host` 集中声明 | 派生用 `base + "/路径"` | 强制 |
| 多环境用 Info.plist + `#if` 编译标志 | 禁止运行时判断 | 强制 |
| 启动流程集中在 `Launch.run()` | 不在 AppDelegate 散落初始化 | 推荐 |

## 10. 文件组织约定

### 10.1 模块内分文件

```
Module/News/
├── Api/
│   └── News+Api.swift          # enum Api + ApiType 实现 + 请求参数模型
├── Server/
│   └── News+Server.swift       # struct Server + 静态方法 + 业务组合
├── Controllers/
│   └── NewsListViewController.swift
└── Models/
    └── NewsItem.swift          # 响应模型
```

| 文件 | 职责 |
|------|------|
| `+Api.swift` | `enum Api: ApiType` + `path/method/task/configuration` + 请求参数模型 |
| `+Server.swift` | `struct Server` + `static func` 请求方法 + 多接口组合 |
| `Models/` | 响应模型（Codable） |

### 10.2 Server 方法签名模板

```swift
extension News {
    struct Server {
        // 闭包式（最常用）
        static func newsDetail(id: String, disposeBag: DisposeBag,
                               onSuccess: @escaping (NewsDetail) -> Void,
                               onFailure: @escaping (NTError) -> Void) {
            App.uServer
                .request(api: Api.newsDetail(id: id), type: NewsDetail.self)
                .uSubscribe(onSuccess: onSuccess, onFailure: onFailure)
                .disposed(by: disposeBag)
        }

        // Observer 式（列表/复用）
        static func newsList(index: Int, items: Int, disposeBag: DisposeBag,
                             observer: Observer<List<NewsItem>>) {
            App.uServer
                .request(api: Api.newsList(index: index, items: items), type: List<NewsItem>.self)
                .subscribe(observer)
                .disposed(by: disposeBag)
        }

        // 返回 Observable（供链式组合）
        static func newsListObservable(index: Int, items: Int) -> Observable<List<NewsItem>> {
            App.uServer.request(api: Api.newsList(index: index, items: items),
                                type: List<NewsItem>.self)
        }
    }
}
```

### 10.3 typealias 简化

```swift
// 跨库类型起短名，业务层少写前缀（项目侧 UServer+Extension.swift）
typealias UTask = UServer.UTask
typealias UApiType = UServer.ApiType
typealias UObserver = UServer.Observer
typealias UObserverHandler = UServer.ObserverHandler   // 漏则协议式订阅用不了短名
typealias NTError = UServer.NTError
```

> 框架侧 `UServer.swift` 已 re-export 以下类型，业务层可直接用短名：`DisposeBag`/`Observable`/`Session`/`HTTPMethod`/`HTTPHeaders`/`JSONParameterEncoder`/`URLParameterEncoder`/`RequestInterceptor`。

### 10.4 文件组织规范

| 规则 | 说明 | 级别 |
|------|------|------|
| 模块内 `+Api.swift` / `+Server.swift` 分文件 | 职责分离 | 强制 |
| Server 方法用 `static func` | 无状态，模块直接调用 | 强制 |
| 响应模型放 `Models/` | 与网络层分离 | 强制 |
| 跨库类型用 `typealias` 简化 | 业务层少写前缀 | 推荐 |

## 11. 完整示例

### 11.1 新增一个带缓存的列表接口

**Api 定义** (`News+Api.swift`)：
```swift
extension News {
    enum Api: ApiType {
        case newsList(index: Int, items: Int)

        var baseURL: URL { Host.api }
        var headers: HTTPHeaders? { nil }
        var configuration: CacheConfiguration {
            .init(strategy: .cacheAndRequest, expiry: .time(.hour(1)), module: CacheVersion.news)
        }
        var path: String { "/news/list" }
        var method: HTTPMethod { .get }
        var task: UTask {
            .requestParameters(parameters: ["index": index, "items": items],
                               encoder: URLEncodedFormParameterEncoder.queryString)
        }
    }
}
```

**Server 方法** (`News+Server.swift`)：
```swift
extension News {
    struct Server {
        static func newsList(index: Int, items: Int, disposeBag: DisposeBag,
                             onSuccess: @escaping (List<NewsItem>) -> Void,
                             onFailure: @escaping (NTError) -> Void) {
            App.uServer
                .request(api: Api.newsList(index: index, items: items), type: List<NewsItem>.self)
                .uSubscribe(onSuccess: onSuccess, onFailure: onFailure)
                .disposed(by: disposeBag)
        }
    }
}
```

**VC 调用**：
```swift
News.Server.newsList(index: 1, items: 20, disposeBag: disposeBag,
                     onSuccess: { list in
                         self.dataSource = Array(list)
                         self.tableView.reloadData()
                     },
                     onFailure: { error in
                         UHUD.showError(error, inView: self.view)
                     })
```

### 11.2 新增一个 POST 提交（无响应）

```swift
extension News {
    enum Api: ApiType {
        case publish(title: String, content: String)
        var path: String { "/news/publish" }
        var method: HTTPMethod { .post }
        var task: UTask {
            .requestParameters(parameters: ["title": title, "content": content],
                               encoder: JSONParameterEncoder.default)
        }
        var configuration: CacheConfiguration { .init(strategy: .noCache, expiry: .never, module: "news") }
    }
}

// 调用（空响应用 VoidResult）
News.Server.publish(title: "标题", content: "正文", disposeBag: disposeBag,
                     onSuccess: { _ in UHUD.showSuccess("发布成功") },
                     onFailure: { error in UHUD.showError(error, inView: view) })

// Server 内部
static func publish(title: String, content: String, disposeBag: DisposeBag,
                    onSuccess: @escaping (VoidResult) -> Void,
                    onFailure: @escaping (NTError) -> Void) {
    App.uServer
        .request(api: Api.publish(title: title, content: content), type: VoidResult.self)
        .uSubscribe(onSuccess: onSuccess, onFailure: onFailure)
        .disposed(by: disposeBag)
}
```

### 11.3 图片上传

```swift
extension Upload {
    enum Api: ApiType {
        case image(parameter: [String: String])   // Encodable 兼容类型，禁 [String: Any]
        var path: String { "/upload/image" }
        var method: HTTPMethod { .post }
        var task: UTask {
            .requestParameters(parameters: parameter,
                               encoder: URLEncodedFormParameterEncoder.queryString)
        }
        var configuration: CacheConfiguration { .init(strategy: .noCache, expiry: .never, module: "upload") }
    }
}

// 调用
// ⚠️ 框架 upload 硬编码 mimeType: "image/png"，上传非 PNG 图片会被服务端当 PNG 处理；
// 如需其它类型用 asyncUpload 走原生 AF.upload(...).serializingDecodable（参考项目 UUpload.asyncUpload）
App.uServer
    .upload(api: Upload.Api.image(parameter: ["type": "news"]),
            data: imageData, name: "file", type: ImageResult.self)
    .uSubscribe(onSuccess: { result in
        print("上传成功：\(result.url)")
    }, onFailure: { error in
        UHUD.showError(error, inView: view)
    })
    .disposed(by: disposeBag)
```

### 11.4 主动失效缓存

```swift
// 发布成功后，失效列表缓存
News.Server.publish(...) { _ in
    App.uServer.removeCache(for: News.Api.newsList(index: 1, items: 20))
    self.navigationController?.popViewController(animated: true)
}
```

## 12. 注意事项

| 事项 | 说明 |
|------|------|
| 证书锁定 | 默认未配置，金融/敏感项目应在 `Session` 注入 `ServerTrustManager` |
| 签名算法 | 项目特定，按后端接口规范实现，封装在 `RequestAdapter` |
| `upload` mimeType 硬编码 | 框架版 `upload` 硬编码 `mimeType: "image/png"`，非 PNG 图片会被当 PNG；需其它类型用 `asyncUpload` 走原生 `AF.upload` |
| SPM 类不自动缓存 | 缓存基于主程序，SPM 框架内数据需注意缓存路径 |
