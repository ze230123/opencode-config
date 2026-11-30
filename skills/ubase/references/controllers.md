# UBase 控制器与列表数据源

> 验证于 UBase 0.8.9（master 42b739c）。API 签名以源码为准。

选控制器基类、写列表页（数据源 + 分页刷新）、用 Cell 协议与高度缓存，全部在本册。

## 1. 控制器选型表（11 个基类）

| 基类 | 继承 | 适用场景 | 关键成员 |
|------|------|---------|---------|
| `BaseViewController` | UIViewController + ErrorHandler | 所有页面地基 | `disposeBag`、`request()`、`onReTry()`、`backAction()`、竖屏锁定 |
| `BaseTableViewController` | BaseViewController + Refreshable | 列表页 | `@IBOutlet tableView: TableView!`、`pageIndex`、`style`、`request(action:)` |
| `BaseCollectionViewController` | BaseViewController + Refreshable | 瀑布流 / 宫格列表页 | `@IBOutlet collectionView: CollectionView!`、`@IBOutlet layout: UICollectionViewFlowLayout!` |
| `BaseScrollViewController` | BaseViewController | 纯滚动布局页 | `@IBOutlet scrollView: ScrollView!` |
| `BaseNestedViewController` | BaseViewController + Refreshable | 头部 + 横向分页嵌套滚动页 | `@IBOutlet nestedView: NestedView!` |
| `BasePageViewController` | BaseViewController + PageViewController.Delegate | 顶部分段 + 横向翻页 | `@IBOutlet segment: UBaseSegment!`、`pageController` |
| `BaseHeaderPageViewController` | BasePageViewController | 带吸顶头视图的分段翻页页 | `nestedManager`（`NestedScrollManager` 懒加载） |
| `BaseFromViewController` | Eureka FormViewController + ErrorHandler | 表单页 | `request()` / `onReTry()` |
| `BaseTabBarController` | UITabBarController | 自定义 TabBar 容器 | `uTabbar: TabBar`、`selectTab(at:)`（注意：文件名是 `BaseTabBarViewController.swift`） |
| `BaseNavigationViewController` | RTRootNavigationController | 每页独立导航栈、全屏返回手势 | 自定义返回按钮图片来自 `customBackItemImage` |
| `BaseWebViewController` | BaseViewController | 内嵌网页页 | `webView: WKWebView`、`progressView`、`JavaScript` / `ScriptHandler` |

`BaseViewController` 行为要点：

- 默认竖屏锁定：`shouldAutorotate` 返回 `false`、`supportedInterfaceOrientations` 返回 `.portrait`；需要横屏的子类覆写这三个方向成员
- `deinit` 自动 `UHUD.hide(for: view)`，子类不需要手动收 HUD
- `rt_customBackItem(withTarget:action:)` 覆写为使用 `UBase.customBackItemImage` 图片的返回按钮
- 遵守 `ErrorHandler` 协议（`onReTry()`），供 `UHUD.showError` 重试回调

## 2. 列表页完整范式（可抄）

```swift
import UBase

final class NewsCell: UITableViewCell, CellConfigurable {
    func configure(item: News) {
        // 绑定数据
    }
}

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

**生命周期约束（三个列表基类行为不同，注意区分）**：

- `BaseTableViewController.request()` 被 `final override` 且直接 `fatalError`（源码消息：`请使用\`request(action:)\`方法`），忘写 `request(action:)` 会崩溃并有明确提示
- `BaseCollectionViewController` 同理：`request()` 被 `final override` + `fatalError`，同样有崩溃兜底
- `BaseNestedViewController` **没有兜底**：`request(action:)` 是 `open` 空实现（源码 `BaseNestedViewController.swift:54`），基类也未覆写 `request()`——子类忘写 `request(action:)` 不会崩溃，而是**静默空转**（无任何列表加载行为、无提示），需特别注意

`loadData()`（下拉刷新，`pageIndex` 重置 1）与 `moreData()`（上拉，`pageIndex + 1`）由 `Refreshable` 扩展自动触发 `request(action:)`，子类不用碰。

## 3. 刷新协议 Refreshable

```swift
public protocol Refreshable: AnyObject {
    var pageIndex: Int { get set }
    func loadData()
    func moreData()
    func beginRefresh()
}
```

`where Self: BaseTableViewController` / `BaseCollectionViewController` / `BaseNestedViewController` 的扩展提供（三个基类各一套）：

```swift
func addRefreshHeader()
func addRefreshFooter(noMoreDataText: String? = "没有更多数据了")
func loadData()          // pageIndex = 1，触发 request(action: .load)
func moreData()          // pageIndex += 1，触发 request(action: .more)
func beginRefresh()      // 触发下拉刷新动画，回调 loadData()
```

`RF` 扩展（Refresh 库）三个方法，收尾必用：

```swift
func beginRefresh()
func endRefresh(action: RefreshAction, isNotData: Bool)  // 成功收尾；isNotData 控制 footer 隐藏/无更多
func endRefresh(action: RefreshAction, error: Error)     // 失败收尾
```

