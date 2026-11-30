# UBase 接入与初始化

> 验证于 UBase 0.8.9（master 42b739c）。API 签名以源码为准。

新 App 接入 UBase、启动初始化、HUD / 空视图 / 时区 / 屏幕适配 / xib 约定 / 资源避坑，全部在本册。

## 1. SPM 集成

在 `Package.swift` 中添加依赖（版本必须三位 semver，`from: "0.8"` 会导致清单求值失败）：

```swift
.package(url: "http://gitlab.youzy.cn/ios-framework/UBase.git", from: "0.8.9")
```

target 中引入：

```swift
.target(
    name: "YourApp",
    dependencies: ["UBase"]
)
```

平台要求：iOS 13.0+，Swift 5.8。

UBase 自带依赖（引入时一并拉取，无需手动声明）：

| 依赖 | 版本要求 | 来源 | 说明 |
|------|---------|------|------|
| Eureka | `upToNextMajor 5.3.4` | github.com/xmartlabs/Eureka | 表单库（`BaseFromViewController` 继承它） |
| Refresh | `upToNextMajor 1.1.12` | **gitee.com/egiosa/refresh**（非 GitHub） | 下拉刷新，提供 `rf` 扩展 |
| RxSwift | `upToNextMajor 6.7.0` | github.com/ReactiveX/RxSwift | 响应式（`disposeBag`） |
| MBProgressHUD | `upToNextMajor 1.2.0` | github.com/jdg/MBProgressHUD | `UHUD` 的底层实现 |
| lottie-spm | `exact 4.6.1` | github.com/airbnb/lottie-spm | 动画，精确锁版本 |
| RTRootNavigationController | `exact 0.8.6` | github.com/ze230123/RTRootNavigationController（自定义 fork） | 全屏返回手势与自定义返回按钮 |

> lottie 与 RTRootNavigationController 用 `exact:` 锁版本，升级需同步改 UBase 的 `Package.swift`。Refresh 来自 gitee，网络受限环境可能拉取失败。

## 2. 初始化契约（必须）

App 启动时调用一次模块级函数 `UBase.initialize`，**必须早于任何列表控件创建**：

```swift
public func initialize(
    downloader: RemoteImageDownloader,
    emptyAppearance: ListEmptyAppearance?,
    customBackItemImage: UIImage?
)
```

```swift
import UBase

// AppDelegate / SceneDelegate 启动阶段
UBase.initialize(
    downloader: YourImageDownloader(),        // 实现 RemoteImageDownloader
    emptyAppearance: appearance,               // 可为 nil，nil 时不展示空数据视图
    customBackItemImage: UIImage(named: "nav_back")
)
```

**为什么必须早于列表控件创建**：`TableView` / `CollectionView` 在 init 时读取全局 `emptyAppearance` 的快照（`public var emptyAppearance: ListEmptyAppearance? = UBase.emptyAppearance`），晚创建的列表拿不到配置，空数据视图不生效。

`RemoteImageDownloader` 协议（消费方注入具体实现，如 SDWebImage 适配层）：

```swift
public protocol RemoteImageDownloader {
    /// 加载远程图片到指定 imageView
    func setImage(_ url: String, at imageView: UIImageView)
}
```

## 3. UHUD 三视图类型（必须赋值）

`UHUD` 的三个视图类型是 `public static var ... .Type!`，不赋值时展示会命中 assert 崩溃：

```swift
UHUD.loadViewType = LoadingView.self     // 实现 LoadAnimateable
UHUD.errorViewType = ErrorView.self      // 实现 ErrorViewType
UHUD.emptyViewType = ListEmptyView.self  // 实现 ListViewDataEmptyType
```

源码 assert 原文（三条，位于 `Views/HUD.swift`）：

- `assert(loadViewType != nil, "请对 UHUD.loadViewType 赋值")`
- `assert(errorViewType != nil, "请对 UHUD.errorViewType 赋值")`
- `assert(emptyViewType != nil, "请对 UHUD.emptyViewType 赋值")`

三个协议的最小实现：

```swift
// 加载动画：LoadAnimateable
final class LoadingView: UIView, LoadAnimateable {
    var isLoading: Bool = false
    func start() { isLoading = true }
    func stop() { isLoading = false }
}

// 错误视图：ErrorViewType
final class ErrorView: UIView, ErrorViewType {
    func showError(_ error: Error, handler: @escaping () -> Void) {
        // 展示错误信息；点击重试时调用 handler()
    }
}

// 空数据视图：ListViewDataEmptyType
final class ListEmptyView: UIView, ListViewDataEmptyType {
    required init?(appearance: ListEmptyAppearance?) { ... }
    func update(appearance: ListEmptyAppearance?) { ... }
}
```

协议签名：

