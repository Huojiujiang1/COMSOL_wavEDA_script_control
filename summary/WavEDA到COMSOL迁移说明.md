# WavEDA → COMSOL 工程迁移说明

> `waveda2comsol.m` — 一键将 WavEDA .tsp 转为 COMSOL .mph  

---

## 目录

1. [两种文件的角色](#1-两种文件的角色)
2. [脚本工作流程](#2-脚本工作流程)
3. [两种解析模式](#3-两种解析模式)
4. [自动化 vs 手动操作](#4-自动化-vs-手动操作)
5. [常见错误与解决](#5-常见错误与解决)
6. [批量转换](#6-批量转换)

---

## 1. 两种文件的角色

### .tsp 文件（WavEDA 工程）

包含**仿真设置的全部元信息**（不含网格/解）：

| 提取的内容 | XML 节点 | 示例 |
|-----------|----------|------|
| 参数变量 | `<variables><var name="l" expression="35"/></variables>` | l=35 |
| 材料属性 | `<material name="sub"><em-material EM-regular="3.38,0,1,0"/></material>` | εr=3.38 |
| 频段 | `<frequency-pulse type="freq-domain" start="1.3" end="1.7" step="0.01"/>` | 1.3~1.7 GHz |
| 端口 | `<lumped-port name="1" resistance="50"/>` | 50Ω |
| 几何定义 | `<solids><shape type="box"...>` | 参考信息（不直接用于导入） |

### .stp 文件（STEP 几何）

包含**3D 几何体的精确 CAD 数据**：
- 可以通过 `geom.create('imp1', 'Import')` 直接在 COMSOL 中加载
- 不需要在 COMSOL 里手动画任何几何体
- .stp 和 .tsp 在 WavEDA 导出时一起生成，放在同一目录

### 为什么两个都要

```
.tsp  → 提供仿真参数 (材料/频段/端口) ← waveda2comsol 自动解析
.stp  → 提供3D几何                ← waveda2comsol 自动导入
         └── 两者结合 → 完整 COMSOL 工程
```

---

## 2. 脚本工作流程

```
waveda2comsol('microstrip_patch_antenna.tsp')
    │
    ├── 阶段1: parseTSP() 解析 .tsp
    │   ├── 先试 Python 模式 (waveda-tsp-parser)
    │   └── 失败 → 回退 MATLAB 模式 (xmlread + regexp)
    │   输出: data struct (变量/材料/频段/端口/STP路径)
    │
    ├── 阶段2: buildModel(data) 构建 COMSOL 模型
    │   ├── 2a. param.set() 写入所有变量
    │   ├── 2b. geom.import(stpFile) 导入STP几何
    │   ├── 2c. material.create() 自动配置材料
    │   ├── 2d. physics.create('ewfd') + Port + PEC
    │   ├── 2e. FreeTet 网格
    │   ├── 2f. Frequency sweep 求解
    │   └── 2g. S参数绘图
    │
    ├── 保存 xxx_COMSOL.mph
    └── 打印手动操作清单
```

---

## 3. 两种解析模式

### Python 模式（推荐）

```matlab
model = waveda2comsol('xxx.tsp', 'python');
```

- 调用 `waveda-tsp-parser` Python 库（**零依赖，stdlib only**）
- 强大：解析几何形状、STEP 自动发现、变量数值求解
- **无需 pip install**：脚本自动将 `src/` 加入 `py.sys.path`

### MATLAB 模式（回退）

```matlab
model = waveda2comsol('xxx.tsp', 'matlab');
```

- 用 MATLAB 内置 `xmlread` + `regexp` 解析
- 更弱但不需要任何外部依赖
- 当 Python 不可用时自动回退

### 自动模式（默认）

```matlab
model = waveda2comsol('xxx.tsp');  % 先试 Python, 失败自动回退 MATLAB
```

---

## 4. 自动化 vs 手动操作

### 自动完成的

| 步骤 | 怎么做的 |
|------|----------|
| ✅ STP 几何导入 | 自动查找同目录 .stp/.step 文件 → `geom.import()` |
| ✅ 参数写入 | 遍历 `<var>` → `model.param.set(name, value)` |
| ✅ 材料配置 | 遍历 `<material>` → 提取 εr → `propertyGroup('def').set(...)` |
| ✅ 端口创建 | 遍历 `<lumped-port>` → `physics.create('port', 'Port', 2)` |
| ✅ 频段设置 | 遍历 `<frequency-pulse>` → `study.feature('freq').set('plist', ...)` |
| ✅ 网格 | `FreeTet` + `hauto=4` |
| ✅ 结果绘图 | S11/S21 全局表达式 |

### 需要手动完成的

| 步骤 | 原因 | 怎么做 |
|------|------|--------|
| ⚠ 端口边界选择 | STP 导入后边界号不可预测 | GUI 中点击端口面 → 设置窗口 → 边界选择 |
| ⚠ PEC 边界选择 | 接地板/贴片边界号不可预测 | 同上，点击 PEC 面 |
| ⚠ 材料域分配确认 | STP 导入后域号不可预测 | GUI 中确认 Air/介质各自选中的域 |
| ⚠ 求解 | 首次运行可能需调整网格 | 右键 Study 1 → 计算 |

### 为什么这些不能自动化

STP 导入后的域号和边界号**不是固定的**——每次导入都可能变化。这是 COMSOL API 的固有限制。但好消息是做完一次后，如果几何不改，边界号就不变，可以写入脚本。

---

## 5. 常见错误与解决

### 错误1：Python 库路径不对

```
错误: 无法解析名称 py.waveda_tsp_parser.TSPParser
```

**原因：** `py.sys.path` 中没有库的路径。

**解决：** 脚本已自动添加路径，无需手动操作。如果仍有问题，检查路径是否存在：
```matlab
ls L:/COMSOL_prj/script_control_prg/tsp_extract/waveda-tsp-parser(1)/waveda-tsp-parser/src/waveda_tsp_parser/
```
或直接改用 MATLAB 回退模式：
```matlab
model = waveda2comsol('xxx.tsp', 'matlab');
```

### 错误2：STP 文件未找到

```
⚠ 未找到STP — 几何需手动创建
```

**原因：** .stp 文件名与 .tsp 不匹配，或不在同一目录。

**解决：**
- 确保 .stp 和 .tsp 在同一文件夹
- 如果 STP 名称是 `micro_patch.stp` 而 TSP 是 `microstrip_patch_antenna.tsp`，脚本也会尝试模糊匹配
- 或手动指定：在 WavEDA 中重新导出 STP，确保命名一致

### 错误3：TSP XML 解析失败

```
xmlread 失败, 改用正则
Content is not allowed in trailing section
```

**原因：** TSP 文件在 `</project>` 后有垃圾数据（常见于 WavEDA 导出的 TSP）。

**解决：** 脚本会自动处理——先用 xmlread，失败后切掉尾部垃圾再解析，最后用 regexp 回退。三种机制确保总能提取到数据。

### 错误4：端口求解报 NaN

```
Undefined value found
```

**原因：** 端口边界未正确选择，或 Numeric 端口找不到波导模式。

**解决：**
1. 确认端口面选择正确（波导截面，非侧面）
2. 如果仍报错，改用 Lumped Port：
   - 改用 `ElectromagneticWaves` 物理场
   - Port 类型改为 `LumpedPort`
3. 细化端口面网格

### 错误5：材料属性报错

```
未定义波动方程所需的材料属性 "mur"
```

**原因：** 材料缺少必需的电磁属性。

**解决：** 脚本已自动设置 `relpermittivity`, `relpermeability`, `electricconductivity` 三项。如果仍有问题，在 GUI 中手动补全缺失属性。

---

## 6. 批量转换

```matlab
% 转换 wavEDA_example 下所有工程
base = 'L:/COMSOL_prj/script_control_prg/wavEDA_example';
dirs = dir(fullfile(base, '*', '*.tsp'));
for i = 1:length(dirs)
    tspFile = fullfile(dirs(i).folder, dirs(i).name);
    fprintf('\n=== [%d/%d] %s ===\n', i, length(dirs), dirs(i).name);
    try
        waveda2comsol(tspFile);
    catch ME
        fprintf(2, '  ✗ 转换失败: %s\n', ME.message);
    end
end
```

---

## 附录：文件对照表

| WavEDA | COMSOL 等效 |
|--------|------------|
| `.tsp` | `.mph` |
| `<variables><var>` | `model.param` |
| `<material><em-material>` | `comp.material` |
| `<frequency-pulse>` | `study.feature('freq')` |
| `<lumped-port>` | `physics.create('port', 'Port')` |
| `.stp` (STEP) | `geom.create('imp1', 'Import')` |
| WavEDA GUI 仿真 | `study.run()` |
| 导出 port_data.txt | `mphglobal(model, 'emw.S11dB')` |
