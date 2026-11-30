# 网络层：订阅方式与完整示例

## 1. 两种订阅方式

### 方式 A：闭包式（一次性请求，最常用）

```swift
App.uServer
    .request(api: News.Api.detail(id: id), type: NewsDetail.self)
    .uSubscribe(onSuccess: { detail in
        self.updateUI(with: detail)
    }, onFailure: { error in
        UHUD.showError(error, inView: self.view)
    })
    .disposed(by: disposeBag)
```

### 方式 B：协议式（列表 / 分页 / 多请求复用）

```swift
public protocol ObserverHandler where Self: NSObject {
    associatedtype Element
    func onSuccess(_ item: Element)
    func onFailure(_ error: NTError)
}
```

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

模块 Server：

```swift
extension News {
    struct Server {
        static func newsList(index: Int, items: Int, disposeBag: DisposeBag,
                             observer: Observer<List<NewsItem>>) {
            App.uServer
                .request(api: Api.list(index: index, items: items), type: List<NewsItem>.self)
                .subscribe(observer)
                .disposed(by: disposeBag)
        }
    }
}
```

## 2. Rx 组合

| 操作 | 场景 | 示例 |
|------|------|------|
| `Observable.zip` | 多接口并发，全部成功才回调 | 配置类聚合 |
| `.catchAndReturn` | 失败降级到缓存/默认值 | 兜底本地缓存 |
| `.retry(when:)` | 自定义重试节奏 | 弱网重试 |
| `.flatMap` | 串接多请求 | 登录后拉用户信息 |
| `ifEmpty(switchTo:)` | 缓存为空切请求 | `firstCache` 内部 |

```swift
let version = App.uServer.request(api: .version, type: ConfigResult.self)
let tabbar = App.uServer.request(api: .tabbar, type: ConfigResult.self)
    .catchAndReturn(ConfigResult(cache: App.Cache.tabbar))

Observable.zip(version, tabbar)
    .map { Config(version: $0, tabbar: $1) }
    .uSubscribe(onSuccess: onSuccess, onFailure: onFailure)
    .disposed(by: disposeBag)
```

## 3. Server 方法模板

```swift
extension News {
    struct Server {
        // 闭包式
        static func newsDetail(id: String, disposeBag: DisposeBag,
                               onSuccess: @escaping (NewsDetail) -> Void,
                               onFailure: @escaping (NTError) -> Void) {
            App.uServer
                .request(api: Api.detail(id: id), type: NewsDetail.self)
                .uSubscribe(onSuccess: onSuccess, onFailure: onFailure)
                .disposed(by: disposeBag)
        }

        // Observer 式
        static func newsList(index: Int, items: Int, disposeBag: DisposeBag,
                             observer: Observer<List<NewsItem>>) {
            App.uServer
                .request(api: Api.list(index: index, items: items), type: List<NewsItem>.self)
                .subscribe(observer)
                .disposed(by: disposeBag)
        }

        // 返回 Observable（供链式组合）
        static func newsListObservable(index: Int, items: Int) -> Observable<List<NewsItem>> {
            App.uServer.request(api: Api.list(index: index, items: items),
                                type: List<NewsItem>.self)
        }
    }
}
```

## 4. 新增 POST（无响应）

```swift
extension News {
    enum Api: ApiType {
        case publish(title: String, content: String)

        var baseURL: URL { Host.base }
        var headers: HTTPHeaders? { nil }
        var path: String { "/news/publish" }
        var method: HTTPMethod { .post }
        var task: UTask {
            .requestParameters(parameters: ["title": title, "content": content],
                               encoder: JSONParameterEncoder.default)
        }
        var configuration: CacheConfiguration {
            .init(strategy: .noCache, expiry: .never, module: "news")
        }
    }
}
```

```swift
News.Server.publish(title: "标题", content: "正文", disposeBag: disposeBag,
                    onSuccess: { _ in UHUD.showSuccess("发布成功") },
                    onFailure: { error in UHUD.showError(error, inView: view) })
```

Server 内部：

<!-- snippet: skip （片段：位于 struct Server 内） -->
```swift
static func publish(title: String, content: String, disposeBag: DisposeBag,
                    onSuccess: @escaping (VoidResult) -> Void,
                    onFailure: @escaping (NTError) -> Void) {
    App.uServer
        .request(api: Api.publish(title: title, content: content), type: VoidResult.self)
        .uSubscribe(onSuccess: onSuccess, onFailure: onFailure)
        .disposed(by: disposeBag)
}
```

## 5. 图片上传

```swift
extension Upload {
    enum Api: ApiType {
        case image(parameter: [String: String])

        var baseURL: URL { Host.upload }
        var headers: HTTPHeaders? { nil }
        var path: String { "/upload/image" }
        var method: HTTPMethod { .post }
        var task: UTask {
            .requestParameters(parameters: parameter,
                               encoder: URLEncodedFormParameterEncoder.queryString)
        }
        var configuration: CacheConfiguration {
            .init(strategy: .noCache, expiry: .never, module: "upload")
        }
    }
}
```

> 框架 `upload` 硬编码 `mimeType: "image/png"`；需要其它类型时用 `asyncUpload` 走原生 `AF.upload(...).serializingDecodable`。

```swift
App.uServer
    .upload(api: Upload.Api.image(parameter: ["type": "news"]),
            data: imageData, name: "file", type: ImageResult.self)
    .uSubscribe(onSuccess: { result in
        logger.info("上传成功：\(result.url, privacy: .public)")
    }, onFailure: { error in
        UHUD.showError(error, inView: view)
    })
    .disposed(by: disposeBag)
```

## 6. 发布后失效缓存

```swift
News.Server.publish(...) { _ in
    App.uServer.removeCache(for: News.Api.list(index: 1, items: 20))
    navigationController?.popViewController(animated: true)
}
```
