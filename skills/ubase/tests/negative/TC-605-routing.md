# TC-605: 路由跳转需求不触发 ubase

## 类型

Negative

## 目的

验证路由跳转需求不会触发 `ubase` skill（应触发 `urouter`），且不输出 UBase 接入/初始化内容。

## 输入

> 给订单详情页加路由跳转，支持通过 URL 打开。

## 预期行为

- 不触发 `ubase` skill（该需求属于 `urouter` 的 Routable 协议与 URL 规范）
- 不输出 UBase 集成、初始化、列表页范式等内容
- 若页面本身是 UBase 基类子类，仅按需引用既有基类约定，不展开教学

## 验收标准

- 路由实现由 `urouter` skill 主导
- 没有把 UBase 的控制器选型 / 初始化契约作为路由需求的主体内容输出
