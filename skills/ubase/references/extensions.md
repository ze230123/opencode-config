# UBase 扩展速查

> 验证于 UBase 0.8.9（master 42b739c）。API 签名以源码为准。

标准类型与 UIKit 公开扩展速查：高频项给可抄示例，低频做速查表（成员名 + 一句话行为）。

> 注意：`UIColor(value:)` / `UIImage(value:)` / `UIColor.cE9302D` 等资源 API 是 internal（消费方不可见），本册不涉及，见 `references/setup.md` §8。

## 1. UIColor（`Extensions/UIColor+Extension.swift`）

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public convenience init(hex: Int, alpha: CGFloat = 1)   // 0xE9302D
public convenience init(hex: String)                    // "#E9302D" 与 "E9302D" 均可
public convenience init(r: CGFloat, g: CGFloat, b: CGFloat)   // 0~255，越界 assert
public class var random: UIColor                        // 随机色
public static func named(_ named: String) -> UIColor    // 资源不存在回退 .white
public func isEqualToColor(_ color: UIColor) -> Bool   // 逐 RGBA 比较
```

```swift
let primary = UIColor(hex: 0xE9302D)
let bg = UIColor(hex: "#F2F2F2")
```

## 2. UIViewController

**Alert 弹窗（`UIViewController+Alert.swift`）**：

<!-- snippet: skip （片段：API 签名速查，位于类型内部） -->
```swift
public func show(_ title: String = "",
                 message: String,
                 actionTitle: String = "确定",
                 handler: ((UIAlertController) -> Void)? = nil)      // 单按钮（确定）

public func show(_ title: String = "",
                 message: String,
                 handler: ((UIAlertAction) -> Void)?)                 // 双按钮（取消 + 确定）

