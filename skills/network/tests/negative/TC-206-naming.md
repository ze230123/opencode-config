# TC-206: 命名规范需求

## 类型
Negative

## 目的
验证纯命名检查不会误触发 `network` skill。

## 输入
> 检查 UserProfileService 这个类名和它的属性命名是否符合规范。

## 预期行为
- 不触发 `network` skill
- 应触发 `naming-conventions`
- 不输出网络层架构建议

## 验收标准
- 回复只讨论命名规则
- 没有把命名问题扩展成网络层重构
