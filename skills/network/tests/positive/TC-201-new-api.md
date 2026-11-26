# TC-201: 新增网络接口

## 类型
Positive

## 目的
验证新增 API 接口时会触发 `network` skill，并按项目网络层规范落地。

## 输入
> 新增一个获取用户资料的接口 `GET /user/profile`，返回 `UserProfile`，按项目网络层规范实现。

## 预期行为
- 触发 `network` skill
- 用 `ApiType` 协议化方式定义接口，而不是在 ViewController 里直接写请求
- 通过 `Server` 门面发起请求，返回 `Observable`
- 使用统一响应模型与错误模型
- 不直接散写 `URLSession` / Alamofire 调用

## 验收标准
- 输出包含 `ApiType`、`Server`、响应模型、错误模型、`Observable` 的完整实现
- 没有把网络请求逻辑塞进 UI 层