```swift
public protocol LoadAnimateable: UIView {
    var isLoading: Bool { get }
    func start()
    func stop()
}

public protocol ErrorViewType: UIView {
    func showError(_ error: Error, handler: @escaping () -> Void)
}

public protocol ListViewDataEmptyType: UIView {
    init?(appearance: ListEmptyAppearance?)
    func update(appearance: ListEmptyAppearance?)
}
```

## 4. 空数据视图外观

`ListEmptyAppearance` 全字段（struct，`init()` 全默认值）：

| 字段 | 类型 | 说明 |
|------|------|------|
| `text` | `String?` | 主提示文字，nil 不显示 |
| `detailText` | `String?` | 详细描述文字，nil 不显示 |
| `image` | `UIImage?` | 提示图标，nil 不显示 |
| `buttonEvent` | `(() -> Event?)?` | 按钮事件响应闭包，nil 不展示按钮 |
| `emptyViewType` | `ListViewDataEmptyType.Type?` | 空视图类型，nil 用框架默认 |

```swift
var appearance = ListEmptyAppearance()
appearance.text = "暂无相关结果"
appearance.detailText = "换个关键词试试"
appearance.image = UIImage(named: "icon_list_empty")
appearance.emptyViewType = ListEmptyView.self
appearance.buttonEvent = {
    ListEmptyAppearance.Event(title: "重新加载", target: self, action: #selector(reload))
}
```

`Event` 结构体字段：`title: String?` / `image: UIImage?` / `target: Any?` / `action: Selector`；构造器 `init(title: String?, target: Any?, action: Selector)`（不接收 image 参数，需要图标时构造后给 `image` 赋值）。

## 5. 时区

```swift
// 全局时区，默认 .current；供 UDate 内日期格式化使用
UBase.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current
```

**修改后需重启进程才生效**：`UDate.dateFormatter` 是静态共享实例，首次使用时绑定 `UBase.timeZone`，之后改 `timeZone` 不会影响已创建的 formatter。生产环境在启动阶段设置一次即可。

## 6. 屏幕适配

```swift
// 顶层函数，按 375 基准宽度适配
public func scaleW(_ value: CGFloat) -> CGFloat

let width = scaleW(100)
let height = Screen.height(for: 200, ratioWidth: 375, ratioHeight: 200)
```

`Screen` 结构体全成员：

| 成员 | 类型 | 说明 |
|------|------|------|
| `width` / `height` | `CGFloat` | 屏幕宽 / 高 |
| `status` | `CGFloat` | 状态栏高度 |
| `navBar` | `CGFloat` | 状态栏 + 44 |
| `scale` | `CGFloat` | 屏幕缩放比例 |
| `safeBottom` | `CGFloat` | 底部安全距离 |
| `isIphone5s` | `Bool` | 宽度是否 320 |
| `resolution` | `String` | 分辨率（如 `750x1334`） |
| `scale(_:)` | `(CGFloat) -> CGFloat` | 按 375 基准适配（与 `scaleW` 同口径） |
| `height(for:ratioWidth:ratioHeight:)` | `(CGFloat, CGFloat, CGFloat) -> CGFloat` | 按宽高比算高度，`ratioWidth` 为 0 返回 0 |

## 7. xib 约定

xib 中拖入的列表控件必须把 **Custom Class 改成框架子类**，否则空数据视图与刷新能力不生效：

| 系统控件 | 改为 |
|----------|------|
| `UITableView` | `TableView` |
| `UICollectionView` | `CollectionView` |
| `UIScrollView` | `ScrollView`（需要嵌套滚动放行时） |

基类控制器的列表属性是 `@IBOutlet`（如 `BaseTableViewController.tableView`），xib 必须连线；不连线时基类会在 `viewDidLoad` 里按 `view.bounds` 代码创建。

## 8. 资源避坑（internal API 禁用）

以下 UBase 内部资源 API 是 **internal，消费方代码不可见，禁止使用**（写了直接编译不过）：

- 构造器：`UIColor(value:)` / `UIImage(value:)`（内部用 `in: .module` 绑定框架自己的 bundle）
- 颜色常量：`UIColor.cE9302D` / `c333333` / `c212121` / `cF2F2F2` / `cF7F7F7` / `c666666`
- 图片常量：`UIImage.baseSearchIcon` / `baseSelecterButtonSelect` / `baseSelecterButtonSelected` / `baseSelecterCellSelectedIcon` / `baseDownArrowIcon`

消费方替代方案：

```swift
// 十六进制取色（公开扩展，# 可选）
let color = UIColor(hex: 0xE9302D)
let color2 = UIColor(hex: "#E9302D")

// 图片用自己 App 的 asset catalog
let image = UIImage(named: "your_icon")
```

框架资源位于 `Sources/UBase/Media.xcassets`，仅供框架内部使用；也**禁止裸用** `UIImage(named:)` 指望取到框架资源（跨 bundle 取不到）。
