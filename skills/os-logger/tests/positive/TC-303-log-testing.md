# TC-303: 测试中捕获日志

## 类型
Positive

## 目的
验证日志测试/OSLogStore 相关需求会触发 `os-logger` skill。

## 输入
> 写一个单测，验证登录失败时确实打出了 error 级别日志。

## 预期行为
- 触发 `os-logger` skill
- 使用 OSLogStore 或项目约定的日志捕获方案
- 按 level / category / subsystem 过滤
- 处理日志异步落盘带来的等待/超时

## 验收标准
- 输出包含可执行的测试思路
- 没有用读取控制台字符串这类不稳定方案
