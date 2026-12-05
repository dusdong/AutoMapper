# R5 映射引擎制包与 Release 验证

## 历史 14.0.1 制包

在干净的生产提交使用 macOS ARM64 和 .NET SDK `10.0.404`。将 `REFERENCE_NUPKG` 设为 [固定 AutoMapper 13 参考主包](README.r3.md)的绝对路径。`ORDINARY_OUT` 和 `CANDIDATE_OUT` 各指向尚未创建的证据目录。

```sh
API_COMPAT_DOTNET="$DOTNET" API_COMPAT_ISOLATE_BUILD=true \
  sh src/AutoMapper/ApiCompat/verify-release.sh "$ORDINARY_OUT" "$REFERENCE_NUPKG" 14.0.1
API_COMPAT_DOTNET="$DOTNET" \
  sh src/AutoMapper/ApiCompat/pack-r3-engine.sh --r5 "$REFERENCE_NUPKG" "$CANDIDATE_OUT"
```

普通 Release 与候选分别运行对 AutoMapper 13.0.0 的 ApiCompat。候选打包使用已完成比较的 Release 输出，生成 `feed/Du.AutoMapper.14.0.1.nupkg` 和 `symbols/Du.AutoMapper.14.0.1.snupkg`。两次比较各自记录 SDK、输入参考、比较结果和 Release DLL 摘要。候选目录另记录生产提交和两份归档摘要。

## 独立引擎预发行演练

在包含 #4604 修复和本入口的 AutoMapper 普通克隆中运行。使用上述固定参考包、macOS ARM64、SDK `10.0.404` 和 Python 3。将输出指向工作树外尚不存在的目录，版号使用显式的 `14.0.P-local.N` 格式。

```sh
LOCAL_VERSION=14.0.2-local.2
LOCAL_OUT="$(mktemp -d "${TMPDIR:-/tmp}/du-mapper-pack.XXXXXX")/evidence"
sh src/AutoMapper/ApiCompat/pack-r3-engine.sh --r5-local "$LOCAL_VERSION" "$REFERENCE_NUPKG" "$LOCAL_OUT"
```

从 `feed/` 取得对应版号的主包，从 `symbols/` 取得同版符号包。`packages.sha256` 和 `exit-code.txt` 记录归档摘要及执行状态。`source-state.json` 记录提交、树、已跟踪差异及未跟踪文件的摘要，打包前后的记录必须一致。预发行程序集的信息版本包含该记录的摘要，符号包内嵌源码。另保留 `inputs.txt`、`pack.log` 以及 `apicompat/` 下的 SDK 环境、冷还原、Release 构建和固定参考比较日志。脏工作树的差异应随本地交接保留以便复核。

## 独立引擎稳定版制备

在 AutoMapper 普通克隆中检出交接清单的生产提交，确认 `origin` 指向维护源码仓库，工作树和暂存区均为空。沿用 macOS ARM64、SDK `10.0.404` 和相同的 `REFERENCE_NUPKG`。以 `API_COMPAT_DOTNET` 指定 SDK 命令时，使用其绝对路径。

```sh
BUILD_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/du-mapper-stable.XXXXXX")
API_COMPAT_ISOLATE_BUILD=true sh src/AutoMapper/ApiCompat/verify-release.sh \
  "$BUILD_ROOT/ordinary" "$REFERENCE_NUPKG" 14.0.2
sh src/AutoMapper/ApiCompat/pack-r3-engine.sh --r5-stable 14.0.2 \
  "$REFERENCE_NUPKG" "$BUILD_ROOT/stable"
```

核对 `stable/source-commit.txt`、`stable/source-tree.txt`、`stable/exit-code.txt` 和 `stable/packages.sha256`。待发件限定为 `stable/feed/Du.AutoMapper.14.0.2.nupkg` 和 `stable/symbols/Du.AutoMapper.14.0.2.snupkg`。两个归档须匹配本次制包 Release 的 DLL、Portable PDB、提交和许可。另在独立干净克隆及新输出目录重建，并比较归档内 DLL 和 PDB 字节。直接消费、回退与待发清单见主仓[独立引擎发行计划](https://github.com/dusdong/du.aspnetboilerplate/blob/main/docs/maintenance/r5-mapper-4604-standalone-release-plan.md)。
