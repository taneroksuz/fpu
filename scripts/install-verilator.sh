#!/bin/bash
set -e

BUILD=${BUILD:-$(cd "$(dirname "$0")/.." && pwd)/build}
mkdir -p "$BUILD/tools"

sudo apt-get -y install git help2man perl python3 make autoconf g++ flex bison ccache \
                        libgoogle-perftools-dev numactl perl-doc libfl2 libfl-dev \
                        zlib1g zlib1g-dev

if [ -d "$BUILD/tools/verilator" ]; then
  rm -rf $BUILD/tools/verilator
fi

git clone https://github.com/verilator/verilator.git $BUILD/tools/verilator

unset VERILATOR_ROOT

cd $BUILD/tools/verilator

git pull
git checkout stable

autoconf
./configure --prefix=/usr/local

make -j$(nproc)
sudo make install