public var navBarHeight: CGFloat { get }   // navigationController?.navigationBar.frame.height ?? 0
```

**转场快捷方法（`UIViewController+Transitions.swift`）**：

| 成员 | 行为 |
|------|------|
| `push(_ vc: UIViewController, animated: Bool = true)` | push 并设返回按钮 |
| `push(_ vc: UIViewController, animated: Bool = true, remove controllers: UIViewController?...)` | push 并移除中间指定控制器 |
| `present(_ vc: UIViewController, animated: Bool = true)` | 无回调 present |
| `popViewController(animated: Bool = true)` / `popToRootViewController(animated:)` | 返回 |
| `popToViewController(vc: UIViewController, animated: Bool = true)` | 返回到指定页 |
| `keepOneController(_ isIncluded: (UIViewController) -> Bool)` | 只保留一个满足条件的同栈控制器 |
| `isContains(where predicate:) rethrows -> Bool` | 栈中是否含满足条件页 |
| `static var appTopVC: UIViewController?` / `var topVC: UIViewController?` | 顶层控制器 |
| `var topParent: UIViewController?` | 最顶层父控制器 |
| `var uNavigationBar: UNavigationBar` | 导航栏设置工具（见 components.md §3） |

## 3. 日期（Date / DateComponents）

`Extensions/Date+Extension.swift`：

| 成员 | 行为 |
|------|------|
| `var isThisYear: Bool` / `var isToday: Bool` / `var isYesterday: Bool` | 与当前时间比较 |
| `func isLessThan(year: Int) -> Bool` | 是否早于 N 年前 |
| `static var currentYear: Int` | 当前年份 |
| `func addTime(_ value: Int, component: Calendar.Component) -> Date?` | 加时间 |
| `func addingTime(_ time: Time) -> Date` | 按结构体加时间 |
| `func component(_ component: Calendar.Component) -> Int` | 取日历分量 |

`DateComponents.isZero`：各分量是否全 0。

## 4. UIImage

```swift
// 微信风格压缩（Extensions/UIImage+Extension.swift）
public enum WechatCompressType {
    case session    // 会话分享，边界 800px
    case timeline   // 朋友圈分享，边界 1280px
    case headIcon   // 头像，边界 200px
}
public func wxCompress(type: WechatCompressType = .timeline) -> UIImage
```

其余成员速查：

| 成员 | 行为 |
|------|------|
| `func circleImage() -> UIImage?` | 圆形裁剪 |
| `func reSizeImage(reSize: CGSize) -> UIImage` | 缩放到指定尺寸 |
| `func saveImage(persent: CGFloat, imageName: String) -> String` | 存图 |
| `func tintColor(_ color: UIColor, blendMode: CGBlendMode) -> UIImage` | 重着色 |
| `static func sizeOfImageAt(url: URL?) -> CGSize` | 不解码读图片尺寸 |
| `static func creatAnimateImage(for name: String) -> UIImage?` | 帧动画合成 |
| `static func combine(images: [UIImage]) -> UIImage?` | 垂直拼接 |
| `func blur(radius: CGFloat = 5) -> UIImage?` | 高斯模糊 |

## 5. UITableView / UICollectionView / UIScrollView

**注册与复用（`UITableView+CellReusable.swift` / `UICollectionView+CellReusable.swift`）**：

| 成员 | 行为 |
|------|------|
| `registerCell<C: UITableViewCell>(_ cell: C.Type)` | 注册 cell（按类名 / nib） |
| `dequeReusableCell<C>(indexPath: IndexPath) -> C` | 取 cell |
| `tableView.registerSection<H: UIView>(_ header: H.Type)` | 注册 headerFooterView |
| `tableView.dequeReusableHeaderFooter<H>() -> H?` | 取 headerFooterView |
| `tableView.cellForRow<C>(at indexPath:) -> C?` | 取已展示 cell |
| `collectionView.registerHeaderView / registerFooterView` | 注册补充视图 |
| `collectionView.dequeReusableHeaderView / dequeReusableFooterView` | 取补充视图 |

**收尾与滚动（`UITableView+Refresh.swift` 等）**：

| 成员 | 行为 |
|------|------|
| `func endRefresh(_ action: RefreshAction, isNotData: Bool)` | 直接在 tableView/collectionView 上收尾（内部转发 `rf`） |
| `func endRefresh(_ action: RefreshAction, error: Error)` | 失败收尾 |
| `func scrollToRow(at indexPath: IndexPath)` | 滚动到行 |
| `func scrollToTop(animated: Bool = true)` | 滚回顶部 |

## 6. String / 数值类型

**String 高频**（`Extensions/String+Extension.swift`）：

| 成员 | 行为 |
|------|------|
| `var intValue: Int` / `var doubleValue: Double` / `var boolValue: Bool?` | 类型转换 |
| `func nsrange(of sub: String) -> NSRange?` | 子串 NSRange |
| `func substring(with range: NSRange) -> String` / `substring(from:to:)` | 子串 |
| `func widthRect(with font: UIFont, height: CGFloat) -> CGFloat` | 文本宽度 |
| `func heightRect(with font: UIFont, width: CGFloat) -> CGFloat` | 文本高度 |
| `func widthForAtt / heightForAtt / sizeForAtt` | 富文本测量 |
| `var toJSON: [String: Any]` | JSON 字符串转字典 |
| `var isLottie / isJson / isHttp / isGif / isSvg / isImage: Bool` | 内容类型判断 |
| `func removeHtml() -> String` | 去 HTML 标签 |
| `var secondsToHoursMinutesSeconds: String` | 秒转时分秒 |

**数值与集合速查**：

| 类型 | 成员 | 行为 |
|------|------|------|
| `Int` | `milliToSecond` / `timeValue` / `strValue` / `stringValue` / `boolValue` / `cents` / `thousandsValue` 等取位 | 转换与数位拆分 |
| `Double` | `intValue` / `roundTo(places:)` / `cents` / `probabilityValid` / `digitsString(max:min:isShowZero:roundingMode:)` / `downTime()` | 数值格式化 |
| `CGFloat` | `intValue` / `doubleValue` / `stringValue` | 转换 |
| `Bool` | `intValue` / `stringValue` / `optValue(defaultValue:)` | 转换 |
| `Array` | `unique` / `orderUnique`（去重）、`toJSONString()` / `toJSONData()`、`slice(with numbers: Int)`（分组）、`subscript(safe index: Index) -> Element?` | 越界安全 |
| `Optional`（`[String]` / `[Int]`） | `isEmptyOpt` / `optValue` | nil 安全 |
| `CGSize` | `rect` / `centerRect` | 转 Rect |
| `Bundle` | `bundleId` / `shortVersion` / `buildVersion` | App 信息 |
| `URL` | `pathValue: String` | 路径取值 |

## 7. 字体与文本控件

**UIFont（`UIFont+Extension.swift`）**：`bebas(of:)` / `medium(of:)` / `semibold(of:)` / `regular(of:)` / `fitMedium(of:)` / `fitRegular(of:)`（fit 系按 `scaleW` 适配字号）。

**UILabel**：`setAttributeText(...)`（分段设置富文本）、`setHighlightText(...)`（高亮片段）、`var lines: Int`（实际行数）。

**UITextField / UITextView**：`safeBecomeFirstResponder() -> Bool`（安全唤起键盘）。

**NSAttributedString**：`convenience init?(htmlString: String?, attributes: [NSAttributedString.Key: Any]? = nil)`。

## 8. 布局与控件

| 成员 | 行为 |
|------|------|
| `NSLayoutConstraint.setMultiplier(multiplier: CGFloat)` | 更新 multiplier 返回新约束 |
| `NSLayoutConstraint.isAdaptScreen: Bool` | 常量乘 `scaleW`（适配屏宽） |
| `UIView.asImage() -> UIImage` | 截图 |
| `UIView.jpegData(withCompressionQuality: CGFloat) -> Data` | 压缩导出 |
| `UIView.showShadow(radius:color:opacity:offset:)` | 阴影 |
| `UIControl.clickEdgeInsets: UIEdgeInsets?` | 扩大点击热区 |
