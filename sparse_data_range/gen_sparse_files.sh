#!/bin/bash
#
# create_sparse_files.sh
# 生成 8 种不同空洞分布及特殊大小的文件示例
#
# 前置知识：
#   - 稀疏文件中未被实际写入数据的区域称为"空洞"(hole)，不占用磁盘块。
#   - dd 的 seek=N 跳过 N 个 bs 块再写，跳过部分即为空洞。
#   - truncate -s 扩展文件大小时，扩展部分也是空洞。
#
# 使用方法：
#   chmod +x create_sparse_files.sh
#   ./create_sparse_files.sh
#
# 查看稀疏效果：
#   ls -ls    →  第一列是实际占用块数，第六列是逻辑大小
#   filefrag -v <file>  →  查看 extent 分布（需要 e2fsprogs）

set -euo pipefail

OUTDIR="sparse_demo"
mkdir -p "$OUTDIR"
cd "$OUTDIR"

echo "============================================"
echo " 稀疏文件及特殊文件生成脚本"
echo " 输出目录: $(pwd)"
echo "============================================"

# -------------------------------------------------------
# 1. 整个文件都是稀疏文件（全部是空洞）
#    逻辑大小 8192 字节，但不分配任何磁盘块
# -------------------------------------------------------
echo "[1/8] 生成: 整个文件都是空洞 (sparse_all_hole.img)"
truncate -s 8192 "sparse_all_hole.img"

# -------------------------------------------------------
# 2. 文件开头部分是空洞
#    前 4096 字节为空洞，后 4096 字节写入实际数据
# -------------------------------------------------------
echo "[2/8] 生成: 开头部分是空洞 (sparse_hole_at_head.img)"
: > "sparse_hole_at_head.img"                                # 清空/创建
# seek=8 跳过 8×512=4096 字节，形成头部空洞
dd if=/dev/zero bs=512 count=8 seek=8 \
   of="sparse_hole_at_head.img" conv=notrunc 2>/dev/null

# -------------------------------------------------------
# 3. 文件末尾部分是空洞
#    先写入 4096 字节数据，再 truncate 扩展到 8192 字节
#    后 4096 字节为空洞
# -------------------------------------------------------
echo "[3/8] 生成: 末尾部分是空洞 (sparse_hole_at_tail.img)"
dd if=/dev/zero bs=512 count=8 \
   of="sparse_hole_at_tail.img" 2>/dev/null
truncate -s 8192 "sparse_hole_at_tail.img"

# -------------------------------------------------------
# 4. 文件中间和末尾均有空洞
#    [0-4095]    写入数据
#    [4096-8191]  空洞（中间）
#    [8192-12287] 写入数据
#    [12288-16383] 空洞（末尾）
# -------------------------------------------------------
echo "[4/8] 生成: 中间和末尾均有空洞 (sparse_hole_mid_and_tail.img)"
: > "sparse_hole_mid_and_tail.img"
# 第一段数据：offset 0
dd if=/dev/zero bs=512 count=8 \
   of="sparse_hole_mid_and_tail.img" conv=notrunc 2>/dev/null
# seek=16 → offset 8192，第二段数据（跳过中间空洞）
dd if=/dev/zero bs=512 count=8 seek=16 \
   of="sparse_hole_mid_and_tail.img" conv=notrunc 2>/dev/null
# 扩展到 16384，末尾形成空洞
truncate -s 16384 "sparse_hole_mid_and_tail.img"

# -------------------------------------------------------
# 5. 文件中间是空洞
#    [0-4095]    写入数据
#    [4096-8191]  空洞
#    [8192-12287] 写入数据
# -------------------------------------------------------
echo "[5/8] 生成: 中间是空洞 (sparse_hole_in_middle.img)"
: > "sparse_hole_in_middle.img"
# 第一段数据
dd if=/dev/zero bs=512 count=8 \
   of="sparse_hole_in_middle.img" conv=notrunc 2>/dev/null
# seek=16 → offset 8192，跳过 4096 字节空洞
dd if=/dev/zero bs=512 count=8 seek=16 \
   of="sparse_hole_in_middle.img" conv=notrunc 2>/dev/null

