# 有限域契约验证

- 实现提交 `dfe24ac39f0ca481de634ca83cecff34209f6f5f`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为对可信目录内的普通单文件做增量复制，内容一致时不改写，否则调用 K 标准库原子写入。拒绝链接、路径越界和超过调用预算或 64 MiB 的源文件。按内容整体替换，不复制所有权、时间及扩展属性，未处理并发替换、断电或中途强杀。
- [独立判据及枚举](model.k) 生成 150 个观察值，期望为真的有 78 个，为假的有 72 个。
- 输入边界为五种源内容和六种目标状态、五档预算，包含相同长度不同内容、目标缺失、空文件及二进制。每步读取双方核对结果、跳过和失败隔离。端到端另测非 root 权限拒绝、链接、无改写时间戳和清理。
- 契约文件 SHA-256 为 `22a59e05a9d33de978a48612817ad6e59ae1180241f419bd412b94c00030990e`。

## 结果

```text
states: 299 generated, 150 distinct, 0 left on queue, depth 2
actions (times enabled): Done=149 Evaluate=149
VERDICT: PASS
states: 301 generated, 151 distinct, 0 left on queue, depth 2
actions (times enabled): Done=150 Evaluate=150
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `size > limit` 改为 `size >= limit` 后，第 1 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
