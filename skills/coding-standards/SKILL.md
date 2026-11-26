---
name: coding-standards
description: "iOS / Swift 编码规范。包含注释规约、代码可读性、SwiftLint 配置、UI布局规范、MARK 分段、屏幕适配。本 Skill 只定义规则（作为代码审查的规范依据），不含 Review 流程与检查表——后者见 reviewer agent 与 work/template/code_review_template.md。USE FOR: 代码审查（作为规范依据）、代码风格校验、SwiftLint 规则、MARK 分段、注释规范、UI布局检查。DO NOT USE FOR: 命名检查、资源命名、功能实现、架构设计、依赖管理。"
license: MIT
metadata:
  author: youzy
  version: "2.2.0"
  scope: core
---

# iOS / Swift 编码规范

面向 Swift / iOS 项目的编码、注释、布局等通用规范。基于社区常见实践（raywenderlich/swift-style-guide、Apple 官方指南）整理。

## 1. 注释规约

> **重要：注释按价值密度添加（公开 API 必加、显而易见的不加、内容须补充代码无法表达的信息），注释随代码动（代码删改时配套注释同步删改、历史决策原因保留）；注释规范是代码审查必查项（检查表与严重程度判定见 `work/template/code_review_template.md` §五、reviewer agent）**

### 1.1 基本规则

| 规则 | 说明 |
|------|------|
| `//` 或 `///` 后保留一个空格 | `// 注释`、`/// 注释` |
| 文档注释使用 `///` 格式 | 每行三个斜杠，用于类/属性/方法声明 |
| 方法内部用 `//` 注释 | 多行用 `//` 另起一行 |
| 注释按价值密度添加 | 公开 API（public/open 类、协议及其公开方法/属性）必须加 `///`；internal 及以下仅当类型/语义不直观时加；显而易见的不加（如 `var name: String`、`var id: String`、同名字段纯数据模型）；重写方法、纯 delegate/dataSource 方法、纯 @IBOutlet 不加 |
| 注释内容须补充代码无法表达的信息 | 加注释时写意图、约束、边界、为什么；禁止复述类型与名称（如 `/// 用户名` 给 `var username: String` 是无效注释） |
| 所有枚举必须注释 | 说明每个枚举 case 的用途 |
| 中文注释优先 | 专有名词与关键字保持英文 |
| 禁止注释代码 | 无用代码直接删除，git 保留历史 |
| 注释力求精简准确 | 避免过多过滥 |
| 注释随代码动，决策原因保留 | 代码删除→配套注释一并删除（不保留孤儿注释）；代码修改→注释同步更新使其与代码一致；历史决策/业务上下文注释（如「此处用 Keychain 因多线程安全」）保留原因信息，可调整位置但不丢内容 |
| 禁止外部文档引用 | 注释必须自包含，不依赖外部文档才能理解；若注释中引用了其他文件、计划文档、决策编号等外部上下文，须将引用内容转为内联的业务描述 |
| 原注释有误时追加纠正 | 在下方追加 `// 纠正：` 说明正确信息，不直接改写原注释 |

> **何时加 `///` 文档注释（决策树）**：
> 1. 是 public/open 的类/结构体/枚举/协议，或其公开方法/属性？ → **必须加**（API 契约，调用方看不到实现）
> 2. 是重写方法、纯 delegate/dataSource 方法、纯 @IBOutlet？ → **不加**（代码自身已表达）
> 3. 类型/语义是否不直观（自定义类型属性、有业务约束、有边界条件）？ → **加**，说明意图与约束
> 4. 显而易见（`var name: String`、`var id: String`、同名字段纯数据模型）？ → **不加**（加了是噪音）
>
> 加注释时，内容必须补充代码无法表达的信息——意图、约束、边界、为什么；禁止复述类型与名称。

> **原有注释如何处理（决策树）**：
> 1. 关联代码被删除？ → 配套注释**一并删除**，不保留孤儿注释
> 2. 关联代码被修改（签名/逻辑变）？ → 注释**同步更新**使其与代码一致
> 3. 注释是历史决策/业务上下文（如「此处用 Keychain 因多线程安全」）？ → **保留原因信息**，可调整位置但不丢内容
> 4. 原注释有误？ → 在下方**追加 `// 纠正：`** 说明正确信息，不直接改写原注释

