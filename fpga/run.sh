#!/bin/bash
#
# Implements the core for an FPGA board and prints its resources. Runs from
# any directory on Linux, and on WSL with the Windows installation of the tools.
#
#   fpga/run.sh vivado|quartus [variant ...]
#
# All variants of fpga/config.tcl are built when none is given. Reports go to
# build/fpga/<tool>/<variant>/. The Windows tools cannot keep their projects on
# the WSL share, there the reports go to %LOCALAPPDATA%\<project>\fpga\<tool>\.
#
# Environment: VIVADO and QUARTUS_SH override the tool commands, FPGA_BUILD
# overrides the directory of the reports.

set -e

usage() {
  echo "usage: $0 vivado|quartus [variant ...]" >&2
  exit 2
}

# the Linux command when it exists, otherwise the one of Windows
find_tool() {
  local NAME
  for NAME in "$@"; do
    if command -v "$NAME" > /dev/null; then
      command -v "$NAME"
      return
    fi
  done
  echo "$1 is not on PATH" >&2
  return 1
}

TOOL=$1
case "$TOOL" in
  vivado|quartus) shift ;;
  *) usage ;;
esac

FPGA=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(dirname "$FPGA")
SCRIPT=$FPGA/$TOOL/synthesis.tcl

case "$TOOL" in
  vivado)
    COMMAND=${VIVADO:-$(find_tool vivado vivado.bat)}
    # PATH of WSL also finds the Linux launcher inside the Windows installation
    if [[ "$COMMAND" == /mnt/* && -f "$COMMAND.bat" ]]; then
      COMMAND=$COMMAND.bat
    fi
    ;;
  quartus)
    COMMAND=${QUARTUS_SH:-$(find_tool quartus_sh quartus_sh.exe)}
    ;;
esac

BUILD=$ROOT/build/fpga/$TOOL
RUN=("$COMMAND")
case "$COMMAND" in
  *.bat|*.exe)
    if [ -z "$FPGA_BUILD" ]; then
      LOCAL=$(cd /mnt/c && cmd.exe /c "echo %LOCALAPPDATA%" 2> /dev/null | tr -d '\r')
      BUILD=$(wslpath -u "$LOCAL")/$(basename "$ROOT")/fpga/$TOOL
    fi
    if [[ "$COMMAND" == *.bat ]]; then
      RUN=(cmd.exe /c "$(wslpath -w "$COMMAND")")
    fi
    ;;
esac
BUILD=${FPGA_BUILD:-$BUILD}

mkdir -p "$BUILD"
cd "$BUILD"
echo "build directory: $BUILD"

BUILD_ARG=$BUILD
case "$COMMAND" in
  *.bat|*.exe)
    SCRIPT=$(wslpath -m "$SCRIPT")
    BUILD_ARG=$(wslpath -m "$BUILD")
    ;;
esac

rm -f summary.txt
case "$TOOL" in
  vivado)
    "${RUN[@]}" -nojournal -log vivado.log -mode batch -source "$SCRIPT" -tclargs "$BUILD_ARG" "$@"
    ;;
  quartus)
    "${RUN[@]}" -t "$SCRIPT" "$BUILD_ARG" "$@"
    ;;
esac
