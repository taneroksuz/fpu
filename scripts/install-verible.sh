#!/bin/bash
set -e

BUILD=${BUILD:-$(cd "$(dirname "$0")/.." && pwd)/build}
mkdir -p "$BUILD/tools"

sudo apt-get update

sudo apt-get install -y curl tar

URL=$(curl -s https://api.github.com/repos/chipsalliance/verible/releases/latest | grep browser_download_url | grep linux-static-x86_64.tar.gz | cut -d '"' -f 4)
curl -L -o $BUILD/tools/verible.tar.gz "$URL"

mkdir -p $BUILD/tools/verible/
tar -xzf $BUILD/tools/verible.tar.gz -C $BUILD/tools/verible --strip-components=1

sudo cp -r $BUILD/tools/verible/bin/* /usr/local/bin/