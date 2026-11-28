# TWRP 移植 — ZTE 7551N / P720S15（UMS9620 / T760）

> 状态：**设备树骨架已就绪，等待构建环境**
> 最后更新：2026-11-28

## 一、设备事实（已实测采集）

| 项目 | 值 | 来源 |
|---|---|---|
| 平台 | `ums9620`（展讯 T760） | `ro.board.platform` |
| 硬件 | `ums9620_2h10` | `ro.boot.hardware` |
| 机型 | `P720S15` / 7551N | `ro.product.device` |
| 系统 | Android 13（SDK 33） | `ro.build.version.*` |
| 屏幕 | 720 × 1612，320 dpi | `wm size` / `wm density` |
| 内核 | 5.4.276-android12-9-gfacbada4dc1c | `uname -a` |
| SELinux | Enforcing | `getenforce` |
| 内核配置 | `/proc/config.gz` 可读（6520 项） | 已导出 `kconfig.txt` |

### 内核关键能力

| 配置 | 值 | 影响 |
|---|---|---|
| `CONFIG_FB` | **未启用** | ⚠️ 没有 fbdev，TWRP 只能走 DRM |
| `CONFIG_DRM` + MIPI-DSI | 启用 | 显示可用，但需要 DRM 后端 |
| `CONFIG_TOUCHSCREEN_FTS_V4_1` | 内建 | ✅ 触摸驱动在内核里 |
| `CONFIG_TOUCHSCREEN_OMNIVISION_TCM` | 内建 | ✅ |
| `CONFIG_USB_GADGET` / `CONFIGFS` | 启用 | ✅ recovery 里能跑 adb |
| `CONFIG_EXT4_FS` / `F2FS` / `EROFS` | 启用 | ✅ 能挂载所有分区 |
| `CONFIG_CRYPTO_XTS` | 启用 | ✅ 支持 FBE 解密 |
| `CONFIG_DM_VERITY` | 启用 | ✅ |

### 分区结构（关键差异）

- **没有 `recovery` 分区** → 只能把 recovery 打进 `boot` 的 ramdisk（`BOARD_USES_RECOVERY_AS_BOOT`）
- A/B 双槽，`super` 动态分区（6368 MB）
- 动态分区：`system system_ext vendor product odm vendor_dlkm`
- `/data` 为 **f2fs + FBE**（aes-256-xts，key 在 `/metadata/vold/`）

## 二、已完成

- [x] 采集设备全部硬件/分区信息
- [x] 导出内核配置 `kconfig.txt`
- [x] 拉取真实 `fstab.ums9620_2h10`
- [x] 从 `boot_a` 提取原厂内核 → `prebuilt/kernel`（38,611,456 字节，SHA256 `B5B745AC29D696B3…`）
- [x] 编写设备树骨架：`BoardConfig.mk` / `recovery.fstab` / `twrp_P720S15.mk` / `device.mk` / `AndroidProducts.mk`

## 三、阻塞项（需要处理）

1. **WSL2 未安装，且当前无管理员权限**
   → 需在**管理员 PowerShell** 执行：
   ```powershell
   wsl --install -d Ubuntu
   ```
   然后重启，首次启动设置用户名密码。

2. **磁盘空间不足**
   - 当前：C: 21 GB 可用，D: 45.4 GB 可用
   - TWRP 12.1 最小 manifest：源码约 30 GB + 编译产物约 15-20 GB
   - **需要约 55-60 GB 连续空间**
   → 建议清理 D 盘，或准备一块移动硬盘

## 四、构建步骤（环境就绪后）

```bash
# 1. 依赖
sudo apt update
sudo apt install -y git python3 curl openjdk-11-jdk \
    bc bison build-essential ccache flex g++-multilib \
    gcc-multilib gnupg gperf imagemagick lib32ncurses5-dev \
    lib32readline-dev lib32z1-dev libelf-dev liblz4-tool \
    libsdl1.2-dev libssl-dev libxml2 libxml2-utils lzop \
    pngcrush rsync schedtool squashfs-tools xsltproc zip zlib1g-dev

# 2. repo
mkdir -p ~/bin && curl https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod a+x ~/bin/repo && export PATH=~/bin:$PATH

# 3. 源码（TWRP 12.1）
mkdir -p ~/twrp && cd ~/twrp
repo init --depth=1 -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git -b twrp-12.1
repo sync -j8 --force-sync --no-clone-bundle --no-tags

# 4. 放入设备树
cp -r /mnt/d/.../twrp/device/zte ~/twrp/device/zte

# 5. 编译
export ALLOW_MISSING_DEPENDENCIES=true
. build/envsetup.sh
lunch twrp_P720S15-eng
mka recoveryimage -j16
```

产物：`out/target/product/P720S15/recovery.img`

## 五、刷入与测试

因为**没有 recovery 分区**，只能替换 `boot`：

```bat
:: BROM 模式刷入（手机开机进不了系统时也能救）
spd_dump ... exec w boot_a ..\recovery.img reset
```

- 开机直接进入 TWRP（因为 ramdisk 被换掉了）
- **想回安卓**：刷回 `boot_a_root.img`
- 全程有备份，砖了能救

## 六、预期风险与迭代点

| 风险 | 说明 | 应对 |
|---|---|---|
| **黑屏** | 内核无 fbdev，DRM 后端未适配 | 串口日志（`console=ttyS1`）+ adb 抓 logcat |
| 触摸不工作 | 驱动内建但需要正确的 input 设备节点 | 改 `TW_INPUT_BLACKLIST` / 检查 `/dev/input/event*` |
| 挂载失败 | 动态分区需要 `libdm` 正确识别 | 检查 `super` 元数据，必要时手动 `dm-linear` |
| /data 解密失败 | FBE key 在 metadata | 先做"不解密也能刷分区"的版本 |
| 启动即卡死 | recovery ramdisk 与 LK 的 cmdline 不匹配 | 对比原厂 ramdisk 的 init.rc |

## 七、当前判断

- **技术可行**：内核能力齐（DRM 显示 + 内建触摸 + USB gadget + 全文件系统）
- **难度**：无同平台参考设备树，需要从零迭代
- **预计**：环境就绪后，首版编译 1 天；调通显示/触摸/挂载需多轮刷机测试