### 1.2 注释格式

| 场景 | 格式 | 示例 |
|------|------|------|
| 类/结构体 | `///` 一句话描述作用 | `/// 院校详情页控制器` |
| 属性 | `///` 简述含义 | `/// 院校代码` |
| 方法 | `///` 描述作用 + 参数/返回值 | 见下方模板 |
| 枚举 case | `///` 说明该值含义 | `/// 本科院校` |
| 方法内部逻辑 | `//` 行内或段注释 | `// 过滤已关闭的选项` |
| MARK 分段 | `// MARK: - 名称` | `// MARK: - LifeCycle` |
| TODO/FIXME | `// TODO: 说明` / `// FIXME: 说明` | `// TODO: 待优化缓存策略` |

### 1.3 方法文档注释模板

```swift
/// 描述方法的作用
///
/// 复杂方法可在此补充逻辑说明
///
/// - Parameter id: 院校 ID
/// - Parameter code: 院校代码
/// - Returns: 是否查询成功
func queryCollege(id: String, code: String) -> Bool {
    // 实现逻辑
}
```

### 1.4 注释示例

```swift
/// 院校详情页控制器
class CollegeDetailController: UIViewController {
    // MARK: - private 属性
    /// 院校代码
    private let code: String
    /// 当前选中的 Tab 页
    private var tabView: College.TabView = .sumUp

    // MARK: - LifeCycle
    /// 初始化院校详情页
    /// - Parameter code: 院校代码
    /// - Parameter tabView: 默认显示的 Tab 页
    init(code: String, tabView: College.TabView = .sumUp) {
        self.code = code
        self.tabView = tabView
        super.init(nibName: nil, bundle: nil)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // 配置导航栏样式
        setupNavigationBar()
        // 加载院校数据
        loadData()
    }
}

/// 院校类型
enum College {
    /// 院校 Tab 页
    enum TabView: String {
        /// 概况
        case sumUp
        /// 录取
        case admission
        /// 专业
        case major
    }
}
```

## 2. 代码可读性

### 2.1 SwiftLint 规则

> 基于 `.swiftlint.yml` 配置

| 规则 | 配置值 |
|------|--------|
| 行长度 | 900 |
| 类型体长度 | 警告 300 / 错误 400 |
| 文件长度 | 警告 500 / 错误 1200 |
| 函数体长度 | 警告 100 / 错误 200 |
| 圈复杂度 | 20 |
| 函数参数数量 | 9 |
| 变量名最小长度 | 1 |
| 排除变量名 | id, URL, GlobalAPIKey |

**禁用规则**: force_cast, large_tuple, multiple_closures_with_trailing_closure, nesting, empty_parentheses_with_trailing_closure, type_name, force_try, inclusive_language

**排除目录**: Pods, Carthage, `{{项目名}}Tests`, `{{项目名}}UITests`

> SwiftLint 警告必须处理，不可随意关闭规则

### 2.2 编码规范

| 规则 | 说明 |
|------|------|
| 空大括号写成 `{}` | 不换行 |
| 使用类型推断 | 简单值由编译器推断；复杂值必须显式声明类型 |
| 不使用复杂表达式 | 拆分为清晰逻辑 |
| 数据模型属性指明类型 | — |
| 判 nil 用 `!= nil` | 不用其他方式 |
| 数组/字符串判空用 `isEmpty` / `!isEmpty` | 不得使用其他方法 |
| 可选字符串判空用 `isEmptyOpt`（项目扩展） | `String?` 专用（nil 或空串均判 true）；**非 Optional 的 String 禁用**（如 `localizedDescription` 返回 String），仍用 `isEmpty` |
| 禁用 `Dictionary(uniqueKeysWithValues:)` | key 重复必 fatal error，统一用 `Dictionary(_:uniquingKeysWith: { $1 })`（重复取后者） |
| 可选代理/闭包直接调用 | 判空后调用冗余，nil 时什么都不会发生 |
| 避免使用 `self` | 仅编译器要求时使用（@escaping 闭包或初始化歧义） |
| 用 `guard` 代替 `if` 提前返回/拆包 | — |
| 类实例传参通过 init | 不使用点语法设置外部参数 |
| 正确使用 `var`/`let`/可选值 | 不变用 let，变用 var，可能 nil 用可选 |
| 移除空重写函数 | 除仅调用 `super` 外无任何逻辑的 `override` 函数应删除；需要后续补充逻辑时用 `// TODO:` 标注 |
| 移除空 `deinit` | 无任何清理逻辑的 `deinit {}` 应删除 |
| 闭包中使用 `[weak self]` 避免循环引用 | `self` 可能被释放时用 `weak`，确保存活时用 `unowned`；非逃逸闭包无需 `[weak self]` |

