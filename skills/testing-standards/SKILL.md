---
name: testing-standards
description: "iOS / Swift 单元测试规范。涵盖必测范围判定、XCTest / Swift Testing 用例结构、测试命名与文件组织、依赖注入与 Mock 设计、异步测试、错误与边界分支、反模式与覆盖率口径、xcodebuild test 执行与失败排查。USE FOR: 写单元测试、补测试用例、测试命名、测试文件组织、Mock/Stub 设计、异步测试、测试失败排查、覆盖率评估、XCTest 与 Swift Testing 选型。DO NOT USE FOR: UI 布局实现、路由规范、网络接口定义、日志规范、业务功能实现、UI 自动化测试脚本。"
license: MIT
metadata:
  author: youzy
  version: "1.0.0"
  scope: core
---

# iOS / Swift 单元测试规范

面向 Swift / iOS 项目的单测约定：**测什么、怎么组织、怎么写、怎么判定有效**。

> 流程位置：planner 在 plan 定义测试环境与用例清单 → coder 随每个 Step 补单测 → reviewer 执行并抽查。
> 本 skill 只负责测试代码的写法与质量判定；测试责任分工见 `workflow.md` 第四节「测试责任」。

## 1. 什么时候必须写测试

### 必须写

| 类型 | 示例 |
|------|------|
| 数据模型 / 编解码 | `Codable` 映射、DTO → Domain 转换、字段缺失兼容 |
| ViewModel / Service / 业务规则 | 状态流转、去重、排序、分页、权限判断 |
| 纯函数工具 | 格式化、计算、解析、校验 |
| 持久化 / 缓存 | 内存实现替代 DB 后的读写与淘汰逻辑 |
| 错误与边界分支 | 空值、空集合、超长输入、网络失败、超时、重复操作 |

### 可以不写单测

- 纯布局、动画、颜色、字体等视觉实现
- 系统 API 的薄封装（自身无分支逻辑）
- 第三方 SDK 直调；但应在协议隔离后测试自己的适配层
- 一次性脚本 / 预览代码

> 判定拿不准时：**这段逻辑出错会不会造成数据错误或用户可见的功能故障？** 会，就必须测。

## 2. 测试分层与框架选型

| 层级 | 范围 | 本规范态度 |
|------|------|-----------|
| 单元测试 | 单个类型 / 纯逻辑，依赖全部隔离 | 本 skill 重点，默认要求 |
| 集成测试 | DB、网络栈、真实文件系统 | 按需，plan 里单列 |
| UI 测试 | 页面交互、截图比对 | 不作为签收硬条件，按需 |

**框架选型：**

- 已有测试 target 用 XCTest → 继续用 XCTest，不为了新框架重写既有用例
- Xcode 16+ 新 target 可用 Swift Testing（`import Testing`、`@Test`、`#expect`）
- 同一个测试文件只用一个框架，不混写
- 第三方测试库（Quick/Nimble、SnapshotTesting）只在项目已引入时使用，不擅自新增依赖

## 3. 文件组织与命名

```
MyAppTests/
└── Module/
    └── Search/
        ├── SearchHistoryServiceTests.swift
        ├── SearchHistoryViewModelTests.swift
        └── SearchHistoryModelTests.swift
```

| 对象 | 规则 | 示例 |
|------|------|------|
| 目录 | 与主模块镜像，`{项目}Tests/Module/{模块名}/` | `MyAppTests/Module/Search/` |
| 文件 | `{被测类型}Tests.swift` | `SearchHistoryServiceTests.swift` |
| 测试类 | `{被测类型}Tests` | `final class SearchHistoryServiceTests: XCTestCase` |
| 方法 | `test_{方法}_{场景}_{期望}` | `test_search_emptyKeyword_returnsEmpty()` |
| 辅助类型 | `{被测类型}Stub` / `{被测类型}Spy` | `SearchAPIStub` |

- 方法名用英文，与代码命名一致；注释用中文（遵循 `coding-standards`）
- 一个被测类型一个测试文件；文件过大时按场景拆分（`...PagingTests.swift`）
- 用 `// MARK: -` 分段，顺序固定：

