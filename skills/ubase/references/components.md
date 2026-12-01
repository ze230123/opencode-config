# UBase HUD 与 UI 组件

> 验证于 UBase 0.8.9（master 42b739c）。API 签名以源码为准。

HUD 全 API、Segment / 导航 / 搜索 / 标签 / 按钮系 / 布局组件，以及低频组件速查表，全部在本册。

## 1. HUD 全 API（7 个 static 方法）

`public struct UHUD`，全部静态调用。三个视图类型（`loadViewType` / `errorViewType` / `emptyViewType`）的赋值前置检查见 `references/setup.md` §3。

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
// 1. 错误提示（ErrorViewType 展示 + 重试）
public static func showError(_ error: Error, inView: UIView?, handler: ErrorHandler?)
// 2. 加载中（LoadAnimateable 展示）
public static func showLoading(in view: UIView?, style: Style = .full, topPadding: CGFloat = 0, animate: Bool = true)
// 3. 空数据（ListViewDataEmptyType 展示）
public static func showEmpty(title: String, message: String, inView: UIView?, backgroundColor: UIColor = .white)
// 4. 隐藏指定视图上的 HUD
public static func hide(for view: UIView?, animated: Bool = true)
// 5. 全屏文字消息（自动取 keyWindow）
public static func show(
    _ message: String,
    animated: Bool = true,
    delay: TimeInterval = 3,
    completion: Completion? = nil)
// 6. 在指定视图上展示文字消息
public static func showMessage(
    _ text: String,
    to view: UIView?,                     // ⚠️ 无默认值，必传
    animated: Bool = true,
    position: Position = .center,
    delay: TimeInterval = 2,
    completion: Completion? = nil)
// 7. 左对齐提示文字
public static func showTips(_ text: String, to view: UIView, delay: TimeInterval = 3)
//                                           // ⚠️ view 是非 Optional，必须传非 nil
```

枚举：`Style.full`（全屏）/ `.medium`（中等大小）；`Position.top` / `.center` / `.bottom`。`typealias Completion = () -> Void`。

常用组合：

```swift
UHUD.showLoading(in: view)
UHUD.showMessage("保存成功", to: view)   // to 无默认值，漏传编译不过
UHUD.showError(error, inView: view, handler: self)
UHUD.hide(for: view)
```

## 2. Segment 系（分段控件）

| 类 | 定位 | 说明 |
|----|------|------|
| `UBaseSegment` | 基类（open UIControl） | 定义分段操作接口 |
| `USegment` | 等宽 / 自适应分段控件 | 常规分段选择 |
| `UScrollSegment` | 可横向滚动分段控件 | 分段多时用 |

```swift
// UBaseSegment 公开接口
@IBInspectable open var selectedIndex: Int = 0
public var canSelected: ((Int) -> Bool)?
open func prepare() {}
open func setItems(_ titles: [String])
open func insertSegment(_ title: String, at segment: Int)
open func remove(at segment: Int)
open func setTitle(_ title: String?, forSegmentAt segment: Int)
open func setImage(_ image: UIImage?, forSegmentAt segment: Int)
open func setDotShow(_ isShow: Bool, forSegmentAt segment: Int)
open func isShowDot(at segment: Int) -> Bool
open func setEnabled(_ isEnabled: Bool, forSegmentAt segment: Int)
```

`USegment` 额外成员：`distribution`（`.fill` 按内容自适应 / `.equally` 等宽均分）、`numberOfSegments`、`repeatClickHandler: ((Int) -> Void)?`（重复点击回调）、`removeAllSegments()`、`setTextAttributes(_:for:)`。

`UScrollSegment` 额外成员：`scrollView`、`contentInset`、`currentButton`。

## 3. 导航与搜索

**UNavigationBar**（导航栏工具类）：

```swift
// 全局默认配置（iOS 13 起同时设置 scrollEdgeAppearance 与 standardAppearance）
UNavigationBar.defaultConfigure(backgroundColor: UIColor.white, tintColor: .black, shadowColor: .lightGray)

// UIViewController 扩展：当前导航栏设置工具
public var uNavigationBar: UNavigationBar
self.uNavigationBar.alpha = 1
self.uNavigationBar.backgroundColor = .white
self.uNavigationBar.titleColor = .black
self.uNavigationBar.titleFont = .systemFont(ofSize: 16)
self.uNavigationBar.tintColor = .black
self.uNavigationBar.shadowColor = .darkGray
self.uNavigationBar.isHidden = false
```

**USearchBarView**（搜索框，`NibLoadable` + `Nestedable`）：

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public init(height: CGFloat)
public func configure(placeholder: String?, color: UIColor? = nil)
public func addTarget(_ target: Any?, action: Selector)
@IBOutlet public weak var textField: UITextField!
public weak var delegate: Delegate?

// 回调：键盘回车或点击清空按钮
public protocol Delegate: AnyObject {
    func searchView(_ searchView: USearchBarView, beginSearch text: String?)
}
```