`RefreshAction` 两 case：`.load`（下拉刷新）、`.more`（上拉加载更多）。

## 4. Cell 协议

`CellReusable`（快速注册与复用）：

```swift
public protocol CellReusable: AnyObject {
    static var reuseableIdentifier: String { get }  // 默认取类名
    static var nib: UINib? { get }                   // 默认 nil，xib cell 覆写
    static func autoSize() -> CGSize                 // 默认 .zero，需固定尺寸时覆写
}
```

- `UITableViewCell` / `UICollectionViewCell` 的扩展额外提供 `static func initializeOne() -> Self`（优先 nib 创建，nib 类型不符 `fatalError`）
- 用自定义 xib 名注册时覆写 `reuseableIdentifier` 与 `nib`

`CellConfigurable`（数据绑定）：

```swift
public protocol CellConfigurable: CellReusable {
    associatedtype T
    func configure(item: T)
}
```

配套的 UITableView / UICollectionView 注册扩展：

```swift
tableView.registerCell(NewsCell.self)                              // UITableView+CellReusable
tableView.dequeReusableCell(indexPath: indexPath)                  // 泛型取 cell
collectionView.registerCell(PhotoCell.self)                        // UICollectionView+CellReusable
collectionView.registerHeaderView(HeaderCell.self)
```

## 5. 泛型数据源

`UTableDataSource<C: UITableViewCell, M>`（约束 `C: CellConfigurable, C.T == M`）：

| 成员 | 说明 |
|------|------|
| `var items: [M]` | 当前数据（只读） |
| `var isEmpty: Bool` | 数据是否为空 |
| `var dequeueReusable: ((C, IndexPath, M) -> Void)?` | 复用钩子（配置数据前自定义处理） |
| `subscript(_ index: Int) -> M` | 按下标读写，越界崩溃 |
| `subscript(_ indexPath: IndexPath) -> M` | 按 indexPath 读写（取 item 为下标） |
| `init()` | 无参创建，随后 `registerCell(tableView:)` 绑定 |
| `required init(tableView: UITableView)` | 创建并注册 cell |
| `append(_ newElement: M)` / `append(contentsOf arr: [M])` | 追加 |
| `setItems(_ arr: [M])` | 整体替换 |
| `removeAll()` / `remove(at index: Int)` | 删除（`remove(at:)` 会触发 reloadData） |
| `firstIndex(where predicate:) rethrows -> Int?` | 查找首个满足条件索引 |
| `registerCell(tableView: UITableView?)` | 绑定并注册 cell |

`UCollectionDataSource<C: UICollectionViewCell, M>` 同构，差异点：

- 额外 `var count: Int`、`var didReloadData: (() -> Void)?`（数据变更回调）
- `dequeueReusable: ((C, IndexPath) -> Void)?`（不含 item）
- 整体替换方法是 `set(contentsOf arr: [M])`（**不是** `setItems`）
- `required init(collectionView: UICollectionView)` / `registerCell(collectionView:)`

## 6. 高度缓存

`HeightCache`（UITableView cell/header 高度缓存，Auto Layout 自动算高）：

```swift
public var contentHeight: CGFloat                                  // 已缓存高度合计
public func clear()                                                // 清空
public func remove(at indexPath: IndexPath)                        // 移除某 cell 缓存
public func height<Cell: UITableViewCell>(
    for cell: Cell.Type,
    item: Cell.T?,
    indexPath: IndexPath,
    configureBlock: ((Cell) -> Void)? = nil
) -> CGFloat where Cell: CellConfigurable

public func headerHeight<Cell: UITableViewHeaderFooterView>(
    for cell: Cell.Type,
    item: Cell.T?,
    section: Int,
    configureBlock: ((Cell) -> Void)? = nil
) -> CGFloat where Cell: CellConfigurable
```

`CollectionHeightCache`（UICollectionView cell 尺寸缓存）：`contentHeight` / `clear()` / `height<Cell: UICollectionViewCell>(for:item:indexPath:isMainWidth:configureBlock:) -> CGSize`（`item` 默认 nil，`isMainWidth` 默认 false）。

## 7. 表单页

```swift
final class ProfileFormViewController: BaseFromViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        form +++ Section("基本信息")
            <<< TextRow { $0.title = "昵称" }
    }

    override func request() {
        // 提交表单（BaseFromViewController 用 request()，不是 request(action:)）
    }
}
```

`BaseFromViewController` 继承 Eureka `FormViewController`，自带 `disposeBag` 与 `onReTry()`，同样默认竖屏锁定。

## 8. xib 注意事项

- 列表控件的 Custom Class 必须改为 `TableView` / `CollectionView`（见 `references/setup.md` §7），否则空数据视图与刷新不生效
- `tableView` / `collectionView` / `scrollView` / `nestedView` 等 `@IBOutlet` 必须连线；不连线时基类按 `view.bounds` 代码创建，但布局约束需自行处理
