---
name: ubase
description: "UBase iOS UI 基础框架库使用规范（消费方视角）。包含 SPM 集成、UBase.initialize 初始化契约、UHUD 三视图类型配置、控制器基类选型（BaseTableViewController 等 11 个）、列表数据源（UTableDataSource/UCollectionDataSource）、下拉刷新（Refreshable/RefreshAction）、嵌套滚动（Nestedable/NestedView）、UI 组件（Segment/TagListView/Selecter/Banner/LinkTextView 等）、公开扩展速查（UIColor(hex:)/UDate/Screen/scaleW）、资源与时区避坑。USE FOR: 集成 UBase、初始化配置、继承基类控制器、写列表页/分页刷新、嵌套滚动页、使用 UHUD、写富文本多锚点链接/展开收起文本（LinkTextView）、使用框架组件与公开扩展、排查空视图/刷新不生效问题。DO NOT USE FOR: 路由跳转（见 urouter）、网络层（见 network）、命名规范（见 naming-conventions）、日志规范（见 os-logger）、修改 UBase 框架本身的代码。"
license: MIT
metadata:
  author: youzy
  version: "1.2.1"
  scope: domain
---

# UBase iOS UI 基础框架库使用规范

UBase 是公司 iOS UI 基础框架库（SPM，iOS 13+），提供基类控制器、列表数据源、HUD、空视图、嵌套滚动、下拉刷新等能力。本 skill 面向**消费方 App**。集成版本与依赖以项目 `Package.swift` 为准。

## 1. 集成与初始化（最小模板）

```swift
// Package.swift（三位 semver 必填，"0.9" 会求值失败）
.package(url: "http://gitlab.youzy.cn/ios-framework/UBase.git", from: "0.9.0")

// AppDelegate 启动阶段（早于任何列表控件创建！）
import UBase

UBase.initialize(
    downloader: YourImageDownloader(),        // 实现 RemoteImageDownloader
    emptyAppearance: appearance,               // 可为 nil
    customBackItemImage: UIImage(named: "nav_back")
)
UHUD.loadViewType = LoadingView.self           // 实现 LoadAnimateable
UHUD.errorViewType = ErrorView.self            // 实现 ErrorViewType
UHUD.emptyViewType = ListEmptyView.self       // 实现 ListViewDataEmptyType
UBase.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current   // 可选
```

## 2. 必守规则

| # | 规则 | 原因 |
|---|------|------|
| 1 | `initialize` 启动调一次，且早于任何列表控件创建 | `TableView` init 时取 `emptyAppearance` 快照，晚创建空视图不生效 |
| 2 | `UHUD.loadViewType` / `errorViewType` / `emptyViewType` 必须赋值 | 不赋值展示即 assert 崩溃（源码三条「请对 UHUD.xxxViewType 赋值」） |
| 3 | 集成版本写三位 semver（`from: "0.9.0"`） | `from: "0.9"` 清单求值失败 |
| 4 | xib 列表控件 Custom Class 必须改框架子类（`TableView` / `CollectionView` / `ScrollView`） | 否则空视图与刷新不生效 |
| 5 | 列表页实现 `request(action:)`，不实现 `request()` | `request()` 被 final + fatalError |
| 6 | `UBase.timeZone` 修改后需重启进程 | `UDate.dateFormatter` 静态实例首次使用固化时区 |
| 7 | `UHUD.showMessage` 的 `to` 无默认值必传；`showTips` 的 `to` 非 Optional | 漏传 / 传 nil 直接编译不过 |
| 8 | 禁用 `UIColor(value:)` / `UIImage(value:)` / `UBase.cE9302D` 等 internal 资源 API | 消费方不可见，取色用 `UIColor(hex:)` |
| 9 | `UDate.diffMinutes(from:to:)` 解析失败返回 **100** | 不是 0 / nil，别当成功处理 |
| 10 | `BaseViewController` 子类不手动收 HUD | deinit 自动 `UHUD.hide(for: view)` |
| 11 | 需要横屏的 `BaseViewController` 子类覆写三个方向成员 | 基类默认竖屏锁定 |
| 12 | Refresh 依赖来自 gitee；lottie / RTRootNavigationController `exact` 锁版本 | 网络受限环境可能拉取失败，升级需改框架 Package.swift |

## 3. 控制器选型（11 基类精简版）

| 场景 | 用 |
|------|----|
| 普通页面地基 | `BaseViewController` |
| 列表页（TableView） | `BaseTableViewController` |
| 宫格 / 瀑布流页 | `BaseCollectionViewController` |
| 纯滚动布局页 | `BaseScrollViewController` |
| 头部 + 分段翻页嵌套滚动页 | `BaseNestedViewController` |
| 顶部分段 + 横向翻页 | `BasePageViewController` / `BaseHeaderPageViewController`（带吸顶头） |
| 表单页 | `BaseFromViewController`（Eureka） |
| TabBar 容器 | `BaseTabBarController` |
| 独立导航栈 + 全屏返回 | `BaseNavigationViewController` |
| 内嵌网页 | `BaseWebViewController` |

## 4. 列表页范式（可抄骨架）