**UMenuView**（顶部横向菜单条，`Nestedable`）：

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public func addButton(title: String,
                      dataType: DotMenuButton.DataType = .none,
                      target: Any?,
                      action: Selector)
public subscript(_ type: DotMenuButton.DataType) -> DotMenuButton?   // 按类型取回按钮
public var font: UIFont
```

## 4. 标签与指示

**TagListView**（流式标签，自动换行）：

```swift
public func showTags(_ tags: [String])   // 整批渲染
public func insertTag(_ tag: String, at index: Int)
public func append(_ tag: String)
public var isScrollEnabled: Bool
public var maxWidth: CGFloat?
public var isEmpty: Bool
public var didSelectTag: ((TagListView, Int) -> Void)?   // 闭包回调
public weak var delegate: TagListViewDelegate?

public protocol TagListViewDelegate: AnyObject {
    func tagListView(_ tagListView: TagListView, didSelectTagAt index: Int)
    func tagListView(_ tagListView: TagListView, didChanged height: CGFloat)  // 总高度变化
}
```

**PageIndicator**：翻页圆点指示器（`UIView` 子类）。

## 5. 按钮系（Button/ 10 个子类）

| 类 | 说明 |
|----|------|
| `UButton` | 按钮基类，支持 `maskedCorners`（指定圆角） |
| `CornerButton` | 圆角按钮（基类之一） |
| `BorderButton` | 圆角 + 描边（继承 CornerButton） |
| `ShadowButton` | 圆角 + 阴影（继承 CornerButton） |
| `GradientButton` | 渐变背景（继承 CornerButton） |
| `GradientShadowButton` | 渐变 + 阴影 |
| `EnabledButton` | 可用态样式按钮（open） |
| `StackButton` | 图文组合按钮（`style` 控制布局） |
| `TimerButton` | 倒计时按钮（验证码场景） |
| `DotMenuButton` | 带红点 / 角标的菜单按钮 |

`TimerButton` 常用接口：

```swift
public func startTiming(secounds: Int)   // 注意拼写是 secounds（框架原样，照抄）
public func cancelTiming()
public var isDisabledAtTiming: Bool = true
public var didEnd: (() -> Void)?
```

## 6. 布局

**WaterFallFlowLayout**（瀑布流布局）：

```swift
public var numberOfColumns: Int = 2
public weak var delegate: Delegate?
public func clear()

public protocol Delegate: AnyObject {
    func collectionView(
        _ collectionView: UICollectionView,
        heightForPhotoAtIndexPath indexPath: IndexPath,
        for itemWidth: CGFloat) -> CGFloat   // 按 item 宽度返回高度
}
```

**HTStackView**：`UIStackView` 子类，改写 `hitTest` 让堆叠子视图都能响应点击。

## 7. 列表控件（xib 关键）

| 类 | 关键成员 | 说明 |
|----|---------|------|
| `TableView` | `isShowTips` / `isUpdateTips` / `isShowTableHeaderViewForEmpty` / `isShowSectionHeaderViewForEmpty` / `isEmptyForSection`（均为 `@IBInspectable`）、`emptyAppearance`、`removeEmptyView()` | `reloadData()` 自动判空挂空视图 |
| `CollectionView` | `isShowTips` / `isEmptyForSection`、`emptyAppearance` | 同上 |
| `ScrollView` | `ignoreGestureViews: [UIView?]`、`isAllowOtherGestureRecognizer`（`@IBInspectable`） | 嵌套滚动手势放行 |

## 8. 低频组件速查表

| 组件 | 用途 | 源文件 |
|------|------|--------|
| `GradientView` | 渐变背景视图 | `Views/GradientView.swift` |
| `CornerView` | 圆角容器视图 | `Views/CornerView.swift` |
| `ShadowView` | 阴影容器视图 | `Views/ShadowView.swift` |
| `DottedLineBorder` | 虚线边框 | `Views/DottedLineBorder.swift` |
| `CornerImageView` | 圆角图片视图 | `Views/CornerImageView.swift` |
| `AccessoryView` | 附件视图（xib） | `Views/AccessoryView.swift` |
| `CircularProgressView` | 环形进度视图 | `Views/CircularProgressView.swift` |
| `BaseScrollExpandableView` | 可展开收起的滚动子视图 | `Views/BaseScrollExpandableView.swift` |
| `UTextView` / `TextField` | 文本视图 / 输入框 | `Views/Label/` |
| `CornerLabel` / `BorderLabel` | 圆角 / 描边标签 | `Views/Label/` |
| `TabBar` / `TabBarButton` | 自定义底部栏 | `Views/TabBar/` |
| `GradientButtonView` | 渐变按钮视图（xib） | `Views/GradientButtonView.swift` |
