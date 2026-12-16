#!/bin/sh
set -eu

usage() {
    echo "Usage: sh deploy/build-function.sh [--arch amd64|aarch64|multi]"
}

arch=amd64
case "$#" in
    0) ;;
    1)
        case "$1" in
            -h|--help) usage; exit 0 ;;
            --arch=*) arch=${1#--arch=} ;;
            *) usage >&2; exit 2 ;;
        esac
        ;;
    2)
        if [ "$1" != "--arch" ]; then
            usage >&2
            exit 2
        fi
        arch=$2
        ;;
    *) usage >&2; exit 2 ;;
esac

case "$arch" in
    amd64|aarch64|multi) ;;
    *) echo "Unsupported architecture: $arch" >&2; usage >&2; exit 2 ;;
esac

deploy_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT

cd "$deploy_dir/../src"

build_binary() {
    output="$build_dir/$2"
    CGO_ENABLED=0 GOOS=linux GOARCH="$1" GOAMD64=v1 GOARM64=v8.0 \
        go build -mod=readonly -buildvcs=false -trimpath -ldflags='-s -w' -o "$output" .
    chmod 0755 "$output"
    TZ=UTC touch -t 198001010000 "$output"
}

case "$arch" in
    amd64)
        build_binary amd64 func
        set -- func
        ;;
    aarch64)
        build_binary arm64 func
        set -- func
        ;;
    multi)
        build_binary amd64 fn-arch-x86/func
        build_binary arm64 fn-arch-arm/func
        set -- fn-arch-x86/func fn-arch-arm/func
        ;;
esac

cd "$build_dir"
TZ=UTC zip -q -X function.zip "$@"

# OCI direct uploads accept archives up to 25 MB.
if [ "$(wc -c < function.zip)" -gt 25000000 ]; then
    echo "function.zip exceeds the OCI direct upload limit of 25 MB" >&2
    exit 1
fi

mv function.zip "$deploy_dir/function.zip"
echo "Built $deploy_dir/function.zip"