```swift
final class SearchHistoryServiceTests: XCTestCase {

    // MARK: - Lifecycle

    private var sut: SearchHistoryService!

    override func setUp() {
        super.setUp()
        sut = SearchHistoryService(store: InMemoryHistoryStore())
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - 正常路径

    // MARK: - 边界条件

    // MARK: - 错误分支
}
```

> `sut`（system under test）只在需要跨用例复用时放属性；能用局部变量的不要提升为属性，避免测试间状态泄漏。

## 4. 用例结构

### 4.1 Given-When-Then / Arrange-Act-Assert

一个用例只验证一个行为：

```swift
func test_add_duplicateKeyword_keepsSingleEntry() {
    // Given
    let history = SearchHistory(items: ["swift", "ios"])

    // When
    history.add("swift")

    // Then
    XCTAssertEqual(history.items, ["swift", "ios"])
}
```

要求：

- **一个用例一个行为**：不要在一个方法里既测成功又测失败
- **断言明确**：断言具体值，不断言「非空」「不为 nil」了事
- **可独立运行**：不依赖其他用例的执行顺序或残留状态
- **确定性**：不依赖当前时间、随机数、真实网络、真实磁盘；需要时注入 `Clock` / ID 生成器 / 临时目录

### 4.2 断言选择

| 场景 | XCTest | Swift Testing |
|------|--------|---------------|
| 相等 | `XCTAssertEqual` | `#expect(a == b)` |
| 布尔条件 | `XCTAssertTrue` / `XCTAssertFalse` | `#expect(condition)` |
| 可选值 | `XCTUnwrap` | `try #require(value)` |
| 抛错 | `XCTAssertThrowsError` | `#expect(throws: MyError.self)` |
| 不抛错 | `XCTAssertNoThrow` | `#expect(throws: Never.self)` |

错误分支要断言**错误类型**和关键信息，不能只断言「抛了错」：

```swift
XCTAssertThrowsError(try service.decode(data)) { error in
    guard case DecodingError.dataCorrupted = error else {
        return XCTFail("期望 dataCorrupted，实际 \(error)")
    }
}
```

## 5. 依赖隔离与 Mock

### 5.1 优先协议注入

被测类型依赖协议，测试传替身；不要在测试里启动真实单例、数据库、网络：

```swift
protocol SearchAPI {
    func search(keyword: String) async throws -> [SearchResult]
}

final class SearchViewModel {
    private let api: SearchAPI
    init(api: SearchAPI) { self.api = api }
}
```

### 5.2 手写替身优先

```swift
final class SearchAPIStub: SearchAPI {
    var result: Result<[SearchResult], Error> = .success([])

    func search(keyword: String) async throws -> [SearchResult] {
        try result.get()
    }
}
```

- 命名区分意图：`Stub` 返回固定值，`Spy` 记录调用，`Fake` 提供轻量实现
- 需要验证「是否调用」时才用 Spy，且只断言与行为相关的参数
- 不引入 OCMock 等运行时 mock 框架，除非项目已有
- 替身不要复制被测实现逻辑，否则测试会「自己证明自己」

### 5.3 不要测实现细节

- 只测 `public` / `internal` 行为，不为了测试把 `private` 改成 `internal`
- 不验证私有方法调用顺序、内部缓存字段
- 不 mock 值类型 / 标准库类型；直接构造真实值

## 6. 异步测试

```swift
func test_load_success_updatesState() async throws {
    let stub = SearchAPIStub()
    stub.result = .success([.fixture()])
    let sut = SearchViewModel(api: stub)

    await sut.load()

    XCTAssertEqual(sut.state, .loaded([.fixture()]))
}
```

规则：

- `async` 测试直接 `await`，不用 `XCTestExpectation` + `wait` 包一层（除非测试回调型 API）
- 测试 MainActor 隔离类型时，测试方法加 `@MainActor`
- **禁止 `sleep` 等时序**：用注入的 `Clock`、continuation、`XCTestExpectation` 或 Swift Testing 的 `confirmation`
- 回调型 API 用 expectation，并设置合理超时（默认 1s 左右，不要 30s）
- 并发测试要显式控制并发度与顺序，不靠「跑得快」碰运气

