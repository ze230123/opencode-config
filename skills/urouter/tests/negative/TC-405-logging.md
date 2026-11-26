# TC-405: 日志需求

## 类型
Negative

## 目的
验证日志相关需求不会误触发 `urouter` skill。

## 输入
> 把支付模块的 `print` 换成 `os.Logger`，并加隐私标注。

## 预期行为
- 不触发 `urouter` skill
- 应触发 `os-logger`
- 不输出路由注册或拦截器内容

## 验收标准
- 回复聚焦 Logger / subsystem / 隐私
- 没有把日志需求扩展成路由改造
