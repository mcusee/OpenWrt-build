#!/bin/bash
set -euo pipefail

# 通用哈希修复函数：fix_hash <Makefile路径> <旧哈希> <新哈希>
fix_hash() {
  local makefile="$1"
  local old_hash="$2"
  local new_hash="$3"

  if [ ! -f "$makefile" ]; then
    echo ">>> [fix-packages] 跳过（文件不存在）: ${makefile}"
    return 0
  fi

  if grep -q "$new_hash" "$makefile"; then
    echo ">>> [fix-packages] 已修复，跳过: ${makefile}"
    return 0
  fi

  if ! grep -q "$old_hash" "$makefile"; then
    echo ">>> [fix-packages] 未发现旧哈希（上游可能已更新），跳过: ${makefile}"
    return 0
  fi

  sed -i "s/${old_hash}/${new_hash}/g" "$makefile"
  if grep -q "$new_hash" "$makefile"; then
    echo ">>> [fix-packages] 已更新哈希: ${makefile}"
  else
    echo ">>> [fix-packages] ERROR: 替换失败: ${makefile}" >&2
    exit 1
  fi
}

echo "========================================"
echo "执行临时修复脚本 fix-packages.sh"
echo "========================================"

# 1. immortalwrt/packages commit ea985e80: rust-bindgen 0.72.1 vendor tarball PKG_HASH 错误
fix_hash \
  "feeds/packages/devel/rust-bindgen/Makefile" \
  "1ef001604bbca1bad7455df179c470239c944392fe44c3f172baf7981938606e" \
  "272d2cb43e29ba1a8b8a506e849f72063e9bcf703b09fe6d44f05d9bbce22b00"

# 2. shadowsocks-rust 1.24.0 vendor tarball PKG_HASH drift
fix_hash \
  "feeds/packages/net/shadowsocks-rust/Makefile" \
  "27ab5b2afac5dbd037e08767efada6ca38a6a64e72ce05358f7ca7fe9e4ca895" \
  "542396b6facd6af130920fe792a57df2c6d8be08e5eadcf5e87806ee4d6c30f9"

# 以后有其他包要修哈希，照下面格式往下加就行：
# fix_hash \
#   "feeds/packages/路径/Makefile" \
#   "旧哈希" \
#   "新哈希"

echo "========================================"
echo "fix-packages.sh 执行完成"
echo "========================================"