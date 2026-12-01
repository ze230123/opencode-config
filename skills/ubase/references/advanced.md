# UBase 嵌套滚动与复合控件

> 验证于 UBase 0.8.9（master 42b739c）。API 签名以源码为准。

嵌套滚动、选择器、分页容器、弹层转场、轮播、文本展开、日期与格式化工具、Web 控制器，全部在本册。

## 1. 嵌套滚动（Nestedable / NestedView / NestedScrollManager）

**`Nestedable` 协议要点**：`UIView` / `UIViewController` 的公共成员（`contentView`、`contentSize`、`isScroll`、`contentInset`、`isHidden`、`frame`）有默认实现，但 **`contentOffset` 与 `superNestedView` 必须自行提供**：

```swift
public protocol Nestedable: AnyObject {
    var contentView: UIView { get }
    var intrinsicContentSize: CGSize { get }
    var isHidden: Bool { get set }
    var frame: CGRect { get set }
    var isScroll: Bool { get }
    var contentSize: CGSize { get }
    var contentOffset: CGPoint { get set }
    var contentInset: UIEdgeInsets { get }
    /// 必须使用 weak 修饰
    var superNestedView: NestedView? { get set }
}
```

README 已验证的最小示例：

```swift
final class HeaderView: UIView, Nestedable {
    var contentOffset: CGPoint = .zero
    weak var superNestedView: NestedView?
}
```

**`NestedView` 组装**（final class，`UIScrollView` 子类，垂直排列多个 `Nestedable`）：

```swift
let nestedView = NestedView()
nestedView.addArrangedSubview(HeaderView())      // 添加并建立关联
nestedView.removeArrangedView(obj)              // 移除并重新布局
nestedView.removeAllArrangedViews()
nestedView.containSubView(obj)                   // 是否已包含
nestedView.scrollToView(obj, animated: true, offset: 0)   // 滚动到指定子视图
nestedView.reload()                              // 触发重新布局
```

**`NestedScrollManager` 全公开 API**（顶部有头视图的嵌套滚动管理）：

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public var betweenHeight: CGFloat = 0    // 头视图与子视图之间预留间距
public init(mainScrollView: ScrollView, headerView: UIView, ignoreGestureViews: [UIScrollView?])
public func scrollsToTop()                       // 主视图可滚动、子视图固定、归零
public func setChildScrollable()                 // 切换为子视图可滚动、主视图固定
public func append(_ ignoreGestureView: UIScrollView?)   // 追加手势放行视图
public func willDisplayChildScrollView(_ scrollView: UIScrollView?)
public func didDisplayChildScrollView(_ scrollView: UIScrollView?)
```

**`BaseNestedViewController` 范式**：继承后 `@IBOutlet nestedView: NestedView!` 连线，实现 `request(action:)`（与列表页同构，见 `references/controllers.md` §2）；下拉 / 上拉刷新用 `addRefreshHeader()` / `addRefreshFooter()`（该基类有自己的 `Refreshable` 扩展）。⚠️ 注意：该基类的 `request(action:)` 是 `open` 空实现、**无 fatalError 兜底**，子类忘写会静默空转（列表不加载、无提示），必须自行实现才有加载行为。

其他类型：`NestedChildScrolable` 协议（提供 `childScrollView: UIScrollView?`）、`NestedEmptyView`（嵌套容器专用空视图占位）。框架内先例：`UMenuView` / `USearchBarView` 自身就遵守 `Nestedable`。

## 2. 选择器（Selecter）

数据模型（`Selecter` 命名空间）：

```swift
// 选项模型：value + dataType 相同视为同一项（name 不参与比较）
public struct Item: Codable, Hashable {
    public let name: String                 // 显示名称
    public var value: String                // 真实数据
    public var dataType: DataType = .none   // 数据类型，用于区分
    public var isKeyword: Bool = false
    public var isExcluded: Bool = false
    public init(name: String,
                value: String,
                dataType: DataType = .none,
                isKeyword: Bool = false,
                isExcluded: Bool = false)
}

// 数据类型：RawRepresentable，可按需扩展（DataType(rawValue: "province")）
public struct DataType: RawRepresentable, Codable, Hashable {
    public var rawValue: String
    public init(rawValue: String)
    public static let none = DataType(rawValue: "")
}

// 回调类型
public typealias SingleCompletion = (Selecter.Item) -> Void
public typealias Complation = ([Selecter.Item]) -> Void
```

现成 Section（`SelecterSectionType`：`init(_ title: String?, _ initializer: (Self) -> Void)`）：

| Section | 用途 | 关键成员 |
|---------|------|---------|
| `SelecterSingleSection` | 单选分组 | `value: [Selecter.Item]`（数据源）、`selectValue`（回显选中）、`didSelectItem: ((IndexPath, Selecter.Item) -> Void)?`、`currentValue`（无选中默认第一项） |
| `SelecterMultipleSection` | 多选分组 | `currentValue: [Selecter.Item]`、`isSelectFirstItemCancel: Bool = false`（首项互斥）、`maxSelectItem: Int = -1` |

```swift
let section = SelecterMultipleSection("省份") { section in
    section.value = items
    section.selectValue = selectedItems
}
```

定制入口（继承换 cell / 换数据模型）：`SelecterSingleSectionViewController<Cell, Element>` / `SelecterMultipleSectionViewController<Cell, Element>`（约束 `Cell: CellConfigurable, Element: Equatable, Cell.T == Element`）；菜单容器基类 `SelecterBaseMenuViewController: BaseNestedViewController`（含重置按钮 `isHiddenReset`）。

## 3. 分页容器（PageViewController）

```swift
public final class PageViewController: UICollectionViewController {
    public weak var delegate: Delegate?
    public var currentIndex: Int            // 赋值自动 clamp 到合法范围
    public var currentController: UIViewController
    public var dataSource: [UIViewController] = []
    public func reload()
    public func scrollTo(page: Int)
}