```swift
// 回调型 API
func test_callback_invokesCompletionOnce() {
    let expectation = expectation(description: "completion")
    expectation.assertForOverFulfill = true

    sut.fetch { _ in expectation.fulfill() }

    wait(for: [expectation], timeout: 1)
}
```

## 7. 边界与错误分支

每个有分支的方法至少覆盖：

| 分支 | 用例 |
|------|------|
| 正常 | 典型输入 → 期望输出 |
| 空 / nil | `""`、`[]`、`nil` 不崩溃且返回约定值 |
| 边界 | 0、1、最大值、超长字符串、重复元素 |
| 错误 | 依赖抛错时状态回滚 / 错误透传 / 提示正确 |
| 并发（如有） | 多任务同时读写不丢数据、不崩溃 |

```swift
func test_add_emptyKeyword_ignored() {
    let history = SearchHistory(items: ["swift"])
    history.add("   ")
    XCTAssertEqual(history.items, ["swift"])
}
```

> 只测 happy path 的用例不算覆盖；reviewer 会按变更点抽查边界与错误分支。

## 8. 反模式（会被判 P1）

| 反模式 | 为什么不行 |
|--------|-----------|
| 没有任何断言 | 测试永远通过，等于没测 |
| 只测 getter / 属性赋值 | 验证的是编译器，不是业务 |
| 只验证 mock 被调用几次 | 不验证结果，重构即碎 |
| 复制实现逻辑到断言里 | 实现错了两边一起错 |
| 依赖真实网络 / 数据库 / 当前时间 | 不稳定、慢、无法并行 |
| 测试之间共享可变状态 | 单独跑绿、一起跑红 |
| `XCTAssertTrue(true)` / 空 `XCTFail` 占位 | 凑数 |
| 用 `sleep` 等异步结果 | flaky 的主要来源 |
| 吞掉 `try?` 让错误消失 | 错误分支实际没测到 |
| 一个用例断言十几个无关行为 | 失败后无法定位 |

## 9. 覆盖率口径

- **不设百分比门槛**：覆盖率可以通过无断言用例刷高，数字不代表质量
- 判定标准是「**变更逻辑是否有对应用例**」：新增/修改的每个业务分支至少一个用例
- 报告时说明：覆盖了哪些 Step / 变更点，哪些没覆盖、为什么
- 纯 UI、系统薄封装、第三方直调不计入未覆盖缺陷
- 需要量化时看**变更行覆盖**，不看全项目总覆盖率

```bash
# 生成覆盖率报告（可选）
xcodebuild test \
  -workspace MyApp.xcworkspace \
  -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -enableCodeCoverage YES \
  -only-testing:MyAppTests
```

## 10. 执行与排查

```bash
# 跑全部单测
xcodebuild test \
  -workspace MyApp.xcworkspace \
  -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:MyAppTests

# 只跑某个类
... -only-testing:MyAppTests/SearchHistoryServiceTests

# 只跑某个用例
... -only-testing:MyAppTests/SearchHistoryServiceTests/test_add_duplicateKeyword_keepsSingleEntry

# 排查 flaky：重复执行
... -test-iterations 10
```

- workspace / scheme / 模拟器以 plan 的「测试环境」为准，不猜
- 测试失败先区分：**断言失败**（业务问题）、**编译失败**（测试代码问题）、**环境失败**（target / scheme / 模拟器不存在）
- 环境失败不能判为测试通过，按流程回主 Agent 修正 plan 测试环境
- 新加测试文件后先确认已加入测试 target（`xcodebuild test` 能发现该用例）

## 11. 与工作流的衔接

| 阶段 | 要求 |
|------|------|
| plan | 写清测试 target、命令、用例清单、测试文件路径；重构先补行为锁定用例 |
| coder | 每个 Step 实现后补/更新用例，`xcodebuild test` 通过再标记完成；测试文件计入文件变更清单 |
| reviewer | 执行测试并抽查断言是否有效；缺失/凑数用例记 🟠 P1，不代写测试 |
| 测试报告 | 按需使用 `work/template/test_report_template.md`，标明用例与变更点的对应关系 |

> 本 skill 与 `coding-standards` 同时适用：测试代码同样遵守注释、MARK 分段与 SwiftLint 规则。
