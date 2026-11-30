# TC-602: 新建列表页（TableView + 分页刷新）

## 类型

Positive

## 目的

验证新建列表页的需求会触发 `ubase` skill，按 `BaseTableViewController` + 数据源 + 刷新协议的范式输出。

## 输入

> 写一个新闻列表页，支持下拉刷新和上拉加载更多。

## 预期行为

- 触发 `ubase` skill
- 继承 `BaseTableViewController`，实现 `request(action: RefreshAction)`（不是 `request()`）
- `UTableDataSource<Cell, Model>` 注册与绑定（`registerCell(tableView:)`）
- `addRefreshHeader()` / `addRefreshFooter()` 添加刷新
- 请求收尾用 `tableView.rf.endRefresh(action:isNotData:)` / `endRefresh(action:error:)`
- 按 `RefreshAction.load` / `.more` 区分首页加载与追加

## 验收标准

- 输出包含基类继承、request(action:) 实现、数据源注册、刷新收尾完整闭环
- 没有覆写或实现 `request()`（列表基类中它是 final + fatalError）
- xib 场景下列表控件 Custom Class 为框架子类 `TableView`