public protocol Delegate: AnyObject {
    func pageView(_ pageView: PageViewController, didDisplay controller: UIViewController, at index: Int)
    func pageView(_ pageView: PageViewController, willDisplay controller: UIViewController, at index: Int)
}
```

基类封装：`BasePageViewController`（`@IBOutlet segment: UBaseSegment!` + `pageController` + `isDisableInteractivePopOfNotFirstPage`，默认翻页时禁用第一页的侧滑返回）、`BaseHeaderPageViewController`（再带 `@IBOutlet scrollView` / `headerView`，懒加载 `nestedManager: NestedScrollManager`）。

## 4. 弹层与转场

**`Transitioner`**（present 转场代理）：

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public init(style: Style, canTapDismiss: Bool = true, closeBlock: (() -> Void)? = { })

public enum Style {
    case alert   // 居中弹窗
    case sheet   // 底部弹出
    case push    // 从右侧推入
}
```

```swift
let transitioner = Transitioner(style: .sheet)
let vc = FilterViewController()
vc.modalPresentationStyle = .custom
vc.transitioningDelegate = transitioner
present(vc, animated: true)
```

**Popover 系**：

| 类 | 说明 |
|----|------|
| `BasePopoverController` | 弹出基类，`sourceView` / `sourceRect` 锚定 |
| `BaseListPopoverController<Cell, Element>` | 泛型列表弹出，`init(items:selected:toStringHander:cellConfigure:complation:)` |
| `ListPopoverController<Element>` / `PopoverController` | 字符串列表现成封装 |

**`AlertViewController`**（自定义弹窗）：`init(title: String?, message: String?, theme: Theme = .default, dismissComplation: (() -> Void)? = nil)`，`addAction(_ action: AlertAction)`；`AlertAction(title:style:handler:)`。

## 5. 轮播（BannerCycleView）

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public var downloader: BannerCycleImageDownloader?   // var：xib 场景构造后赋值
public var timeInterval: TimeInterval = 3
public var isAutoScroll: Bool = true
public var ishiddenPageControl = false
public var tagLabel: String?

public init(downloader: BannerCycleImageDownloader, frame: CGRect = .zero)
public func setUrls(_ urls: [String])
public func reload()
public func reset()
public func start()
public func stop()

public protocol BannerCycleImageDownloader {
    func setImage(_ url: String, at imageView: UIImageView)
}
```

```swift
// 代码创建
let banner = BannerCycleView(downloader: YourBannerDownloader())
// xib 创建：构造后赋值 downloader（这是既定契约，勿建议改成构造注入——消费方 xib 依赖此用法）
@IBOutlet var banner: BannerCycleView!
banner.downloader = YourBannerDownloader()
banner.setUrls(urls)
banner.reload()
```

delegate 回调（`didScrollTo` 有默认空实现，可不实现）：`bannerView(_:didSelectBannerAt index: Int)`、`bannerView(_:didScrollTo index: Int)`，index 均为真实数据下标（不含首尾占位页）。

## 6. 文本展开（ReadMoreTextView）

`UITextView` 子类：`maximumNumberOfLines: Int`（0 不限）、`shouldTrim: Bool`、`readMoreText` / `readLessText`（及 attributed 版本）、`readMoreTextPadding` / `readLessTextPadding`、`onSizeChange: (ReadMoreTextView) -> Void`、`setNeedsUpdateTrim()`。

## 7. 日期工具（UDate）

`public struct UDate`，全部静态方法；**时区取 `UBase.timeZone`（`dateFormatter` 静态共享实例，修改时区需重启进程）**：

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
// 基础转换
public static func string(from str: String?, format: String = "yyyy-MM-dd HH:mm") -> String
public static func string(format: String, date: Date) -> String
public static func date(dateString: String, format: String) -> Date?
public static func date(from str: String?) -> Date?   // 依次尝试 4 种常见格式解析

// 相对/间隔格式化
public static func formatArticle(str: String?) -> String   // 刚刚 / N分钟前 / N小时前 / N天前 / N月前 / yyyy-MM-dd
public static func formatLiveTime(str: String?) -> String   // 今天 HH:mm / 昨天 HH:mm / 明天 HH:mm / MM-dd HH:mm / yyyy-MM-dd HH:mm
public static func formatInterval(date: Date, toDate: Date = Date()) -> String
public static func formatDuration(_ interval: Int) -> String            // 00:03:12 或 03:12
public static func formatDurationWithMinute(_ interval: Int) -> String  // 03分12秒 / 01时02分03秒
public static func daysBetweenDate(toDate: Date) -> Int

// ⚠️ 解析失败返回 100（不是 0 / nil）；0 分钟按 1 返回
public static func diffMinutes(from start: String, to end: String) -> Int
```

`UFormatter`（数字格式化，全静态）：`distance(_ value: Double) -> String`（m/km）、`percentage(_ value: Double) -> String`、`unitFormat(_ value: Double, suffix: String)`、`separatorFormat(_ value: NSNumber) -> String`（千分位）、`price(_ value: Double) -> String?`、`countFormat(_ value: Int) -> String`。

## 8. Web 控制器（BaseWebViewController）

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public let webView: WKWebView        // lazy
public let progressView: UIProgressView
public init(title: String = "", url: String)    // 直接加载 URL
public init(title: String = "", path: String)   // 加载本地 HTML 路径
open func loadRequest(value: String)
```

JS 消息分发：`JavaScript` 类聚合 `Handler`（`name` + `run(_ sender: WKScriptMessage)`），`ScriptHandler(name:handler:)` 单条注册。
