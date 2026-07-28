const pptxgen = require('pptxgenjs');
const path = require('path');
const fs = require('fs');

const IMG = 'L:/COMSOL_prj/script_control_prg/week3/';
const OUT = IMG + '第三周汇报_火久江_v2.pptx';
const C = {
  primary:'1A3C6D', secondary:'2E75B6', accent:'E8703D',
  light:'F0F4F8', dark:'0D2137', white:'FFFFFF',
  text:'2D3436', muted:'7F8C8D', codeBg:'2C3E50', green:'27AE60'
};

function addHeader(slide, title, subtitle) {
  slide.addShape('rect', { x:0, y:0, w:10, h:0.9, fill:{color:C.dark} });
  slide.addText(title, { x:0.6, y:0.1, w:8.8, h:0.7, fontSize:26, bold:true, color:C.white, fontFace:'Microsoft YaHei' });
  if(subtitle) slide.addText(subtitle, { x:0.6, y:0.72, w:8.8, h:0.25, fontSize:11, color:C.muted, fontFace:'Microsoft YaHei' });
}
function addFooter(slide, n, total) {
  slide.addText(`COMSOL / WavEDA 联合仿真 — 第三周  |  第 ${n}/${total} 页`, {
    x:0.5, y:5.1, w:9, h:0.3, fontSize:9, color:C.muted, align:'center' });
}
function addCode(slide, x, y, w, h, text) {
  slide.addShape('rect', { x, y, w, h, fill:{color:C.codeBg}, rectRadius:0.05 });
  slide.addText(text, { x:x+0.1, y:y+0.05, w:w-0.2, h:h-0.1, fontSize:8, fontFace:'Consolas', color:'ECF0F1', lineSpacing:12, valign:'top' });
}
function addCard(slide, x, y, w, h, title, bullets, color) {
  slide.addShape('rect', { x, y, w, h, fill:{color:C.white}, rectRadius:0.05 });
  slide.addShape('rect', { x:x+0.05, y:y+0.05, w:0.06, h:h-0.1, fill:{color:color||C.secondary} });
  slide.addText(title, { x:x+0.2, y:y+0.05, w:w-0.3, h:0.3, fontSize:14, bold:true, color:C.text, fontFace:'Microsoft YaHei' });
  slide.addText(bullets.map(b=>`  • ${b}`).join('\n'), { x:x+0.15, y:y+0.35, w:w-0.25, h:h-0.4, fontSize:10, color:C.text, fontFace:'Microsoft YaHei', lineSpacing:14, valign:'top' });
}
function addImg(slide, name, x, y, w, h) {
  const fp = IMG + name;
  if (fs.existsSync(fp)) slide.addImage({ path:fp, x, y, w, h });
}

