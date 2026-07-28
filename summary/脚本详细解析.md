# Week3 脚本详细解析

> 本文档详细分析 `week3/` 目录下每个 MATLAB 脚本的架构、实现细节、数据流和改进方向。

---

## 目录

1. [waveda_gui_standalone.m — WavEDA 独立仿真 GUI](#1-waveda_gui_standalonem)
2. [universal_gui.m — COMSOL 独立仿真 GUI](#2-universal_guim)
3. [waveda2comsol.m — WavEDA → COMSOL 迁移](#3-waveda2comsolm)
4. [comparison_gui_final.m — 对比仿真 GUI](#4-comparison_gui_finalm)
5. [脚本间的数据流关系](#5-脚本间的数据流关系)
6. [公共模式与代码复用分析](#6-公共模式与代码复用分析)

---

## 1. waveda_gui_standalone.m

### 1.1 概述

**行数**: 435 行  
**类型**: MATLAB UIFigure GUI (单文件)  
**功能**: 自动发现并加载 WavEDA TSP 工程, 通过生成 XML 脚本驱动 WavEDA.exe 进行仿真, 可视化 S 参数和时域结果

### 1.2 架构设计

```
waveda_gui_standalone()
├── 初始化
│   ├── scanDevices()         → 扫描子目录中的 .tsp 文件
│   └── 构建 UI 布局
│       ├── 顶部: 器件选择 + WavEDA 路径
│       ├── 左: 参数面板 (动态生成)
│       ├── 右: 绘图区 (S参数/时域)
│       ├── 左下: 参数扫描控制
│       └── 右下: 日志 + 结果表
├── 核心函数 (嵌套)
│   ├── parseTSP()            → TSP XML 解析
│   ├── runWavEDA()           → 调用 WavEDA.exe
│   ├── readPort() / readObv() → 数据文件读取
│   ├── genScript()           → 生成 XML 仿真脚本
│   └── collectParams()       → 收集当前参数值
└── GUI 回调
    ├── loadDevice()          → 加载 TSP 并动态生成参数面板
    ├── runSingle()           → 单次仿真
    ├── runSweep()            → 多参数网格扫描
    ├── plotResult()          → 绘图
    └── exportResults()       → CSV 导出
```

### 1.3 关键实现细节

#### TSP 解析 (`parseTSP`)

**双路径策略**:
1. **xmlread 路径** (主路径): 使用 MATLAB 内置 `xmlread` 解析标准 XML
   - 提取 `<var>` → 参数名和表达式
   - 提取 `<frequency-pulse>` → 频段 (仅 EM 频域)
   - 提取 `<lumped-port>` → 端口阻抗
   - 提取 `<material><em-material>` → 材料介电常数
2. **regexp 路径** (回退): 当 xmlread 失败时 (如 TSP 尾部有垃圾数据) 用正则匹配

```matlab
% 核心解析逻辑
tree = xmlread(tspFile);
root = tree.getDocumentElement;
varNodes = root.getElementsByTagName('var');  % 参数
pulseNodes = root.getElementsByTagName('frequency-pulse');  % 频段
portNodes = root.getElementsByTagName('lumped-port');  % 端口
```

#### WavEDA 调用机制

```matlab
% 1. 生成 XML 脚本
fprintf(fid, '<command cmdType="load" obj1="project" file="%s" />\n', tspPath);
fprintf(fid, '<command cmdType="modify" obj1="var" name="%s" value="%s" />\n', ...);
fprintf(fid, '<command cmdType="delete" obj1="mesh" />\n');
fprintf(fid, '<command cmdType="sim" solver="auto" />\n');
fprintf(fid, '<command cmdType="export" obj1="result" obj2="port" ... />\n');

% 2. 执行
system(sprintf('"%s" "script=%s"', wavExe, scriptFile));

% 3. 读取结果
data = load('port_data.txt');  % ASCII 数据: freq S11 S21 S12 S22
```

#### 参数扫描 (`runSweep`)

- 支持 **P1 × P2** 二维网格扫描
- 使用 `ndgrid` 生成参数组合
- 每次迭代: 修改参数 → 删除锁文件 → 生成脚本 → 运行 → 读取数据 → 绘图
- 多曲线用不同颜色区分, 图例显示参数组合

#### 设备发现 (`scanDevices`)

```matlab
% 扫描工作目录下所有包含 .tsp 的子目录
for each subdirectory:
    if exists(dirname/dirname.tsp):
        count <var> tags → nVars
        add to devices list
```

### 1.4 已实现功能清单

| 功能 | 状态 | 说明 |
|------|------|------|
| 自动扫描 TSP 工程 | ✅ | 递归子目录, 匹配 `name/name.tsp` |
| 外部 TSP 加载 | ✅ | 浏览任意位置 .tsp |
| 动态参数面板 | ✅ | 根据 TSP 内容自动渲染 |
| 单次仿真 | ✅ | 生成 XML → 运行 → 读取 → 绘图 |
| S 参数绘图 | ✅ | S11/S21/S12/S22 dB, VSWR |
| 时域绘图 | ✅ | trace_1/trace_2 |
| P1×P2 参数扫描 | ✅ | ndgrid 网格, 多曲线 |
| 额外参数行 | ✅ | 动态添加更多扫描参数 |
| 参考线 | ✅ | 可自定义 dB 值, 可开关 |
| CSV 导出 | ✅ | 扫参结果表 + 曲线数据 |
| 锁文件清理 | ✅ | 仿真前删除 .lock |
| 进度条 | ✅ | uiprogressdlg |
| 日志 | ✅ | 带时间戳 |

### 1.5 改进方向

1. **Python 解析器集成**: 当前只用 MATLAB xmlread, 可像 `waveda2comsol.m` 一样集成 `waveda-tsp-parser` 获取更完整的工程信息 (几何、边界条件等)
2. **并行扫参**: 多组参数可并行调用多个 WavEDA 实例 (需注意锁文件和许可证)
3. **自适应频率范围**: 自动根据 TSP 中频段设置绘图 X 轴范围
4. **S 参数 vs 频率热力图**: 二维扫描时展示频率-参数-S11 的 heatmap
5. **仿真恢复**: 扫参中断后可从断点继续
6. **TSP 编辑能力**: 直接在 GUI 中修改 TSP 中的频段/端口设置

---

## 2. universal_gui.m

### 2.1 概述

**行数**: 390 行  
**功能**: 加载 COMSOL .mph 模型, 自动读取参数, 支持单次求解和参数化扫描, 自定义表达式绘图

### 2.2 架构设计

```
universal_gui()
├── 顶部: 模型路径 + 浏览/加载按钮 + 状态
├── 左列: 参数面板 (从模型自动读取)
│   ├── readParamsFromModel()  → mphload → model.param.varnames/getNames
│   └── resetParam()           → 重置为模型默认值
├── 右列: 绘图区
│   ├── 自定义表达式输入 + 添加/删除
│   ├── 参考线控制
│   └── plotAllExpressions()   → mphglobal 批量提取
├── 中栏: 按钮条 (求解/应用参数/扫参/导出/清图)
├── 左下: 参数扫描控制 (P1/P2 + 额外行)
└── 右下: 日志 + 结果表
```

### 2.3 关键实现细节

#### 模型参数读取 (`readParamsFromModel`)

```matlab
% 双 API 兼容 (COMSOL 不同版本)
try
    paramNames = cell(S.model.param.varnames());
catch
    try
        paramNames = cell(S.model.param.getNames());
    catch, end
end

% 获取参数值并解析数值
valStr = char(S.model.param.get(nm));
valNum = str2double(regexp(valStr, '[\d.\-]+', 'match', 'once'));
```

#### 参数设置 (`applyParams`)

关键: **保留单位字符串**。COMSOL 参数值带单位 (如 `"35[mm]"`), 设置时必须保留:

```matlab
orig = char(S.model.param.get(nm));
unit = regexp(orig, '\[.*\]', 'match', 'once');
if ~isempty(unit)
    S.model.param.set(nm, sprintf('%.6g%s', v, unit));
else
    S.model.param.set(nm, num2str(v));
end
```

#### 自定义表达式系统

```matlab
% 添加: 用户在文本框输入任意 mphglobal 支持的表达式
addExprToList('emw.S11dB')   % S11
addExprToList('emw.S21dB')   % S21
% ... 可添加任意表达式如 'emw.Qfactor', 'emw.Zref' 等

% 绘图: 批量提取
for each expr in exprList:
    yData = mphglobal(S.model, expr);
    plot(xData, yData);
```

#### 参数扫描 (`runSweep`)

```matlab
% 与 waveda_gui 类似但使用 COMSOL API
for idx = 1:total
    % 1. 设置参数 (保留单位)
    S.model.param.set(pn, sprintf('%.6g%s', v, unit));

    % 2. 清除旧解 + 重建求解序列 (关键!)
    S.model.sol('sol1').feature().remove('v1');
    S.model.sol('sol1').createAutoSequence('std1');

    % 3. 求解
    S.model.study('std1').run();

    % 4. 提取结果
    freq = mphglobal(S.model, 'freq');
    yData = mphglobal(S.model, expr);
end
```

### 2.4 已实现功能清单

| 功能 | 状态 | 说明 |
|------|------|------|
| 加载 .mph 模型 | ✅ | mphload |
| 自动参数发现 | ✅ | 双 API 兼容 |
| 参数编辑+重置 | ✅ | 保留单位 |
| 单次求解 | ✅ | study.run |
| 自定义表达式 | ✅ | 支持添加/删除/列表 |
| P1×P2 参数扫描 | ✅ | + 额外参数行 |
| 参考线 | ✅ | |
| CSV 导出 | ✅ | 曲线数据+扫参结果 |
| 进度条 | ✅ | |
| 单位保留 | ✅ | regexp 提取 `[...]` |

### 2.5 改进方向

1. **扫参效率**: 当前每点清除全部解再重建, 可只更新参数不重建 (COMSOL 支持参数化扫描)
2. **Study 节点选择**: 硬编码 `'std1'` 和 `'sol1'`, 多 Study 模型需要自动发现
3. **并行求解**: COMSOL 支持批处理扫描, 应使用 `model.study('std1').feature('param').set(...)` 原生参数扫描
4. **频域/时域切换**: 目前固定频域, 需检测 Study 类型自适应
5. **网格控制**: 扫参时网格不变可复用, 避免重复剖分
6. **表达式预设库**: 常用表达式 (S11, VSWR, Z, 效率, 增益) 做成快捷按钮

---

## 3. waveda2comsol.m

### 3.1 概述

**行数**: 446 行  
**功能**: 一键将 WavEDA .tsp 工程文件转换为 COMSOL .mph 模型文件, 尽可能自动化配置

### 3.2 架构设计

```
waveda2comsol(tspFile, options)
│
├── 阶段1: parseTSP(tspFile, mode)
│   ├── [auto] → 先试 Python → 失败回退 MATLAB
│   ├── parseViaPython()  → py.waveda_tsp_parser.TSPParser
│   │   ├── 零依赖 (stdlib only)
│   │   ├── 解析变量、材料、频段、端口、STP路径、单位
│   │   └── 返回结构化 data
│   └── parseViaML()      → xmlread + regexp 回退
│       ├── xmlread (主) → 失败切尾部垃圾重试 → 失败 regexp
│       └── 自动查找 STP 文件 (模糊匹配)
│
├── 阶段2: buildModel(data)
│   ├── 2a. 参数 → model.param.set(name, value[mm])
│   ├── 2b. 几何 → geom.import(stpFile), lengthUnit='mm'
│   ├── 2c. 材料 → Air(全域) + 介质 (εr>1.01, 非PEC)
│   ├── 2d. 电磁波 → ElectromagneticWaves + LumpedPort + PEC
│   ├── 2e. 网格 → FreeTet, hauto=4
│   ├── 2f. 求解 → 频域扫描
│   └── 2g. 结果 → Global S11/S22 绘图
│
└── 阶段3: 保存 + 输出清单
    ├── model.save(mphPath)
    ├── ModelUtil.remove(model.tag())  ← 释放锁
    └── printChecklist()  ← 手动操作清单
```

### 3.3 关键实现细节

#### Python 解析路径 (`parseViaPython`)

```matlab
% 零依赖: 直接加入 py.sys.path, 无需 pip install
srcPath = 'L:/COMSOL_prj/.../waveda-tsp-parser/src';
if count(py.sys.path, srcPath) == 0
    insert(py.sys.path, int32(0), srcPath);
end

parser = py.waveda_tsp_parser.TSPParser(tspFile);
pyData = parser.parse();

% 提取各类数据
data.vars    ← pyData{'variables'}     % Python dict → MATLAB struct
data.materials ← pyData{'materials'}   % 含 epsilon_r, em_type
data.freq    ← pyData{'frequency_sweeps'}  % 仅 EM 频域
data.ports   ← pyData{'ports'}
data.stpFile ← pyData{'step_file'}     % 自动发现
```

#### MATLAB 解析路径 (`parseViaML`) — 三层回退

```matlab
% 第1层: xmlread (标准 XML)
tree = xmlread(tspFile);

% 第2层: 切尾部垃圾后 xmlread (TSP 常见问题)
closeIdx = strfind(txt, '</project>');
txt = txt(1:closeIdx(end) + length('</project>') - 1);
tree = xmlread(tmpFile);

% 第3层: 正则表达式 (万不得已)
varMatches = regexp(txt, '<var\s+[^>]*name="([^"]*)"[^>]*expression="([^"]*)"', 'tokens');
```

#### STP 自动发现

```matlab
% 多种命名模式匹配
stpPatterns = {
    [baseName '.stp'],              % 同名
    [baseName '.step'],             % .step 扩展名
    strrep(baseName, '-', '_'),     % 下划线变体
    ['micro_patch.stp']             % 硬编码回退
};
```

#### 物理场配置 — LumpedPort 而非 Numeric Port

```matlab
% 选择 ElectromagneticWaves (全波) 而非 ElectromagneticWavesFrequencyDomain
% 原因: 支持 LumpedPort (集总端口), 与 WavEDA 一致
comp.physics.create('emw', 'ElectromagneticWaves', 'geom1');

% LumpedPort: 无需波导模式求解, 更稳定
comp.physics('emw').create('lport1', 'LumpedPort', 2);
comp.physics('emw').feature('lport1').set('SourceType', 'Power');
```

#### 材料配置 — 全张量形式

```matlab
% relpermittivity: 3×3 对角张量 (各向同性 → 对角相等)
comp.material(nm).propertyGroup('def')...
    .set('relpermittivity', {epsS,'0','0','0',epsS,'0','0','0',epsS});
% 同时必须设置 relpermeability 和 electricconductivity
```

### 3.4 自动化 vs 手动

| 自动完成 | 需要手动 |
|----------|---------|
| ✅ STP 几何导入 | ⚠ 端口面选择 |
| ✅ 参数写入 | ⚠ PEC 边界选择 |
| ✅ 材料配置 (εr) | ⚠ 材料域分配确认 |
| ✅ 端口创建 (类型+阻抗) | ⚠ 首次求解验证 |
| ✅ 频段设置 | |
| ✅ FreeTet 网格 | |
| ✅ S 参数结果图 | |

**无法自动化的根因**: STP 导入后 COMSOL 分配的域号/边界号不可预测, API 层面无法用名称匹配。

### 3.5 改进方向

1. **边界自动匹配**: 通过几何特征 (面积/法向量/位置) 自动匹配端口面和 PEC 面
2. **材料域自动分配**: 通过体积/质心匹配介质域
3. **Python 解析器路径可配置化**: 硬编码路径 `L:/...` 应改为相对路径或配置
4. **支持 wave-port**: 当前固定 LumpedPort, 可检测 TSP 中端口类型
5. **多频段支持**: 当前只用第一个频段, 多频段应生成多个 Study
6. **网格质量控制**: hauto=4 是经验值, 应根据频率自适应
7. **增量转换**: 支持已有 .mph 的更新而非每次重建
8. **批量转换进度**: 批量转换时增加总体进度条

---

## 4. comparison_gui_final.m

### 4.1 概述

**行数**: 346 行 (v5, 优化版)  
**功能**: 同时加载 COMSOL 模型和 WavEDA TSP, 在统一界面中进行对比仿真, 叠加 S 参数曲线, 计算关键指标差异

### 4.2 架构设计

```
comparison_gui_final()  (1360×860)
├── 顶部加载区 (始终可见)
│   ├── COMSOL: 路径 + 浏览 + 加载COMSOL + 状态
│   └── WavEDA: 路径 + 浏览TSP + exe路径 + 加载WavEDA + 状态
│
├── Tab组 (核心)
│   ├── Tab 1: COMSOL 仿真
│   │   ├── 参数面板 (动态)
│   │   ├── S参数绘图 (850×535)
│   │   ├── 表达式列表 + 参考线
│   │   ├── 扫参 P1/P2 + 额外参数行
│   │   └── ▶仿真 / 🔄扫参 / 导出
│   │
│   ├── Tab 2: WavEDA 仿真
│   │   ├── 参数面板 (动态, 从 TSP 解析)
│   │   ├── S参数绘图
│   │   ├── 扫参 P1/P2 + 额外参数行
│   │   └── ▶仿真 / 🔄扫参 / 导出
│   │
│   └── Tab 3: 对比分析
│       ├── 叠加图: COMSOL(蓝) vs WavEDA(橙)
│       ├── 曲线控制: S11 ☑ S21 ☑ ΔS11 ☐
│       ├── 指标对比表 (f0, S11min, Δ)
│       └── 刷新 / 导出
│
├── 按钮条: ▶联合仿真 / 🗑清日志 / 状态
└── 日志区: 1350×125 文本区域
```

### 4.3 关键实现细节

#### COMSOL 加载

```matlab
function loadC()
    S.modelC = mphload(path);
    % 读取参数 (双 API 兼容)
    names = cell(S.modelC.param.varnames());
    % 或
    names = cell(S.modelC.param.getNames());
    % 动态重建参数面板
    delete(S.gridC);
    S.gridC = uipanel(parentPanel, ...);
    % 为每个参数创建 uieditfield(numeric)
    for i = 1:n
        valStr = char(S.modelC.param.get(nm));
        v = str2double(regexp(valStr, '[\d.\-]+', 'match', 'once'));
        S.fieldsC{i} = struct('name', nm, 'field', edt);
    end
```

#### WavEDA 加载

```matlab
function loadW()
    S.wavPath = tf;
    S.infoW = parseT(tf);  % 解析 TSP 获取参数列表
    % 动态重建参数面板 (类似 COMSOL 但数据来源不同)
```

#### 联合仿真

```matlab
function runJoint()
    runC();  % 先 COMSOL
    runW();  % 再 WavEDA
    % 两者结果自动存入 S.dC 和 S.dW
    % replotV() 自动在对比 Tab 更新
end
```

#### WavEDA 扫参 (最复杂的逻辑)

```matlab
function sweepW()
    % 1. 收集扫描参数 (P1, P2, 额外行)
    % 2. 使用 ndgrid 生成参数网格
    % 3. 逐点: 生成 XML → 删除锁文件 → 运行 WavEDA → 读取数据 → 绘图
    % 4. 每个点使用独立的 pF (port_%d.txt) 和 scr (ws_s%d.xml)
    % 5. 进度条 + 日志输出
```

#### 对比分析 (`replotV`)

```matlab
% S11 叠加: COMSOL(蓝实线) vs WavEDA(橙实线)
plot(axV, S.dC.freq, S.dC.S11, 'b-');
plot(axV, S.dW.freq, S.dW.S11, '-', 'Color', [0.8 0.4 0]);

% S21 叠加: 虚线
plot(axV, S.dC.freq, S.dC.S21, 'b--');
plot(axV, S.dW.freq, S.dW.S21, '--', 'Color', [0.9 0.6 0]);

% ΔS11: 频点对齐后求差
w_int = interp1(S.dW.freq, S.dW.S11, S.dC.freq, 'linear');
plot(axV, S.dC.freq, S.dC.S11 - w_int, 'r:');

% 关键指标表:
% f0(GHz)  | C值 | W值 | Δ
% S11min   | C值 | W值 | Δ
```

### 4.4 版本差异: comparison_gui.m (v4) vs comparison_gui_final.m (v5)

| 方面 | v4 (544行) | v5 final (346行) |
|------|-----------|-----------------|
| 代码长度 | 更长 (544行) | 更紧凑 (346行) |
| 日志函数 | `logLine` (有 bug, `char(10)` 多余) | `logL` (简洁版) |
| 扫参健壮性 | WavEDA 扫参 ok, COMSOL 扫参未完成 | COMSOL 扫参改进中 |
| addExtraC | **重复定义两次** (bug) | 只定义一次 |
| COMSOL 频率处理 | f/1e9 两次除以 1e9 (bug) | 正确处理 |
| 代码风格 | 较冗长 | 更紧凑但可读性略低 |

### 4.5 已知 Bug 和限制

1. **COMSOL 扫参不支持 P2 和额外参数**: `sweepC()` 虽然遍历了 P1/P2/extra, 但逻辑不完全
2. **联合仿真串行执行**: `runJoint` 是先 C 后 W 串行, 未做并行
3. **频点对齐**: 仅 ΔS11 做了 interp1, S11/S21 叠加时 COMSOL 和 WavEDA 频点可能不同
4. **S21 检查**: COMSOL 模型可能没有 S21 (单端口), 需 try-catch
5. **WavEDA 端口数据格式**: 假设 `Port_S_data_1` 存在, 需手动在 TSP 中配置

### 4.6 改进方向 (当前重点)

1. **COMSOL 扫参完善**: 完整支持 P1 + P2 + 额外参数行扫描, 加进度条
2. **联合扫参**: 两种软件用相同参数范围扫描, 自动对比
3. **频点统一**: 扫参前先提取并缓存频点, 统一两组数据的 X 轴
4. **更多对比指标**:
   - -10dB 带宽: `f_upper - f_lower` (需做阈值交叉检测)
   - VSWR 对比
   - 谐振频率偏差 (MHz)
5. **扫参结果对比表**: 不只是单点对比, 而是扫参后各参数组合的 f0/S11min 对比矩阵
6. **结果保存/加载**: 使用 `.mat` 文件保存 `S.dC`, `S.dW` 和参数设置
7. **报告生成**: 一键导出对比图片 + 指标表到 PNG/PDF

---

## 5. 脚本间的数据流关系

```
                     ┌──────────────────────┐
                     │   WavEDA TSP 工程     │
                     │  (.tsp + .stp)        │
                     └──────┬───────────────┘
                            │
            ┌───────────────┼───────────────┐
            │               │               │
            ▼               ▼               ▼
   ┌────────────┐  ┌─────────────┐  ┌──────────────┐
   │waveda_gui  │  │waveda2comsol│  │comparison_gui│
   │standalone  │  │     .m      │  │   _final.m   │
   └─────┬──────┘  └──────┬──────┘  └──────┬───────┘
         │                │                │
         │          导出 .mph         加载 .mph
         │                │                │
         ▼                ▼                ▼
   ┌────────────┐  ┌─────────────┐  ┌──────────────┐
   │ WavEDA.exe │  │  COMSOL     │  │ 双软件对比   │
   │ (命令行)   │  │  (.mph)     │  │ S参数叠加    │
   └─────┬──────┘  └──────┬──────┘  └──────┬───────┘
         │                │                │
         ▼                ▼                ▼
   port_data.txt    mphglobal()     对比指标表
   (ASCII数据)      (API提取)       f0, S11min, Δ
```

### 公共数据格式

#### WavEDA 导出格式 (port_data.txt)
```
# ASCII, 空格/制表分隔
freq_1  S11_dB_1  S21_dB_1  S12_dB_1  S22_dB_1
freq_2  S11_dB_2  S21_dB_2  S12_dB_2  S22_dB_2
...
```

#### COMSOL 提取格式
```matlab
freq = mphglobal(model, 'freq');        % N×1, Hz
S11  = mphglobal(model, 'emw.S11dB');   % N×1, dB
S21  = mphglobal(model, 'emw.S21dB');   % N×1, dB (双端口)
```

#### TSP 参数格式
```
XML: <var name="l" expression="35"/>
MATLAB struct: params(i).name = 'l', params(i).expression = '35'
```

---

## 6. 公共模式与代码复用分析

### 6.1 重复出现的模式

| 模式 | 出现位置 | 建议 |
|------|---------|------|
| TSP XML 解析 | `waveda_gui`, `comparison_gui_final`, `waveda2comsol` | 应抽取为独立函数 `parseTSP.m` |
| 参数面板动态生成 | 所有 4 个 GUI | 可抽取 `buildParamPanel()` |
| 锁文件清理 | `waveda_gui`, `comparison_gui_final` | 可抽取 `clearLockFiles()` |
| WavEDA XML 脚本生成 | `waveda_gui`, `comparison_gui_final` | 可抽取 `genWavScript()` |
| 进度条+错误处理 | 所有脚本 | 可抽取 `safeRun()` 包装器 |
| CSV 导出 | 所有脚本 | 可抽取 `exportCurves()` |
| 参考线控制 | 所有 GUI | 可抽取 UI 组件工厂函数 |

### 6.2 潜在重构方向

```
建议的公共模块:
├── tsp_parser.m         ← 统一的 TSP 解析器 (合并三种解析路径)
├── waveda_runner.m      ← WavEDA 调用封装 (生成脚本+运行+读数据)
├── comsol_runner.m      ← COMSOL 调用封装 (加载+求解+提取)
├── param_panel.m        ← 动态参数面板生成器
├── sweep_engine.m       ← 通用网格扫描引擎
└── plot_utils.m         ← 绘图工具 (参考线、多曲线、导出)
```

这样可以消除大量重复代码, 让各 GUI 脚本更专注于 UI 布局逻辑。

---

## 附录: 文件大小与复杂度

| 文件 | 行数 | 嵌套函数数 | 圈复杂度估算 |
|------|------|-----------|------------|
| `waveda_gui_standalone.m` | 435 | 18 | 中高 |
| `universal_gui.m` | 390 | 14 | 中 |
| `waveda2comsol.m` | 446 | 8 | 中 |
| `comparison_gui_final.m` | 346 | 20 | 高 |
| `comparison_gui.m` (v4) | 544 | 24 | 高 (含 bug) |