### 2.3 MARK 分段

类文件按以下顺序使用 `// MARK:` 分段：

| 顺序 | MARK | 说明 |
|------|------|------|
| 1 | `// MARK: - subviews` | @IBOutlet、自定义 view |
| 2 | `// MARK: - public 属性` | 外部可访问属性 |
| 3 | `// MARK: - private 属性` | 仅内部使用属性 |
| 4 | `// MARK: - LifeCycle` | 生命周期方法，`deinit` 在最上方 |
| 5 | `// MARK: - Events` | 按钮点击、手势响应、通知回调等事件 |
| 6 | `// MARK: - Public Func` | 外部调用方法 |
| 7 | `// MARK: - Private Func` | 内部方法 |
| 8 | `// MARK: - DataSource` | DataSource 方法（用 extension 实现） |
| 9 | `// MARK: - Delegate` | Delegate 方法（用 extension 实现） |
| 10 | `// MARK: - other configure` | 其他配置、声明 |

> - 1/2/3 分段如果内容不多可忽略
> - DataSource/Delegate 使用 `extension` 实现，集中到一起
> - 单个类最好不超过 600 行，超过时考虑拆分

### 2.4 MARK 分段模板

```swift
import UIKit

/// 视图控制器
class ViewController: UIViewController {
    // MARK: - subviews
    @IBOutlet private weak var imageView: UIImageView!
    private lazy var label = UILabel()
    private lazy var button: UIButton = {
        let btn = UIButton(type: .custom)
        btn.addTarget(self, action: #selector(tapAction), for: .touchUpInside)
        return btn
    }()

    // MARK: - public 属性
    /// 完成闭包
    var complete: (() -> Void)?

    // MARK: - private 属性
    private var id: Int

    // MARK: - LifeCycle
    deinit { 
    	// 释放资源、移除通知监听等
    }

    /// 返回一个新创建的视图控制器
    /// - Parameter id: xx id
    init(id: Int) {
        self.id = id
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
    }
}

// MARK: - Events
private extension ViewController {
    /// 按钮点击
    @objc func tapAction() {
    }
}

// MARK: - Public Func
extension ViewController {
}

// MARK: - Private Func
private extension ViewController {
}

// MARK: - UITableViewDataSource
extension ViewController: UITableViewDataSource {
}

// MARK: - UITableViewDelegate
extension ViewController: UITableViewDelegate {
}

// MARK: - other configure
extension ViewController {
    struct Foo {
    }
}
```

## 3. UI 布局规范

| 规则 | 说明 |
|------|------|
| 尽量使用 xib 创建 UI | 他人能直观看懂样式 |
| 复杂布局必须使用 `UIStackView` | 减少约束数量，易于修改 |
| 使用 `Autolayout` 布局 | 非必要不使用 frame 布局 |
| 字体用 `UIFont.medium(of:)` 系列（UBase） | `medium(of:)` / `semibold(of:)` / `regular(of:)` / `fitMedium(of:)` / `fitRegular(of:)`，参数标签是 **`of`**；本地 `mediumOf(size:)` 未进 target 勿参考（详见 MEMORY「UIFont.medium(of:)」节） |

## 4. 其他规范

| 规则 | 说明 |
|------|------|
| 不使用 `print` | Release 环境也打印，应使用日志框架 |
| 禁止使用 `!` 强制解包 | 可选值不允许 `!` 解包 |

## 5. 屏幕适配

| 适配方式 | 说明 |
|----------|------|
| 基准宽度 | 375pt |
| `FONT_RATIO(a:)` | 字号适配 |
| `kAdaptedWith(_:)` | 宽度适配 |
| `SCREEN_RATIO_CEIL(a:)` | 取整适配 |
