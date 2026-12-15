# 引擎 16 本地研发

本目录公开制备工具、探针、测试和说明。导出的源码、补丁及制品仅限本轮本地研发，禁止外发。保留原作者与 LICENSE.md，采用 RPL 1.5。本目录不参与默认 14 线。以 dfa6dd587c5854b4beee5934beb39ba6e9569b84 为准，截取 16.3 发布提交 9c31182a 第二父链的 4d51a4b8、bdbbf596、7fe7de29 三项生产修复，分别对应构造时深度、继承及运行时映射保护、表达式编译兼容。公告 GHSA-6vhm-j9h7-f9gh、GHSA-gpwp-5797-mjff 按上游发布说明关联。未替换许可逻辑。

在隔离目录中运行 `python3 -B "$repo/unified/prepare.py" "$new" "$version"`。该命令仅导出固定版本的源码，应用已核补丁，限定 net10.0、独立版本和包名、10.0.16 的 Extensions 依赖，保留原强名和基线提交日期。RepositoryCommit 表示上游基线，增量见本说明。以 SDK 10.0.405 使用独立缓存和核准离线源对导出的 src/AutoMapper/AutoMapper.csproj 执行 restore 和 pack -c Release --no-restore。保存 nupkg、snupkg、实际源文件和工具摘要。每次实物变化另定版本，核对官方 16.2.0 同目标 API、符号、程序集身份和实包回归后再提供给集合工程。

上游补丁新增的 TryWrapException 只供程序集内部调用。本地将该新增方法改为 internal 以保持 16.2.0 的公开 API，不改变方法体。禁用导出目录向外探测 Git 与 SourceLink，符号嵌入本次源码。
