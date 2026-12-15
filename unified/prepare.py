"""从固定 Git 对象生成本地研发用工程。既有工程和分支不参与写入。"""
import argparse
import hashlib
import os
import re
import subprocess
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path

BASE = 'dfa6dd587c5854b4beee5934beb39ba6e9569b84'
FIRST_PARENT = 'df65f2e318d3339acf1a5c44f5647fec0ca175c8'
LAST_FIX = '7fe7de29ac42152f10be434ca5b061e49da04504'
PATCH_SHA = '28bf764b1a70c7544a10b998fd1c735b950afd20c162b5232443e8f14502eb6e'
repo = Path(__file__).resolve().parents[1]


def git(*args):
    return subprocess.check_output(['git', '--no-replace-objects', '-C', repo, *args])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('version', help='16.2.0-unified.YYYYMMDD.N，N 为正整数')
    args = parser.parse_args()
    match = re.fullmatch(r'16\.2\.0-unified\.([0-9]{8})\.[1-9][0-9]*', args.version)
    if not match:
        parser.error('需要 16.2.0-unified.YYYYMMDD.N 版本')
    try:
        datetime.strptime(match[1], '%Y%m%d')
    except ValueError:
        parser.error('批次日期无效')
    out = args.output.resolve()
    out.mkdir()
    for name in ['Directory.Build.props', 'LICENSE.md', 'README.md', 'icon.png']:
        (out / name).write_bytes(git('show', BASE + ':' + name))
    (out / '本地修改.md').write_bytes((repo / 'unified/README.md').read_bytes())
    src = 'src/AutoMapper'
    for name in git('ls-tree', '-r', '--name-only', BASE, src).decode().splitlines():
        if name.endswith(('.cs', '.csproj')):
            (out / name).parent.mkdir(parents=True, exist_ok=True)
            (out / name).write_bytes(git('show', BASE + ':' + name))
    # 原锁对照的是八位对象名的补丁，浅检出默认可能只有七位。
    patch = git('diff', '--no-ext-diff', '--no-color', '--abbrev=8', '--src-prefix=a/', '--dst-prefix=b/',
                FIRST_PARENT, LAST_FIX, '--', src)
    if hashlib.sha256(patch).hexdigest() != PATCH_SHA:
        raise ValueError('上游生产补丁与核准内容不一致')
    subprocess.run(['git', 'apply', '--no-index', '-'], input=patch, cwd=out, check=True,
                   env={**os.environ, 'GIT_CEILING_DIRECTORIES': str(out.parent)})
    # 仅收回上游补丁新增的内部辅助方法，保持 16.2.0 公共 API 不变。
    builder = out / src / 'Execution/ExpressionBuilder.cs'
    source = builder.read_bytes()
    helper = b'public static Expression TryWrapException('
    if source.count(helper) != 1:
        raise ValueError('未匹配唯一新增辅助方法')
    builder.write_bytes(source.replace(helper, helper.replace(b'public', b'internal')))
    project = out / src / 'AutoMapper.csproj'
    root = ET.parse(project)
    for node in root.findall('PropertyGroup/TargetFrameworks')[1:]:
        root.find("PropertyGroup[@Condition]").remove(node)
    root.find('PropertyGroup/TargetFrameworks').text = 'net10.0'
    root.find('PropertyGroup/PackageId').text = 'Du.AutoMapper'
    root.find('PropertyGroup/AssemblyOriginatorKeyFile').text = str(repo / 'AutoMapper.snk')
    for group in root.findall('ItemGroup'):
        for item in group.findall('PackageReference'):
            if item.get('Include') == 'MinVer' or item.get('Condition'):
                group.remove(item)
            elif item.get('Include').startswith('Microsoft.Extensions.'):
                item.set('Version', '10.0.16')
    # 保留原构建日期生成与许可逻辑，导出目录没有 Git 元数据。
    target = root.find("Target[@Name='EmbedBuildDate']")
    target.remove(target.find('Exec'))
    props = root.find('PropertyGroup')
    for key, value in dict(Version=args.version, AssemblyVersion='16.0.0.0',
                           GitCommitDate=git('show', '-s', '--format=%cI', BASE).decode().strip(),
                           EnableSourceControlManagerQueries='false', EnableSourceLink='false',
                           RepositoryCommit=BASE, SourceRevisionId=BASE, EmbedAllSources='true',
                           RepositoryUrl='https://github.com/LuckyPennySoftware/AutoMapper').items():
        ET.SubElement(props, key).text = value
    ET.SubElement(root.find('ItemGroup'), 'None', Include='../../本地修改.md', Pack='true', PackagePath='')
    root.write(project, encoding='utf-8')


if __name__ == '__main__':
    main()
