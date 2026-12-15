#!/bin/sh
set -eu

deploy_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT

cd "$deploy_dir/../src"
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 GOAMD64=v1 \
    go build -mod=readonly -buildvcs=false -trimpath -ldflags='-s -w' -o "$build_dir/func" .

cd "$build_dir"
chmod 0755 func
TZ=UTC touch -t 198001010000 func
TZ=UTC zip -q -X function.zip func

# OCI direct uploads accept archives up to 25 MB.
if [ "$(wc -c < function.zip)" -gt 25000000 ]; then
    echo "function.zip exceeds the OCI direct upload limit of 25 MB" >&2
    exit 1
fi

mv function.zip "$deploy_dir/function.zip"
echo "Built $deploy_dir/function.zip"