# -------------------------------------------------------
# 6. 文件中间有多个空洞
#    [0-4095]     数据块 A
#    [4096-8191]   空洞 1
#    [8192-12287]  数据块 B
#    [12288-16383]  空洞 2
#    [16384-20479]  数据块 C
# -------------------------------------------------------
echo "[6/8] 生成: 中间有多个空洞 (sparse_multi_holes_in_middle.img)"
: > "sparse_multi_holes_in_middle.img"
# 数据块 A：offset 0
dd if=/dev/zero bs=512 count=8 \
   of="sparse_multi_holes_in_middle.img" conv=notrunc 2>/dev/null
# 数据块 B：seek=16 → offset 8192（中间空洞 1）
dd if=/dev/zero bs=512 count=8 seek=16 \
   of="sparse_multi_holes_in_middle.img" conv=notrunc 2>/dev/null
# 数据块 C：seek=32 → offset 16384（中间空洞 2）
dd if=/dev/zero bs=512 count=8 seek=32 \
   of="sparse_multi_holes_in_middle.img" conv=notrunc 2>/dev/null

# -------------------------------------------------------
# 7. 文件中间有多个空洞 + 合并头部空洞（情况2）和尾部空洞（情况3）
#    [0-4095]      空洞（头部）
#    [4096-8191]   数据块 A
#    [8192-12287]   空洞 1（中间）
#    [12288-16383]  数据块 B
#    [16384-20479]  空洞 2（中间）
#    [20480-24575]  数据块 C
#    [24576-28671]  空洞（尾部）
# -------------------------------------------------------
echo "[7/8] 生成: 多个中间空洞+头部空洞+尾部空洞 (sparse_complex.img)"
: > "sparse_complex.img"
# 数据块 A：seek=8 → offset 4096（头部空洞）
dd if=/dev/zero bs=512 count=8 seek=8 \
   of="sparse_complex.img" conv=notrunc 2>/dev/null
# 数据块 B：seek=24 → offset 12288（中间空洞 1）
dd if=/dev/zero bs=512 count=8 seek=24 \
   of="sparse_complex.img" conv=notrunc 2>/dev/null
# 数据块 C：seek=40 → offset 20480（中间空洞 2）
dd if=/dev/zero bs=512 count=8 seek=40 \
   of="sparse_complex.img" conv=notrunc 2>/dev/null
# 扩展到 28672 字节，形成尾部空洞
truncate -s 28672 "sparse_complex.img"

# -------------------------------------------------------
# 8. 大小为 0 的文件
#    逻辑大小和磁盘占用均为 0，无数据也无空洞
# -------------------------------------------------------
echo "[8/8] 生成: 大小为0的文件 (empty_file.img)"
: > "empty_file.img"

# -------------------------------------------------------
# 输出结果摘要
# -------------------------------------------------------
echo ""
echo "============================================"
echo " 生成完成！结果摘要："
echo "============================================"
echo ""
echo "文件布局（D=数据块, H=空洞, 每格=4096字节）："
echo ""
echo "  1. sparse_all_hole.img          [HH]              (全空洞)"
echo "  2. sparse_hole_at_head.img      [H][D]            (头空洞)"
echo "  3. sparse_hole_at_tail.img      [D][H]            (尾空洞)"
echo "  4. sparse_hole_mid_and_tail.img [D][H][D][H]      (中+尾空洞)"
echo "  5. sparse_hole_in_middle.img    [D][H][D]         (中间空洞)"
echo "  6. sparse_multi_holes_in_middle [D][H][D][H][D]   (多个中间空洞)"
echo "  7. sparse_complex.img           [H][D][H][D][H][D][H] (全组合)"
echo "  8. empty_file.img               []                (大小=0)"
echo ""
echo "详细信息 (ls -ls):"
echo "  第一列 = 实际磁盘块占用(KB)，第六列 = 逻辑文件大小"
echo "-----------------------------------------------------------"
ls -ls --block-size=K *.img
echo ""

# 如果系统有 filefrag，打印 extent 详情
if command -v filefrag &>/dev/null; then
    echo "Extent 详情 (filefrag -v):"
    echo "-----------------------------------------------------------"
    for f in *.img; do
        echo ""
        echo ">>> $f"
        filefrag -v "$f" 2>/dev/null || echo "  (无法获取 extent 信息)"
    done
else
    echo "提示: 安装 e2fsprogs 后可用 filefrag -v 查看 extent 分布"
fi

echo ""
echo "提示: 使用 'cp --sparse=always' 可保留稀疏属性复制文件"
echo "      使用 'tar -S' 可在归档时保留稀疏属性"