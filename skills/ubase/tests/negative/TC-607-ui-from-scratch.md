# TC-607: 从零写非框架 UI 不触发 ubase

## 类型

Negative

## 目的

验证从零写纯系统控件 / SwiftUI 页面的需求不会触发 `ubase` skill；本 skill 不教系统 UIKit / SwiftUI 基础用法。

## 输入

> 用 SwiftUI 写一个设置页，包含几个表单控件。

## 预期行为

- 不触发 `ubase` skill（UBase 是 UIKit 框架，其基类 / 组件与 SwiftUI 页面无关）
- 不输出 `BaseViewController` 继承、`UHUD`、`scaleW` 适配等 UBase 范式

## 验收标准

- SwiftUI 页面按系统原生方式实现
- 没有把 UBase 的 UIKit 组件（UButton / TagListView 等）引入 SwiftUI 代码
- 不输出 UBase 初始化契约内容
