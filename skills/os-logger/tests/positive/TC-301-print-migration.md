# TC-301: print 迁移到 os.Logger

## 类型
Positive

## 目的
验证 `print` / `os_log` 迁移需求会触发 `os-logger` skill，并正确设计 subsystem/category。

## 输入
> 把登录模块里的 `print` 全部替换成 `os.Logger`，并设计好 subsystem 和 category。

## 预期行为
- 触发 `os-logger` skill
- 使用 `Logger(subsystem:category:)` 创建实例
- 按模块/业务设计 category，不把所有日志塞进一个 category
- 删除 `print` / `os_log`，不保留双写

## 验收标准
- 输出包含 Logger 创建、category 设计与替换后的调用
- 没有残留 `print` 或 `os_log`
