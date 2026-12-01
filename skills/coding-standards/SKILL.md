---
name: coding-standards
description: "iOS / Swift 编码规范。包含代码可读性、SwiftLint 配置、UI布局规范、MARK 分段、屏幕适配。注释规约已独立为 comment-standards skill。本 Skill 只定义规则（作为代码审查的规范依据），不含 Review 流程与检查表——后者见 reviewer agent 与 work/template/code_review_template.md。USE FOR: 代码审查（作为规范依据）、代码风格校验、SwiftLint 规则、MARK 分段、UI布局检查。DO NOT USE FOR: 注释规范（见 comment-standards skill）、命名检查、资源命名、功能实现、架构设计、依赖管理。"
license: MIT
metadata:
  author: youzy
  version: "2.3.0"
  scope: core
---

# iOS / Swift 编码规范

面向 Swift / iOS 项目的编码、布局等通用规范（注释规范见 `comment-standards` skill）。基于社区常见实践（raywenderlich/swift-style-guide、Apple 官方指南）整理。

## 1. 代码可读性

### 1.1 SwiftLint 规则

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

### 1.2 编码规范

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

### 1.3 MARK 分段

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

### 1.4 MARK 分段模板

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

## 2. UI 布局规范

| 规则 | 说明 |
|------|------|
| 尽量使用 xib 创建 UI | 他人能直观看懂样式 |
| 复杂布局必须使用 `UIStackView` | 减少约束数量，易于修改 |
| 使用 `Autolayout` 布局 | 非必要不使用 frame 布局 |
| 字体用 `UIFont.medium(of:)` 系列（UBase） | `medium(of:)` / `semibold(of:)` / `regular(of:)` / `fitMedium(of:)` / `fitRegular(of:)`，参数标签是 **`of`**；本地 `mediumOf(size:)` 未进 target 勿参考（详见 MEMORY「UIFont.medium(of:)」节） |

## 3. 其他规范

| 规则 | 说明 |
|------|------|
| 不使用 `print` | Release 环境也打印，应使用日志框架 |
| 禁止使用 `!` 强制解包 | 可选值不允许 `!` 解包 |

## 4. 屏幕适配

| 适配方式 | 说明 |
|----------|------|
| 基准宽度 | 375pt |
| `scaleW(_:)` / `Screen.scale(_:)` | 宽度适配（UBase 顶层函数 / `Screen` 静态方法，二者等价） |
| `Screen.height(for:ratioWidth:ratioHeight:)` | 按宽高比计算高度 |
| 字号 | UBase 无字号适配 API，用 `font.withSize(scaleW(n))` 等比缩放 |

> 验证方式：`grep -n "func.*[Ss]cale" /Users/youzy/Eager/Frameworks/UBase/Sources/UBase/UBase.swift`。旧 API（`FONT_RATIO` / `kAdaptedWith` / `SCREEN_RATIO_CEIL`）在 UBase 源码中不存在，禁用。
