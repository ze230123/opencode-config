# 网络层：ApiType 与请求定义

## 1. 门面（Server）

对外只暴露一个 `Server` 结构体，全局唯一实例，构造时注入依赖：

```swift
public struct Server {
    public typealias CatchError = ((NTError) throws -> Void)

    public init(validator: RequestVerifiable,
                interceptor: RequestInterceptor?,
                logger: EventMonitor = Logger(),
                catchError: CatchError? = nil)
}
```

> `interceptor` / `logger` 是 `init` 参数，注入 `Session(interceptor:logger:)`，**不是** `Server` 存储属性。`cache` 是唯一对外 `public let`，其余 `private`。

| 方法 | 签名 | 用途 |
|------|------|------|
| 请求 | `func request<T: Codable>(api: ApiType, type: T.Type) -> Observable<T>` | 标准数据请求 |
| 上传解析模型 | `func upload<T: Codable>(api: ApiType, data: Data, name: String, type: T.Type = T.self) -> Observable<T>` | 文件/图片上传并解析 |
| 上传取 URL | `func upload(api: ApiType) -> Observable<String>` | 只返回资源 URL |
| 删缓存 | `func removeCache(for api: ApiType)` | 主动失效 |

## 2. 协议定义

```swift
public protocol ApiType: URLRequestConvertible {
    var baseURL: URL { get }
    var path: String { get }
    var method: HTTPMethod { get }
    var headers: HTTPHeaders? { get }
    var task: UTask { get }
    var configuration: CacheConfiguration { get }
}
```

`asURLRequest()` 由协议默认实现统一拼接 `baseURL.appendingPathComponent(path)`、设置 `method/headers`、调用 `task.encodeParamters(into:)`，业务无需重复实现。

## 3. UTask

```swift
public enum UTask {
    case requestPlan
    case requestParameters(parameters: Encodable, encoder: ParameterEncoder)
    case requestData(Data)
}
```

参数需 `Encodable`，框架内部用 `AnyEncodable` 擦除类型后交给 Alamofire 编码。业务侧传 `Encodable` 结构体或字典字面量（如 `["index": index, "items": items]`）即可。

| 任务 | 编码器 | 适用 |
|------|--------|------|
| 无参 | — | GET 查询配置、POST 无 body |
| JSON body | `JSONParameterEncoder.default` | POST/PUT 提交 JSON |
| Query 参数 | `URLEncodedFormParameterEncoder.queryString` | GET 查询、表单上传 |
| 原始 Data | — | 二进制 body |

## 4. 完整接口声明

```swift
extension News {
    enum Api: ApiType {
        case list(index: Int, items: Int)
        case detail(id: String)
        case publish

        var baseURL: URL { Host.base }
        var headers: HTTPHeaders? { nil }
        var configuration: CacheConfiguration {
            .init(strategy: .noCache, expiry: .never, module: "news")
        }

        var path: String {
            switch self {
            case .list:    return "/news/list"
            case .detail:  return "/news/detail"
            case .publish: return "/news/publish"
            }
        }

        var method: HTTPMethod {
            switch self {
            case .list, .detail: return .get
            case .publish:       return .post
            }
        }

        var task: UTask {
            switch self {
            case .list(let index, let items):
                return .requestParameters(parameters: ["index": index, "items": items],
                                          encoder: URLEncodedFormParameterEncoder.queryString)
            case .detail(let id):
                return .requestParameters(parameters: ["id": id],
                                          encoder: URLEncodedFormParameterEncoder.queryString)
            case .publish:
                return .requestPlan
            }
        }
    }
}
```

## 5. 接口定义规范

| 规则 | 说明 |
|------|------|
| 一个接口一个 `case` | 参数用关联值，禁止全局可变参数 |
| `path` 集中 `switch` | 全小写，多词驼峰 `/news/detail` |
| `method` 与 `task` 配对 | GET 用 query encoder，POST 用 JSON encoder |
| 业务专属 header 才写 `headers` | 公共 header 由拦截器注入 |
| 每个接口显式 `configuration` | 不依赖全局默认策略 |
| `baseURL` 从 `Host` 取 | 禁止散落字符串 |
| 调用 case 全限定 | 参数是 `any ApiType`，必须 `News.Api.list(...)` |

## 6. typealias

```swift
// 项目侧 UServer+Extension.swift
typealias ApiType = UServer.ApiType
typealias UTask = UServer.UTask
typealias UObserver = UServer.Observer
typealias UObserverHandler = UServer.ObserverHandler
typealias NTError = UServer.NTError
typealias DisposeBag = UServer.DisposeBag
typealias Observable = UServer.Observable
```

> 框架已 re-export `DisposeBag` / `Observable` / `Session` / `HTTPMethod` / `HTTPHeaders` / 编码器 / `RequestInterceptor`，业务层可直接用短名。缺少 `ApiType` 短名会导致接口声明无法解析。
