#!/bin/bash
set -e

BUILD=${BUILD:-$(cd "$(dirname "$0")/.." && pwd)/build}
mkdir -p "$BUILD/tools"

sudo apt-get -y install git build-essential make

if [ -d "$BUILD/tools/berkeley-softfloat-3" ]
then
  rm -rf $BUILD/tools/berkeley-softfloat-3
fi

if [ -d "$BUILD/tools/berkeley-testfloat-3" ]
then
  rm -rf $BUILD/tools/berkeley-testfloat-3
fi

git clone https://github.com/ucb-bar/berkeley-softfloat-3.git $BUILD/tools/berkeley-softfloat-3
git clone https://github.com/ucb-bar/berkeley-testfloat-3.git $BUILD/tools/berkeley-testfloat-3

cd $BUILD/tools/berkeley-softfloat-3/build/Linux-x86_64-GCC
make -j$(nproc)

cd $BUILD/tools/berkeley-testfloat-3/build/Linux-x86_64-GCC
make -j$(nproc)

sudo mv -t /usr/local/bin testfloat testfloat_gen testfloat_ver testsoftfloat timesoftfloat

sudo chmod +x /usr/local/bin/testfloat
sudo chmod +x /usr/local/bin/testfloat_gen
sudo chmod +x /usr/local/bin/testfloat_ver
sudo chmod +x /usr/local/bin/testsoftfloat
sudo chmod +x /usr/local/bin/timesoftfloat