```swift
final class NewsViewController: BaseTableViewController {
    private let dataSource = UTableDataSource<NewsCell, News>()

    override func viewDidLoad() {
        super.viewDidLoad()
        dataSource.registerCell(tableView: tableView)
        tableView.dataSource = dataSource
        addRefreshHeader()
        addRefreshFooter()
        request(action: .load)
    }

    override func request(action: RefreshAction) {
        NewsAPI.fetch(page: pageIndex) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let items):
                action == .load ? self.dataSource.setItems(items)
                                : self.dataSource.append(contentsOf: items)
                self.tableView.reloadData()
                self.tableView.rf.endRefresh(action: action, isNotData: items.isEmpty)
            case .failure(let error):
                self.tableView.rf.endRefresh(action: action, error: error)
            }
        }
    }
}
```

注意：`UTableDataSource` 整体替换用 `setItems(_:)`，`UCollectionDataSource` 用 `set(contentsOf:)`。

## 5. 核心组件速查

| 组件 | 一句话 |
|------|--------|
| `UHUD` | HUD：`showLoading(in:)` / `showMessage(_:to:)` / `showError(_:inView:handler:)` / `showEmpty` / `showTips` / `hide(for:)` |
| `UBaseSegment` / `USegment` / `UScrollSegment` | 分段控件（等宽 / 自适应 / 可滚动） |
| `UNavigationBar` | 导栏工具：`defaultConfigure(backgroundColor:tintColor:shadowColor:)`、`uNavigationBar` |
| `USearchBarView` | 搜索框（`init(height:)`、`Delegate.beginSearch` 回调） |
| `UMenuView` | 顶部横向菜单条（`addButton(title:dataType:target:action:)`） |
| `TagListView` | 流式标签（`showTags(_:)`、`didSelectTag` 闭包） |
| `Selecter` 系 | 筛选选择器（`SelecterSingleSection` 单选 / `SelecterMultipleSection` 多选） |
| `LinkTextView` | 只读富文本链接 label（TTTAttributedLabel 等价）：多锚点链接 + 截断「...全部」展开收起（行数/尾块/样式可配），详见 `references/advanced.md` |
| `NestedView` + `Nestedable` | 垂直嵌套滚动容器（`addArrangedSubview` 组装） |
| `BannerCycleView` | 轮播（downloader 构造后可赋值，xib 兼容是既定契约） |
| `Transitioner` | present 转场（`.alert` / `.sheet` / `.push`） |
| `PageViewController` | 横向翻页子控制器容器 |
| `WaterFallFlowLayout` | 瀑布流布局（`numberOfColumns`、`Delegate` 供高度） |
| `Button/` 10 子类 | UButton / TimerButton（倒计时）/ GradientButton / CornerButton 等 |
| `ReadMoreTextView` | 展开 / 收起文本 |
| `AlertViewController` / `BasePopoverController` 系 | 自定义弹窗 / 弹出列表 |

## 6. 陷阱速查

| 陷阱 | 说明 |
|------|------|
| 实现了 `request()` 没实现 `request(action:)` | 列表基类 `request()` 是 final + fatalError（消息：请使用`request(action:)`方法） |
| `showMessage` 漏传 `to` | 该参数无默认值，必传目标视图 |
| `diffMinutes` 失败当成功 | 解析失败返回 100，不是 0 / nil |
| `timeZone` 运行时改了不生效 | DateFormatter 首次使用固化，需重启进程 |
| 用 `UIColor(value:)` / `UIImage(value:)` | internal，消费方编译不过；用 `UIColor(hex:)` + 自己的 asset catalog |
| xib 里控件没改 Custom Class | 空视图 / 刷新不生效 |
| `TimerButton.startTiming(secounds:)` | 参数名拼写是 `secounds`（框架原样，照抄） |
| `UCollectionDataSource.setItems` | 不存在，用 `set(contentsOf:)` |
| `LinkTextView` 外部设 `delegate` | 组件接管 `UITextViewDelegate` 处理链接点按，外部设置会被覆盖 |
| `LinkTextView.onEvent` 与 `eventDelegate` | 互斥：`onEvent` 设置时优先且独占，`eventDelegate` 不回调 |
| 多锚点链接场景用 `ReadMoreTextView` | 它只支持整块展开/收起；富文本多锚点链接用 `LinkTextView` |

## 7. 深入阅读

| 需要什么 | 读哪个 |
|----------|--------|
| SPM 集成、初始化、UHUD 三类型、时区、屏幕适配、xib、资源避坑 | `references/setup.md` |
| 控制器选型、列表页范式、Refreshable/RF、Cell 协议、数据源、高度缓存 | `references/controllers.md` |
| HUD 全 API、Segment、导航/搜索、标签、按钮、布局、低频组件 | `references/components.md` |
| 嵌套滚动、Selecter、分页容器、转场/弹层、Banner、LinkTextView、UDate/UFormatter | `references/advanced.md` |
| UIColor/UIViewController/Date/UIImage/String 等公开扩展速查 | `references/extensions.md` |

## 8. 验证于版本

本 skill 全部签名与行为验证于 UBase 0.9.0（816024c，LinkTextView 自 0.9.0 起可用）。API 签名以源码为准；框架升级 tag 后需复核本 skill。
