#!/bin/bash
set -e

BUILD=${BUILD:-$(cd "$(dirname "$0")/.." && pwd)/build}
mkdir -p "$BUILD/tools"

sudo apt-get -y install git build-essential automake autoconf flex check llvm-dev pkg-config zlib1g-dev libdw-dev libffi-dev libzstd-dev

if [ -d "$BUILD/tools/nvc" ]; then
  rm -rf $BUILD/tools/nvc
fi

git clone https://github.com/nickg/nvc.git $BUILD/tools/nvc

cd $BUILD/tools/nvc

./autogen.sh

mkdir build

cd build

../configure --prefix=/usr/local

make -j$(nproc)
sudo make install
