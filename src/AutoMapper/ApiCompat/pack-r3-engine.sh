#!/bin/sh
set -eu

usage() {
    printf '用法：sh pack-r3-engine.sh <14.0.0-r3.N | --r4 | --r5> <固定参考 nupkg 绝对路径> <新输出目录>\n' >&2
    printf '      sh pack-r3-engine.sh --r5-local <14.0.P-local.N> <固定参考 nupkg 绝对路径> <新输出目录>\n' >&2
    printf '      sh pack-r3-engine.sh --r5-stable 14.0.2 <固定参考 nupkg 绝对路径> <新输出目录>\n' >&2
    exit 2
}
local_pack=false
stable_pack=false
case "${1:-}" in
    --r5-local) [ "$#" -eq 4 ] || usage; local_pack=true; shift ;;
    --r5-stable) [ "$#" -eq 4 ] || usage; stable_pack=true; shift ;;
esac
[ "$#" -eq 3 ] || usage
version=$1
if [ "$local_pack" = true ]; then
    case "$version" in
        *'
'*) usage ;;
    esac
    if ! printf '%s\n' "$version" | grep -Eq '^14[.]0[.](0|[1-9][0-9]*)-local[.][1-9][0-9]*$'; then
        printf '独立预发行版号格式错误 %s\n' "$version" >&2
        exit 2
    fi
    unset DuR4Pack DuR5Pack RepositoryCommit SourceRevisionId
    export DuR5LocalPack=true DuR5StandalonePack=true API_COMPAT_ISOLATE_BUILD=true
elif [ "$stable_pack" = true ]; then
    [ "$version" = 14.0.2 ] || usage
    unset DuR4Pack DuR5Pack DuR5LocalPack DuR5StandalonePack SourceRevisionId
    export DuR5StablePack=true API_COMPAT_ISOLATE_BUILD=true
elif [ "$version" = --r4 ]; then
    version=14.0.0
    export DuR4Pack=true
elif [ "$version" = --r5 ]; then
    version=14.0.1
    export DuR5Pack=true
elif ! printf '%s\n' "$version" | grep -Eq '^14[.]0[.]0-r3[.][1-9][0-9]*$'; then
    printf '候选版本格式错误 %s\n' "$version" >&2
    exit 2
fi
case "$2" in
    /*) reference=$2 ;;
    *) printf '固定参考包需要绝对路径。\n' >&2; exit 2 ;;
esac
scripts=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
project=$(dirname -- "$scripts")/AutoMapper.csproj
test -f "$reference"
source=$(CDPATH='' cd -- "$scripts/../../.." && pwd -P)
if [ "$local_pack" = true ] || [ "$stable_pack" = true ]; then
    output_parent=$(CDPATH='' cd -- "$(dirname -- "$3")" && pwd -P)
    case "$output_parent/" in
        "$source/"*) printf '独立引擎输出目录需要位于 AutoMapper 工作树之外。\n' >&2; exit 2 ;;
    esac
    [ "$(basename -- "$3")" != .. ] || usage
fi
check_clean() {
    source_status=$(git -C "$source" status --porcelain=v1 --untracked-files=all)
    if [ -n "$source_status" ]; then
        printf '生产打包需要干净的提交。\n' >&2
        exit 1
    fi
}
if [ "$stable_pack" = true ]; then
    git -C "$source" ls-files --error-unmatch -- "$project" >/dev/null
fi
if [ "${DuR4Pack:-}" = true ] || [ "${DuR5Pack:-}" = true ] || [ "$stable_pack" = true ]; then
    check_clean
    RepositoryCommit=$(git -C "$source" rev-parse HEAD)
    export RepositoryCommit
fi
mkdir "$3"
output=$(CDPATH='' cd -- "$3" && pwd)
trap 'printf "%s\n" "$?" > "$output/exit-code.txt"' EXIT

export DuAutoMapperCandidate=true
build_version=$version
if [ "$local_pack" = true ] || [ "$stable_pack" = true ]; then
    (
        set -x
        printf 'UTC '
        date -u '+%Y-%m-%dT%H:%M:%SZ'
        printf '工作目录 %s\n源码目录 %s\n版号 %s\n参考包 %s\n输出目录 %s\n' "$PWD" "$source" "$version" "$reference" "$output"
    ) > "$output/inputs.txt" 2>&1
    if [ "$local_pack" = true ]; then
        python3 "$scripts/local-source-state.py" "$source" > "$output/source-state.json"
        source_hash=$(shasum -a 256 "$output/source-state.json")
        build_version="$version+source.${source_hash%% *}"
    else
        printf '%s\n' "$RepositoryCommit" > "$output/source-commit.txt"
        git -C "$source" rev-parse "$RepositoryCommit^{tree}" > "$output/source-tree.txt"
    fi
    (
        set -x
        sh "$scripts/verify-release.sh" "$output/apicompat" "$reference" "$build_version"
    ) > "$output/verify.log" 2>&1
else
    sh "$scripts/verify-release.sh" "$output/apicompat" "$reference" "$build_version"
fi
cd "$output/apicompat"
export DOTNET_CLI_HOME="$PWD/dotnet-home"
export NUGET_PACKAGES="$PWD/packages"
export NUGET_HTTP_CACHE_PATH="$PWD/http-cache"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_CLI_UI_LANGUAGE=en MSBUILDDISABLENODEREUSE=1
export DOTNET_ROLL_FORWARD=Major
dotnet_command=${API_COMPAT_DOTNET:-dotnet}
mkdir "$output/feed" "$output/symbols"
if [ "${DuR4Pack:-}" = true ] || [ "${DuR5Pack:-}" = true ] || [ "$stable_pack" = true ]; then
    if [ "$stable_pack" = false ]; then
        printf '%s\n' "$RepositoryCommit" > "$output/source-commit.txt"
    fi
    set -- "-p:ArtifactsPath=$output/apicompat/artifacts" "-p:RepositoryCommit=$RepositoryCommit"
elif [ "$local_pack" = true ]; then
    export NUGET_PLUGINS_CACHE_PATH="$PWD/plugins-cache"
    set -- "-p:ArtifactsPath=$output/apicompat/artifacts"
else
    set --
fi
(
    set -x
    "$dotnet_command" pack "$project" -c Release --no-build --no-restore \
        "-p:MinVerVersionOverride=$build_version" -o "$output/feed" "-bl:$output/pack.binlog" "$@"
) > "$output/pack.log" 2>&1
if [ "$local_pack" = true ]; then
    python3 "$scripts/local-source-state.py" "$source" > "$output/source-state-after.json"
    if ! cmp -s "$output/source-state.json" "$output/source-state-after.json"; then
        printf '源码输入在打包期间发生变化，归档未通过验收。\n' >&2
        exit 1
    fi
fi
if [ "$stable_pack" = true ]; then
    check_clean
    if [ "$(git -C "$source" rev-parse HEAD)" != "$RepositoryCommit" ]; then
        printf '生产提交在打包期间发生变化，归档未通过验收。\n' >&2
        exit 1
    fi
fi
mv "$output/feed/Du.AutoMapper.$version.snupkg" "$output/symbols/"
shasum -a 256 "$output/feed/Du.AutoMapper.$version.nupkg" "$output/symbols/Du.AutoMapper.$version.snupkg" > "$output/packages.sha256"
