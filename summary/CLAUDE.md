# CLAUDE.md — COMSOL/WavEDA 联合仿真项目

> **项目根目录**: `L:\COMSOL_prj\script_control_prg\week3`

## 项目概述

利用 MATLAB GUI 脚本实现对 COMSOL 和 WavEDA 两个电磁仿真软件的**自动化控制、参数化扫描、结果对比**。同时提供 WavEDA 工程文件(.tsp)到 COMSOL 工程文件(.mph)的一键迁移工具。

## 软件环境

| 工具 | 路径 / 版本 |
|------|------------|
| **MATLAB** | 需安装 COMSOL LiveLink for MATLAB |
| **COMSOL** | 通过 `mphload` / `mphglobal` 等 API 控制 |
| **WavEDA** | `L:\ruanjian\waveda\WavEDA.exe` (命令行 `"WavEDA.exe" "script=xxx.xml"` 方式调用) |
| **Python** | 仅 `waveda2comsol.m` 的 Python 解析模式需要, MATLAB 模式不需要 |

## 核心脚本一览

| 文件 | 功能 | 状态 |
|------|------|------|
| `waveda_gui_standalone.m` | WavEDA 独立仿真 GUI | ✅ 完成 |
| `universal_gui.m` | COMSOL 独立仿真 GUI | ✅ 完成 |
| `waveda2comsol.m` | WavEDA .tsp → COMSOL .mph 迁移 | ✅ 完成 |
| `comparison_gui_final.m` | COMSOL vs WavEDA 对比仿真 GUI (v5) | 🔧 完善中 |
| `comparison_gui.m` | 对比仿真 GUI (v4, 旧版) | 📦 存档 |

## 开发约定

### MATLAB GUI 模式
- 使用 `uifigure` (App Designer 风格, 非 GUIDE)
- 所有 UI 组件和回调函数写在**单个 .m 文件**内 (独立运行, 无外部依赖)
- 布局基准: 窗口 1280×800 或 1360×860, 使用像素绝对定位
- 状态结构体 `S` 承载所有共享数据

### WavEDA 调用方式
- 生成临时 XML 脚本文件 → 通过 `system("WavEDA.exe" "script=xxx.xml")` 执行
- WavEDA 导出 S 参数数据到文本文件 (port_data.txt) → MATLAB 读取并绘图
- 仿真前需删除 `.lock` 锁文件

### COMSOL 调用方式
- 通过 COMSOL LiveLink API: `mphload`, `mphglobal`, `model.param.set/get`, `model.study.run`
- 参数扫描前需清除已有解: `model.sol('sol1').feature().remove('v1')`

### TSP 文件解析
- 优先使用 MATLAB `xmlread` (处理标准 XML)
- 失败时回退到 `regexp` 正则匹配 (处理尾部有垃圾数据的 TSP)
- `waveda2comsol.m` 额外支持 Python `waveda-tsp-parser` 解析

## 测试数据

| 测试器件 | 类型 | TSP 路径 |
|----------|------|----------|
| dipole | 偶极子天线 | `dipole_1/` `dipole_2/` `dipole_3/` |
| micro_patch | 微带贴片天线 | `micro_patch/` `micro_patch_2/` `micro_patch_3/` `micro_patch_4/` `micro_patch_5/` |

## 当前工作重点

完善 `comparison_gui_final.m` 对比仿真脚本, 具体见下方"对比脚本待完善功能"。

## 对比脚本待完善功能

1. **P2 + 额外参数扫描** — COMSOL 扫参目前只支持 P1, 需要像 WavEDA 扫参一样支持 P2 和额外参数行
2. **扫参进度条** — COMSOL 扫参缺少进度条更新
3. **COMSOL 扫参错误处理** — 目前逐点扫描时单点失败会跳过但无日志
4. **联合扫参** — 当前联合仿真只跑单次, 尚未支持双软件同步扫参对比
5. **对比 Tab 增强** — 可增加带宽对比 (如 -10dB 带宽)、VSWR 对比等指标
6. **结果持久化** — 目前数据仅存在内存, 关闭 GUI 后丢失
7. **频点对齐** — COMSOL 和 WavEDA 频点可能不同, 对比时需要插值对齐 (当前仅 ΔS11 做了插值)
