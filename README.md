# k-fs-copy

K0110 · 增量文件复制 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

对可信目录内的普通单文件做增量复制，内容一致时不改写，否则调用 K 标准库原子写入。拒绝链接、路径越界和超过调用预算或 64 MiB 的源文件。按内容整体替换，不复制所有权、时间及扩展属性，未处理并发替换、断电或中途强杀。 新增 copy_tree，在可信目录内流式复制静止目录到全新目标，按需仅复制离线 member/snap/db，保留普通权限与秒级修改时间。拒绝链接，限制项数、深度及总字节。文件名不含换行。不处理多写入者、所有权、特殊权限和断电持久性。

## 使用与验证

在消费项目运行 `k add kense-labs/k-fs-copy` 和 `k lock`，然后在源码中使用 `import fs_copy;`。

[实现](fs_copy.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

五种源内容和六种目标状态、五档预算，包含相同长度不同内容、目标缺失、空文件及二进制。每步读取双方核对结果、跳过和失败隔离。端到端另测非 root 权限拒绝、链接、无改写时间戳和清理。 另测 192 个目录复制组合，枚举两种模式、四种数据库状态、四档字节、三档条目和两种深度。核对目标、收据、失败清理与源内容。两组范围 341 和 342。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
