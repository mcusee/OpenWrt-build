#!/bin/bash
set -e

# ========== 强制链接 UPX ==========
mkdir -p staging_dir/host/bin
if command -v upx >/dev/null 2>&1; then
  ln -sf $(which upx) staging_dir/host/bin/upx
  echo "UPX 已链接到 staging_dir/host/bin/upx"
  staging_dir/host/bin/upx --version || true
else
  echo "警告: 系统未找到 upx，请确认已安装 upx-ucl"
fi
# ==================================
echo "========================================="
echo "开始执行 DIY 自定义脚本"
echo "========================================="
echo >> feeds.conf.default
echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default

echo "=============== 安装软件！==============="
./scripts/feeds update -a
./scripts/feeds install -a
echo "=============== 安装完成！==============="

echo "========================================"
echo "清理不需要的插件"
echo "========================================"
echo "→ 清理 feeds/ 下的源目录..."

#rm -rf feeds/packages/net/adguardhome
rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/luci/applications/luci-app-argon-config
rm -rf feeds/luci/applications/luci-app-passwall
rm -rf feeds/luci/applications/luci-app-passwall2
#rm -rf feeds/luci/applications/luci-app-openclash
echo "→ 清理索引 package/feeds/ 下的软链接..."

#rm -rf package/feeds/packages/adguardhome
rm -rf package/feeds/luci/luci-theme-argon
rm -rf package/feeds/luci/luci-app-argon-config
rm -rf package/feeds/luci/luci-app-passwall
rm -rf package/feeds/luci/luci-app-passwall2
#rm -rf package/feeds/luci/luci-app-openclash
echo "============= 清理索引完成！============="

echo "==============================="
echo "添加插件"
echo "==============================="
mkdir -p package/clone_custom_packages
git clone https://github.com/fw876/helloworld.git package/clone_custom_packages/helloworld
git clone https://github.com/sbwml/luci-app-mosdns.git package/clone_custom_packages/luci-app-mosdns
git clone https://github.com/timsaya/openwrt-bandix-plus.git package/clone_custom_packages/openwrt-bandix-plus
git clone https://github.com/timsaya/luci-app-bandix-plus.git package/clone_custom_packages/luci-app-bandix-plus
git clone https://github.com/jerrykuku/luci-theme-argon.git package/clone_custom_packages/luci-theme-argon
git clone https://github.com/Openwrt-Passwall/openwrt-passwall.git package/clone_custom_packages/openwrt-passwall
git clone https://github.com/EasyTier/luci-app-easytier.git package/clone_custom_packages/luci-app-easytier
rm -rf package/clone_custom_packages/helloworld/mosdns
rm -rf feeds/packages/net/mosdns

echo "==============================="
echo "修复TTyd"
echo "==============================="
PATCH_DIR="feeds/packages/utils/ttyd/patches"
PATCH_FILE="${PATCH_DIR}/999-ttyd-libwebsockets-5.1-fix.patch"
MAKEFILE_PATH="feeds/packages/utils/ttyd/Makefile"

if [ -d "feeds/packages/utils/ttyd" ]; then
  if [ ! -f "$PATCH_FILE" ]; then
    mkdir -p "$PATCH_DIR"
    cat <<'EOF' > "$PATCH_FILE"
--- a/src/server.c
+++ b/src/server.c
@@ -610,7 +610,7 @@ int main(int argc, char **argv) {
     uv_signal_start(&signals[i], signal_cb, sig_nums[i]);
   }
 
-  lws_service(context, 0);
+  uv_run(server->loop, UV_RUN_DEFAULT);
 
   for (int i = 0; i < sig_count; i++) {
     uv_signal_stop(&signals[i]);
EOF
  fi

  # 如需同步将 PKG_RELEASE:=1 改为 PKG_RELEASE:=2，可保留下面这行；否则删掉即可
  if [ -f "$MAKEFILE_PATH" ]; then
    sed -i 's/^PKG_RELEASE:=1$/PKG_RELEASE:=2/' "$MAKEFILE_PATH"
  fi
fi


echo "==============================="
echo "添加插件"
echo "==============================="


echo "========================================"
echo "修改本地文件"
echo "========================================"
echo "修改默认IP"
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate

echo "设置默认主题为 argon"
# 使用 gi 标志，一个命令同时搞定大小写，且描述和依赖包名都换掉
sed -i "s/bootstrap/argon/gi" feeds/luci/collections/luci-light/Makefile
sed -i "s/bootstrap/argon/gi" feeds/luci/collections/luci-nginx/Makefile
sed -i "s/bootstrap/argon/gi" feeds/luci/collections/luci-layer2/Makefile

echo "修改固件品牌名称"
sed -i 's/ImmortalWrt/OpenWrt/g' package/base-files/files/bin/config_generate
sed -i 's/ImmortalWrt/OpenWrt/g' include/version.mk

echo "修改 x86 内核版本"
KERNEL=$1
sed -i "s/KERNEL_PATCHVER:=.*/KERNEL_PATCHVER:=${KERNEL}/" target/linux/x86/Makefile
echo "修改完成"

echo "========================================"
echo "克隆仓库到 OpenWrt-build 目录"
echo "========================================"
rm -rf studio
# 添加了 git clone 命令，并直接将仓库克隆到 studio 文件夹
git clone https://github.com/mcusee/OpenWrt-build.git studio
cp -f studio/icons/*.svg feeds/luci/modules/luci-base/htdocs/luci-static/resources/icons/
# 修正了提示信息，使其与 .svg 文件后缀匹配
echo "SVG 图标替换完成"

echo "下载 bg1.webp..."
wget -O package/clone_custom_packages/luci-theme-argon/htdocs/luci-static/argon/img/bg1.webp https://cdn.jsdelivr.net/gh/mcusee/OpenWrt-build@main/icons/bg1.webp
echo "替换完成"

wget -O .config https://raw.githubusercontent.com/mcusee/OpenWrt-build/refs/heads/main/Backup/ImmortalWrt/.config

echo "============================================="
echo "DIY 脚本执行完成"
echo "============================================="

echo "============================================="
echo "同步配置文件make defconfig"
echo "============================================="
make defconfig

echo "============================================="
echo "开始下载源码...开始下载源码...开始下载源码..."
echo "============================================="
# 临时关闭自动退出（只针对下载阶段）
set +e
success=0

for i in {1..5}; do
    echo "第 $i 次尝试下载..."
    
    make download -j8
    
    if [ $? -eq 0 ]; then
        echo "下载成功"
        success=1
        break
    fi

    echo "下载失败，清理损坏文件..."
    find ./dl -type f -size -1024c -delete
    
    echo "5 秒后重试..."
    sleep 5
done

# 恢复严格模式
set -e

# 如果 5 次都失败
if [ $success -ne 1 ]; then
    echo "下载多次失败，终止编译"
    exit 1
fi

echo "============================================="
echo "下载完成，开始编译..."
echo "============================================="
# 多线程编译，失败自动回退单线程详细模式
make -j4 || make -j1 V=s

echo "============================================="
echo "编 译 完 成 "
echo "============================================="
