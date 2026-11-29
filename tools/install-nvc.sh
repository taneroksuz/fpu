#!/bin/bash
set -e

sudo apt-get -y install git build-essential automake autoconf flex check llvm-dev pkg-config zlib1g-dev libdw-dev libffi-dev libzstd-dev

if [ -d "$BASEDIR/tools/nvc" ]; then
  rm -rf $BASEDIR/tools/nvc
fi

git clone https://github.com/nickg/nvc.git $BASEDIR/tools/nvc

cd $BASEDIR/tools/nvc

./autogen.sh

mkdir build

cd build

../configure --prefix=/usr/local

make -j$(nproc)
sudo make install