async function main() {
  const pptx = new pptxgen();
  pptx.defineLayout({ name:'CUSTOM', width:10, height:5.63 });
  pptx.layout = 'CUSTOM';
  const T = 9;

  // ===== Slide 1: Cover =====
  let s = pptx.addSlide();
  s.background = { fill:C.dark };
  s.addShape('rect', { x:0, y:0, w:10, h:0.08, fill:{color:C.accent} });
  s.addText('COMSOL / WavEDA\n联合仿真 GUI 工具链', {
    x:0.8, y:1.0, w:8.4, h:1.5, fontSize:36, bold:true, color:C.white, fontFace:'Microsoft YaHei', lineSpacing:48
  });
  s.addText('工程迁移 → 联合仿真 → 多器件验证对比', {
    x:0.8, y:2.6, w:8.4, h:0.5, fontSize:16, color:'A0B4C8', fontFace:'Microsoft YaHei'
  });
  s.addShape('rect', { x:0.8, y:3.3, w:2, h:0.04, fill:{color:C.accent} });
  s.addText('第三周工作汇报  |  2026年7月', {
    x:0.8, y:3.5, w:8.4, h:0.5, fontSize:15, color:C.accent, fontFace:'Microsoft YaHei'
  });
  s.addText('火久江', { x:0.8, y:4.2, w:3, h:0.4, fontSize:18, color:C.white, fontFace:'Microsoft YaHei' });

  // ===== Slide 2: Progress Overview =====
  s = pptx.addSlide(); s.background = { fill:C.light };
  addHeader(s, '本周工作概览', '从单软件脚本控制 → 双软件联合仿真工具链');
  addCard(s, 0.4, 1.1, 3.0, 1.8, '工程迁移脚本', [
    'waveda2comsol.m (446行)',
    '.tsp + .stp → COMSOL .mph',
    '双解析引擎 (Python+MATLAB)',
    '一键自动配置参数/材料/求解',
  ], C.secondary);
  addCard(s, 3.8, 1.1, 3.0, 1.8, '联合仿真 GUI', [
    'comparison_gui_final.m (461行)',
    '三Tab: COMSOL/WavEDA/对比',
    '同参数双仿真 + S参数叠加',
    '结果缓存 + 表达式即时切换',
  ], C.accent);
  addCard(s, 7.2, 1.1, 2.4, 1.8, '验证器件', [
    '偶极子天线',
    '微带贴片天线',
    '4阶双腔DR滤波器',
    '(20参数)',
  ], C.green);
  addCode(s, 0.4, 3.2, 9.2, 1.7,
`% ==== 三脚本互补体系 ====
%  WavEDA工程(.tsp+.stp) ──→ waveda_gui_standalone.m ──→ WavEDA 独立仿真
%         │
%         └──→ waveda2comsol.m ──→ COMSOL .mph ──→ universal_gui.m ──→ COMSOL 独立仿真
%                                                                   │
%         ┌─────────────────────────────────────────────────────────┘
%         ▼
%  comparison_gui_final.m  (同参数双仿真 → S参数叠加 → 指标对比)`);
  addFooter(s, 2, T);

  // ===== Slide 3: waveda2comsol =====
  s = pptx.addSlide();
  addHeader(s, 'waveda2comsol.m — WavEDA → COMSOL 工程迁移', '双解析引擎 · 三阶段自动化');
  addCard(s, 0.4, 1.1, 4.5, 1.7, '阶段1: TSP解析 (双引擎)', [
    'Python: waveda-tsp-parser (零依赖stdlib) — 变量/材料/频段/端口/STP',
    'MATLAB: xmlread → 切尾部垃圾 → regexp 三层回退',
    'STP 自动发现: 同名/step/下划线变体 多种匹配',
  ], C.secondary);
  addCard(s, 5.3, 1.1, 4.3, 1.7, '阶段2+3: 构建+保存', [
    '参数: model.param.set → 几何: geom.import(stp), lengthUnit=mm',
    '材料: εr自动提取→3×3张量 → LumpedPort + PEC',
    '网格FreeTet → 频域求解 → S参数预配置 → 输出手动清单',
  ], C.accent);
  addCard(s, 0.4, 3.0, 4.5, 1.2, '自动完成', [
    '✅ 几何导入 / 参数 / 材料εr / 端口 / 频段 / 网格 / 求解 / 结果图',
  ], C.green);
  addCard(s, 5.3, 3.0, 4.3, 1.2, '需手动 (STP导入后边界号不可预测)', [
    '⚠ 端口面选择 / PEC边界选择 / 材料域分配确认',
  ], C.accent);
  addCard(s, 0.4, 4.4, 9.2, 0.5, '关键技术', [
    'WavEDA默认mm → lengthUnit("mm") 防止坐标差6个数量级 | LumpedPort比Numeric Port更稳定,与WavEDA一致',
  ], C.accent);
  addFooter(s, 3, T);

  // ===== Slide 4: GUI Features =====
  s = pptx.addSlide();
  addHeader(s, 'comparison_gui_final.m — 已实现功能', '三Tab架构 · 461行 · 23个嵌套函数');
  addCard(s, 0.4, 1.1, 3.0, 1.5, '工程加载', [
    'COMSOL: mphload → 自动发现所有参数',
    'WavEDA: TSP xmlread解析 → 提取<var>',
    '参数面板动态生成 (滚动条承载20+)',
    '保留参数单位 [mm] [GHz]',
  ], C.secondary);
  addCard(s, 3.8, 1.1, 3.0, 1.5, '仿真控制', [
    '▶ 单次仿真: 进度条 + 计时 + 参数日志',
    '🔄 参数扫描: P1+P2+额外行, ndgrid网格',
    '▶ 联合仿真: 依次运行两软件',
    'WavEDA锁文件自动清理 (前后各一次)',
  ], C.accent);
  addCard(s, 7.2, 1.1, 2.4, 1.5, '可视化', [
    '5种表达式: S11/S21/S12/S22/VSWR',
    '仿真多选,扫参单选',
    '结果缓存→勾选即时重绘',
    '参考线+曲线CSV导出',
  ], C.green);
  addCard(s, 0.4, 2.8, 4.5, 1.2, '对比分析', [
    'COMSOL(蓝) vs WavEDA(橙) S11/S21叠加',
    'ΔS11差值曲线 (interp1频点对齐)',
    '指标表: f₀(GHz) / S11min(dB) / Δf₀(MHz) / ΔS11min',
  ], C.secondary);
  addCard(s, 5.3, 2.8, 4.3, 1.2, '日志系统', [
    'cellstr数组累积显示 (非char拼接)',
    '每步操作带时间戳 + WavEDA退出码',
    '扫参每点: 参数值 / exit / 频点数 / 成功与否',
  ], C.accent);
  addCard(s, 0.4, 4.2, 9.2, 0.7, '待开发功能', [
    '⏳ 联合扫参 (双软件同参数范围同步扫描) | ⏳ 更多对比指标 (-10dB带宽/VSWR/效率) | ⏳ 结果持久化(.mat) | ⏳ 频点统一插值 | ⏳ 报告自动生成',
  ], C.accent);
  addFooter(s, 4, T);

  // ===== Slide 5: Key Technical Issues =====
  s = pptx.addSlide();
  addHeader(s, '关键技术问题与解决方案', '仿真优化 · 结果对比 · 文件锁 · 日志 · 迁移缺陷');
  const issues = [
    {
      title:'仿真时长的优化',
      problem:'COMSOL每轮扫参需 createAutoSequence+run (30-120s/点)。WavEDA每轮需生成XML→启动exe→加载TSP→网格→求解→导出→关闭 (20-60s/点), exe启停开销占30%+',
      solution:'COMSOL: 每轮清除旧解 → createAutoSequence → run, 避免直接重跑导致的缓存跳过。WavEDA: 无法消除exe启停开销(无API/无持久会话), 但通过锁文件预清理+pause(0.3s)避免子进程残留导致下轮失败。未来方向: COMSOL原生参数扫描, WavEDA批处理脚本'
    },
    {
      title:'双软件结果如何对比？',
      problem:'COMSOL和WavEDA的频点采样不同 (如1.3:0.01:1.7 vs 1.3:0.005:1.7), S11数据在不同频率网格上, 无法直接逐点做差',
      solution:'S11/S21叠加: 分别用各自频率直接plot (视觉对比)。ΔS11差值: interp1(WavEDA频率, WavEDA_S11, COMSOL频率, "linear") 将WavEDA数据插值到COMSOL频点上再做差。谐振频率f₀和S11min: 各自独立提取min值后对比。未来: 统一插值网格, 支持任意频点对比'
    },
    {
      title:'文件锁的解决',
      problem:'WavEDA仿真时在TSP目录下创建.lock文件。若上一轮异常退出或子进程未完全释放, 锁文件残留 → 下一轮WavEDA拒绝加载工程 → 扫参中途失败',
      solution:'双重清理策略: system()调用前 → 删除TSP目录全部.lock; system()返回后 + pause(0.3s) → 再次删除 (防止子进程延迟退出留下锁文件)。pause(0.3s)是关键: WavEDA主exe退出后子进程可能仍在写锁文件, 不加延迟会在子进程退出前检查, 漏删锁文件'
    },
    {
      title:'日志系统的优化',
      problem:'原始代码用 [char(old) newline char(new)] 水平拼接含换行符的单一char向量。MATLAB uitextarea对这种格式渲染不稳定, 只显示最后一行',
      solution:'改用cellstr数组: S.logArea.Value = [cellstr(Value); {newLine}]。每个cell = 一行, uitextarea完美支持。效果: 扫参时每点输出"参数值 → 运行状态 → exit码 → 频点数", 全部累积可见, 按"清日志"才清空'
    },
  ];
  issues.forEach((r,i) => {
    const y = 1.05 + i*0.98;
    s.addShape('rect', { x:0.3, y, w:9.4, h:0.88, fill:{color: i%2?C.light:'F8F8F8'}, rectRadius:0.03 });
    s.addShape('rect', { x:0.3, y, w:0.06, h:0.88, fill:{color:[C.secondary,C.accent,C.green,'8E44AD'][i]} });
    s.addText(r.title, { x:0.5, y:y+0.03, w:3.5, h:0.3, fontSize:14, bold:true, color:C.text, fontFace:'Microsoft YaHei' });
    s.addText('问题: '+r.problem, { x:0.5, y:y+0.32, w:8.9, h:0.25, fontSize:8.5, color:'C0392B', fontFace:'Microsoft YaHei', lineSpacing:12, valign:'top' });
    s.addText('方案: '+r.solution, { x:0.5, y:y+0.56, w:8.9, h:0.3, fontSize:8.5, color:C.green, fontFace:'Microsoft YaHei', lineSpacing:12, valign:'top' });
  });
  addFooter(s, 5, T);

  // ===== Slide 6: TSP→MPH Defects =====
  s = pptx.addSlide();
  addHeader(s, '.tsp + .stp → .mph 迁移的缺陷与限制', '哪些能做, 哪些不能做, 为什么不能做');
  const defects = [
    ['STP导入后边界号不可预测', '端口面/PEC/材料域无法自动指定', 'COMSOL API根据几何拓扑分配边界ID, 每次导入可能不同。无法通过名称/坐标/面积匹配到正确的面。只能在GUI中手动点击选面。这是COMSOL API的固有限制, 非脚本问题。'],
    ['TSP尾部二进制数据', 'xmlread和regexprep均可能破坏文件', 'TSP在</project>后有~2MB二进制数据(网格/求解缓存)。xmlread可能报"trailing section"错误需切尾部; regexprep修改文本后会破坏二进制部分→WavEDA崩溃。JSON/纯文本格式不会用。解析时必须分离XML段和二进制段。'],
    ['材料属性转换不完整', 'TSP EM-regular格式 vs COMSOL 3×3张量', 'TSP: EM-regular="3.38,0,1,0" (εr, μr, σ, tanδ)。COMSOL: 需三组3×3对角张量 relpermittivity + relpermeability + electricconductivity。脚本只能填充εr到对角元, 各向异性材料需手动调。'],
    ['参数单位映射', 'WavEDA无显式单位 vs COMSOL需[mm]后缀', 'TSP变量如 l="35" 无单位信息, 脚本默认全部加[mm]。但长度/频率/时间等不同量纲的参数共用[mm]会导致错误。需解析<project-unit length="mm" freq="GHz">节点按量纲分配单位。'],
    ['内置参数扫描干扰', '14个TSP全部含<parameter-sweep issweep="1">', 'WavEDA sim命令执行内置扫参, 覆盖XML modify var的外部设值。删除TSP中该节点可解决, 但会改变原始工程。理想方案: 脚本自动检测并禁用, 但TSP二进制段使纯文本修改不可靠。'],
  ];
  defects.forEach((r,i) => {
    const y = 0.98 + i*0.8;
    s.addShape('rect', { x:0.3, y, w:9.4, h:0.72, fill:{color: i%2?C.light:'F8F8F8'}, rectRadius:0.03 });
    s.addText(r[0], { x:0.5, y:y+0.02, w:3.5, h:0.28, fontSize:12, bold:true, color:C.accent, fontFace:'Microsoft YaHei' });
    s.addText(r[1], { x:4.2, y:y+0.02, w:2.5, h:0.28, fontSize:9, color:'C0392B', fontFace:'Microsoft YaHei' });
    s.addText(r[2], { x:0.5, y:y+0.32, w:8.9, h:0.38, fontSize:8.5, color:C.text, fontFace:'Microsoft YaHei', lineSpacing:12, valign:'top' });
  });
  addFooter(s, 6, T);

  // ===== Slide 7: Micro Patch Results =====
  s = pptx.addSlide();
  addHeader(s, '微带贴片天线 — 对比仿真与扫参', 'WavEDA → COMSOL 迁移 + 双软件S参数对比 + espr扫参');
  const hasP1 = fs.existsSync(IMG + '0参对比仿真micro_patch.png');
  if (hasP1) {
    addImg(s, '0参对比仿真micro_patch.png', 0.3, 1.0, 6.5, 2.8);
    addCard(s, 7.1, 1.0, 2.6, 2.8, '贴片天线验证', [
      '基板 εr=3.38',
      '频率: 1.3~1.7 GHz',
      'COMSOL(蓝) vs WavEDA(橙)',
      'ΔS11 差值曲线(红虚线)',
      'f₀ / S11min 对比表',
      '双软件谐振频率吻合',
    ], C.secondary);
  } else {
    addCard(s, 0.4, 1.1, 9.2, 2.0, '贴片天线 — 截图待补充', [
      '0参对比仿真: COMSOL vs WavEDA S11叠加图 + ΔS11差值',
      'espr扫参: εr=3.30 / 3.34 / 3.38 三条S11曲线',
    ], C.accent);
  }
  addCard(s, 0.4, 4.1, 9.2, 0.7, '结论', [
    '双软件 S11 谐振频率吻合 | WavEDA → COMSOL 迁移正确 | 删除TSP内置扫参后 espr扫参正常产出3条不同曲线',
  ], C.green);
  addFooter(s, 7, T);

  // ===== Slide 8: Filter Results =====
  s = pptx.addSlide();
  addHeader(s, '四阶双腔介质波导滤波器 — 多参数验证', '20参数自动识别 · 扫参 · 双软件对比');
  const hasF1 = fs.existsSync(IMG + 'filter_COMSOL_0参仿真.png');
  const hasF2 = fs.existsSync(IMG + 'filter_wavEDA_2参数扫描.png');
  const hasF3 = fs.existsSync(IMG + 'filter_wavEDA_COMSOL_0参对比仿真.png');
  if (hasF1) addImg(s, 'filter_COMSOL_0参仿真.png', 0.2, 1.0, 3.1, 2.0);
  if (hasF2) addImg(s, 'filter_wavEDA_2参数扫描.png', 3.5, 1.0, 3.1, 2.0);
  if (hasF3) addImg(s, 'filter_wavEDA_COMSOL_0参对比仿真.png', 6.8, 1.0, 3.0, 2.0);
  if (!hasF1) {
    addCard(s, 0.4, 1.1, 9.2, 2.0, '滤波器 — 截图待补充', [
      'COMSOL 独立仿真 S11/S21 | WavEDA 双参数扫描 | 双软件 S参数叠加对比',
    ], C.accent);
  }
  addCard(s, 0.4, 3.3, 9.2, 1.4, '滤波器验证要点', [
    'COMSOL: 20个参数自动识别 → 动态面板 + 滚动条正常承载 → ph等参数扫参',
    'WavEDA: TSP加载 → 参数自动发现 → 2参数网格扫描 → 多曲线叠加',
    '双软件对比: 0参 S11/S21 叠加 → 谐振点/带宽/带外抑制 对比验证',
  ], C.secondary);
  addFooter(s, 8, T);

  // ===== Slide 9: Summary & Next =====
  s = pptx.addSlide(); s.background = { fill:C.dark };
  s.addShape('rect', { x:0, y:0, w:10, h:0.08, fill:{color:C.accent} });
  s.addText('技术总结与下周计划', { x:0.8, y:0.5, w:8.4, h:0.6, fontSize:30, bold:true, color:C.white, fontFace:'Microsoft YaHei' });
  const items = [
    { title:'工程迁移', desc:'waveda2comsol.m — 双解析引擎, .tsp+.stp → .mph 一键转换, 5项已知缺陷待完善' },
    { title:'联合仿真 GUI', desc:'comparison_gui_final.m — 三Tab, 仿真/扫参分离, 结果缓存, 7项功能已完成+5项待开发' },
    { title:'技术攻关', desc:'仿真时长优化 / 双软件结果对比(interp1对齐) / 文件锁双重清理 / 日志cellstr累积' },
    { title:'多器件验证', desc:'偶极子/微带贴片/4阶DR滤波器 — 迁移+对比, 双软件S参数吻合' },
  ];
  items.forEach((it,i) => {
    const y = 1.3 + i*0.55;
    s.addShape('rect', { x:0.8, y, w:8.4, h:0.45, fill:{color:'152535'}, rectRadius:0.04 });
    s.addText(it.title, { x:1.0, y:y+0.05, w:2.5, h:0.35, fontSize:14, bold:true, color:C.accent, fontFace:'Microsoft YaHei' });
    s.addText(it.desc, { x:3.5, y:y+0.08, w:5.5, h:0.3, fontSize:10, color:'B0C4D8', fontFace:'Microsoft YaHei' });
  });
  s.addText('下周: 联合扫参 + 对比指标增强(带宽/VSWR/效率) + 更多器件迁移 + 代码重构抽取公共模块', {
    x:0.8, y:4.5, w:8.4, h:0.5, fontSize:13, color:C.accent, fontFace:'Microsoft YaHei' });

  await pptx.writeFile({ fileName:OUT });
  console.log('PPT saved:', OUT);
}
main().catch(e => { console.error(e); process.exit(1); });
