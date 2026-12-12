# 有限域契约验证

- 实现提交 `a596fc519ce317e152ca504fc12cc34162c0f011`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为对可信目录内的普通单文件做增量复制，内容一致时不改写，否则调用 K 标准库原子写入。拒绝链接、路径越界和超过调用预算或 64 MiB 的源文件。按内容整体替换，不复制所有权、时间及扩展属性，未处理并发替换、断电或中途强杀。 新增 copy_tree，在可信目录内流式复制静止目录到全新目标，按需仅复制离线 member/snap/db，保留普通权限与秒级修改时间。拒绝链接，限制项数、深度及总字节。文件名不含换行。不处理多写入者、所有权、特殊权限和断电持久性。
- [独立判据及枚举](model.k) 生成 342 个观察值，期望为真的有 105 个，为假的有 237 个。
- 输入边界为五种源内容和六种目标状态、五档预算，包含相同长度不同内容、目标缺失、空文件及二进制。每步读取双方核对结果、跳过和失败隔离。端到端另测非 root 权限拒绝、链接、无改写时间戳和清理。 另测 192 个目录复制组合，枚举两种模式、四种数据库状态、四档字节、三档条目和两种深度。核对目标、收据、失败清理与源内容。两组范围 341 和 342。
- 契约文件 SHA-256 为 `7767065046ec40f6593b8adc268f45d6693537526d55f09a470849a1e3e30376`。

## 结果

```text
states: 683 generated, 342 distinct, 0 left on queue, depth 2
actions (times enabled): Done=341 Evaluate=341
VERDICT: PASS
states: 685 generated, 343 distinct, 0 left on queue, depth 2
actions (times enabled): Done=342 Evaluate=342
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `size > limits.bytes - r.bytes` 改为 `size > limits.bytes` 后，第 209 号观察值出现反例。预期 0，实际 1，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
