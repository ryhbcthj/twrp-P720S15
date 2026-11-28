#!/bin/bash
# 本地 Linux 构建脚本（有 Linux 环境时用；Windows 请用 GitHub Actions）
set -e
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL=C

SRC=~/twrp
DEVICE_DIR="$(cd "$(dirname "$0")" && pwd)/device/zte/P720S15"

mkdir -p $SRC && cd $SRC
if [ ! -d .repo ]; then
  repo init --depth=1 -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git -b twrp-12.1
  repo sync -j8 --force-sync --no-clone-bundle --no-tags
fi

mkdir -p $SRC/device/zte
rm -rf $SRC/device/zte/P720S15
cp -r "$DEVICE_DIR" $SRC/device/zte/

source build/envsetup.sh
lunch twrp_P720S15-eng
mka recoveryimage -j$(nproc)

echo "产物:"
ls -lh out/target/product/P720S15/recovery*.img