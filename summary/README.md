# 项目总结 — COMSOL/WavEDA 联合仿真工具链

> 最后更新: 2026-07-27

## 项目目标

构建一套 MATLAB GUI 工具链, 实现对 WavEDA 和 COMSOL 两个电磁仿真软件的自动化控制, 支持参数化扫描和双软件仿真结果对比, 解决手动操作效率低、易出错的问题。

---

## 已完成工作

### 1. WavEDA 独立仿真 GUI (`waveda_gui_standalone.m`)

**完成度: ~95%**

- [x] 自动扫描工作目录下所有 TSP 工程
- [x] TSP 文件 XML 解析 (参数变量、频段、端口、材料)
- [x] 动态参数面板 (根据 TSP 内容自动生成输入控件)
- [x] 单次仿真 + 结果绘图 (S11/S21/VSWR / 时域)
- [x] 多参数扫描 (P1 + P2 + 额外参数行)
- [x] 参考线显示、曲线导出 CSV
- [x] 外部 TSP 浏览加载
- [x] 锁文件自动清理

**已知限制:**
- TSP 需预先配置 `Port_S_data_1` 导出节点才能获取数据
- 没有调用 Python 解析器, 只用 MATLAB xmlread + regexp

### 2. COMSOL 独立仿真 GUI (`universal_gui.m`)

**完成度: ~90%**

- [x] 加载 COMSOL .mph 模型
- [x] 自动读取模型参数并生成输入面板
- [x] 单次求解 + S 参数绘图
- [x] 自定义表达式 (支持任意 `mphglobal` 表达式)
- [x] 多参数扫描 (P1 + P2 + 额外参数行)
- [x] 参考线、CSV 导出

**已知限制:**
- 扫参每个点都重建求解序列, 效率较低
- 扫参进度条偶有卡顿
- 不支持频域/时域切换 (仅频域)

### 3. WavEDA → COMSOL 迁移脚本 (`waveda2comsol.m`)

**完成度: ~85%**

- [x] 双解析引擎: Python (waveda-tsp-parser) + MATLAB (xmlread/regexp)
- [x] 自动发现并导入 STP 几何
- [x] 自动配置参数、材料、端口、频段
- [x] 自动构建电磁波物理场 + 网格 + 求解
- [x] 生成 .mph 文件并打印手动操作清单
- [x] 模型锁自动释放 (允许 GUI 打开编辑)

**不能自动化 (COMSOL API 固有限制):**
- ⚠ 端口边界选择 (STP 导入后边界号不可预测)
- ⚠ PEC 边界选择
- ⚠ 材料域分配确认
- ⚠ 首次求解验证

### 4. 对比仿真 GUI (`comparison_gui_final.m` v5)

**完成度: ~60%** ← 当前正在完善

- [x] 三 Tab 界面: COMSOL 仿真 / WavEDA 仿真 / 对比分析
- [x] COMSOL 和 WavEDA 独立加载
- [x] 分别执行单次仿真
- [x] "联合仿真"按钮 (依次运行两个软件)
- [x] WavEDA 多参数扫描 (P1 + P2 + 额外参数)
- [x] 对比 Tab: S11/S21 叠加图 + ΔS11
- [x] 关键指标对比表 (谐振频率 f0, S11 最小值)
- [x] 日志系统 + 清日志
- [x] 锁文件自动清理

**待完善 (当前重点):**
- [ ] COMSOL 扫参支持 P2 和额外参数 (目前只处理了 P1)
- [ ] COMSOL 扫参进度条
- [ ] 联合扫参 (双软件同步扫参对比)
- [ ] 对比 Tab 更多指标 (带宽、VSWR、效率)
- [ ] 结果保存/加载
- [ ] 频点自动对齐

---

## 技术要点

### WavEDA 调用机制

```
MATLAB → 生成 XML script 文件 → system("WavEDA.exe" "script=xxx.xml") → 读取导出数据文件
```

关键点:
- 仿真前必须删除 TSP 目录下的 `.lock` 文件
- S 参数通过 `Port_S_data_1` 导出节点获取 (需在 TSP 中预配置)
- 每次扫参需要独立的临时 XML 和独立的数据文件名 (避免覆盖)

### COMSOL 调用机制

```
MATLAB → mphload → model.param.set → model.study.run → mphglobal 提取结果
```

关键点:
- 需要 COMSOL LiveLink for MATLAB 许可证
- 参数扫描前需 `model.sol('sol1').feature().remove('v1')` 清除旧解
- `model.sol('sol1').createAutoSequence('std1')` 重建求解序列
- `mphglobal` 可提取任意表达式结果

### 从 TSP 提取的信息

| TSP 节点 | 提取方法 | COMSOL 对应 |
|----------|---------|------------|
| `<var name="..." expression="..."/>` | xmlread/regexp | `model.param.set(name, value)` |
| `<frequency-pulse type="freq-domain">` | xmlread/regexp | `study.feature('freq').set('plist', ...)` |
| `<material><em-material EM-regular="εr,..."/>` | xmlread/regexp | `material.propertyGroup('def').set(...)` |
| `<lumped-port name="..." resistance="..."/>` | xmlread/regexp | `physics.create('lport', 'LumpedPort')` |

---

## 文件结构

```
week3/
├── waveda_gui_standalone.m    # WavEDA 独立 GUI
├── universal_gui.m            # COMSOL 独立 GUI
├── waveda2comsol.m            # TSP → MPH 迁移
├── comparison_gui_final.m     # 对比仿真 GUI (最新 v5)
├── comparison_gui.m           # 对比仿真 GUI (旧版 v4)
├── fix2.py / fix_gui.py       # Python 辅助脚本
├── WavEDA到COMSOL迁移说明.md  # 迁移脚本文档
├── dipole/ dipole_1/ ...      # 偶极子天线测试数据
├── micro_patch/ ...           # 微带贴片天线测试数据
├── CLAUDE.md                  # 项目 AI 助手指南
├── SUMMARY.md                 # 本文件
└── week3_scripts_analysis.md  # 脚本详细解析
```
