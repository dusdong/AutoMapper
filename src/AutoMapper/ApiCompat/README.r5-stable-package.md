# Du.AutoMapper 14.0.2

适用于直接引用 `Du.AutoMapper` 的项目。修复 #4604 中 `MapAtRuntime` 配合返回 `int` 的扩展方法向 `int?` 成员映射时的配置异常。保留 `AutoMapper` 程序集和命名空间。

## 安装

公开发布后，通过 [NuGet 包页面](https://www.nuget.org/packages/Du.AutoMapper/14.0.2)确认版本，修改项目的直接引用并从 nuget.org 还原。使用中央包管理时，在 `Directory.Packages.props` 的 `PackageVersion` 上设置同一精确版本。

```xml
<PackageReference Include="Du.AutoMapper" Version="[14.0.2]" />
```

```sh
dotnet restore --source https://api.nuget.org/v3/index.json
```

本地待发验证使用维护者交接的主包、独立提供的 SHA-256 和隔离包源。项目有其他源时，保留其源配置，只将 `Du.AutoMapper` 映射到交接源。公开 Collection 与经典 ABP 适配器的部分版本精确依赖 `Du.AutoMapper 14.0.1`，适用范围见[独立引擎发行计划](https://github.com/dusdong/du.aspnetboilerplate/blob/main/docs/maintenance/r5-mapper-4604-standalone-release-plan.md)。

## 回退

停止使用新配置的进程。把直接引用改回 `Version="[14.0.1]"`，恢复升级前的可启动映射配置、NuGet 源和锁文件。使用新的包缓存从升级前的源重新还原整个旧依赖闭包，重建并启动新进程。读回升级期间处理的既有业务记录。旧引擎启用 #4604 的配置仍会在创建 `MapperConfiguration` 时抛出 `System.ArgumentException`。

维护问题请提交到 [维护仓库](https://github.com/dusdong/AutoMapper/issues)。

AutoMapper 由 Jimmy Bogard 和其他贡献者开发，原项目由 .NET Foundation 支持。原始 MIT 许可与版权声明见包内 `LICENSE.txt`。[上游源码](https://github.com/AutoMapper/AutoMapper)
