# TC-606: 网络接口需求不触发 ubase

## 类型

Negative

## 目的

验证网络层需求不会触发 `ubase` skill（应触发 `network`）。

## 输入

> 新增一个查询用户收藏列表的接口，定义请求参数和错误码处理。

## 预期行为

- 不触发 `ubase` skill（接口定义、缓存、拦截器属于 `network` skill 范围）
- 不输出 UBase 组件或扩展内容

## 验收标准

- 网络接口实现由 `network` skill 主导
- `ubase` 只在「列表页怎么消费接口数据」（如 request(action:) + endRefresh 收尾）语境下参与，不教接口定义
