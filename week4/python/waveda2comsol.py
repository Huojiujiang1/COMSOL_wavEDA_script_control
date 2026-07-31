#!/usr/bin/env python3
"""waveda2comsol — WavEDA .tsp -> COMSOL .mph 自动迁移 (Python + MPh)
用法:
    python waveda2comsol.py model.tsp          # 转换指定文件
    python waveda2comsol.py                     # 交互式输入路径
    waveda2comsol.exe model.tsp                 # 编译后
"""
import os, sys
from datetime import datetime
import mph
from tsp_parser import parse_tsp, FreqSweep


def main():
    print('╔══════════════════════════════════════════╗')
    print('║  WavEDA -> COMSOL  自动迁移脚本 v3       ║')
    print('║  Python + MPh + COMSOL 6.2+             ║')
    print('╚══════════════════════════════════════════╝')

    # 获取 TSP 文件路径
    tsp_file = None
    if len(sys.argv) > 1:
        tsp_file = sys.argv[1]
    else:
        tsp_file = input('TSP 文件路径: ').strip().strip('"')
        if not tsp_file:
            print('用法: python waveda2comsol.py <tsp文件路径>')
            return

    if not os.path.isfile(tsp_file):
        print(f'错误: 文件不存在: {tsp_file}')
        return

    print(f'  输入: {tsp_file}')

    # ---- 阶段1: 解析 TSP ----
    print('\n── 阶段1: 解析 TSP ──')
    data = parse_tsp(tsp_file)
    print(f'  变量: {len(data.vars)} | 材料: {len(data.materials)} | '
          f'频段: {len(data.freq)} | 端口: {len(data.ports)} | '
          f'STP: {data.stp_file if data.has_stp else "未找到"}')
    print(f'  单位: 长度={data.units["length"]}, 频率={data.units["freq"]}')
    print(f'  几何体: {len(data.solids)} 个 | 边界条件: {len(data.boundaries)} 条')
    if data.has_param_sweep:
        print(f'  [!] 检测到内置参数扫描 — 迁移后将不存在 (COMSOL中手动配置)')

    # ---- 阶段2: 构建 COMSOL 模型 ----
    print('\n── 阶段2: 构建 COMSOL 模型 ──')
    model = build_model(data)

    # ---- 阶段3: 保存 ----
    out_dir = os.path.dirname(tsp_file)
    ts = datetime.now().strftime('%Y%m%d_%H%M%S')
    mph_path = os.path.join(out_dir, f'{data.name}_COMSOL_{ts}.mph')
    model.save(mph_path)
    # 清理
    try:
        client = model.java.modelNode().getClient()
        client.remove(model.java)
    except:
        pass
    print(f'\n[OK] 已保存: {mph_path}')
    print_checklist(data, mph_path)


def build_model(data):
    """构建 COMSOL 模型 (通过 MPh Java API)"""
    import mph
    client = mph.Client(cores=1)
    model = client.create('Model')
    model.java.label(f'{data.name} (WavEDA->COMSOL)')

    comp = model.java.component().create('comp1', True)

    # ---- 参数 ----
    len_unit = data.units.get('length', 'mm')
    freq_unit = data.units.get('freq', 'GHz')
    for name, val in data.vars.items():
        # 根据变量名推断量纲
        nl = name.lower()
        if any(k in nl for k in ['freq', 'frequency']):
            unit = freq_unit
        elif any(k in nl for k in ['time', 't_']):
            unit = data.units.get('time', 'ns')
        else:
            unit = len_unit
        model.java.param().set(name, f'{val:.4g}[{unit}]')
    print(f'  参数: {len(data.vars)} (单位: {len_unit} / {freq_unit})')

    # ---- 几何 ----
    if data.has_stp:
        geom = comp.geom().create('geom1', 3)
        geom.lengthUnit(len_unit)
        imp = geom.create('imp1', 'Import')
        imp.set('type', 'cad')
        imp.set('filename', data.stp_file)
        imp.importData()
        geom.run()
        nd = geom.getNDomains()
        nb = geom.getNBoundaries()
        print(f'  几何: {os.path.basename(data.stp_file)} -> {nd}域, {nb}边界 (单位:{len_unit})')
    else:
        comp.geom().create('geom1', 3)
        comp.geom('geom1').lengthUnit(len_unit)
        print('  [!] 未找到STP — 几何需手动创建')

    # ---- 材料 ----
    mat_air = comp.material().create('mat_air', 'Common')
    mat_air.label('Air')
    mat_air.propertyGroup('def').set('relpermittivity',
        ['1','0','0', '0','1','0', '0','0','1'])
    mat_air.propertyGroup('def').set('relpermeability',
        ['1','0','0', '0','1','0', '0','0','1'])
    mat_air.propertyGroup('def').set('electricconductivity',
        ['0[S/m]','0','0', '0','0[S/m]','0', '0','0','0[S/m]'])
    mat_air.selection().all()

    mat_count = 0
    for m in data.materials:
        if 'air' in m.name.lower() or 'pec' in m.em_type.lower():
            continue
        if m.epsr <= 1.01 and m.mur <= 1.01:
            continue
        mat_count += 1
        nm = f'mat_{mat_count}'
        eps_s = str(m.epsr)
        mur_s = str(m.mur)
        sig_s = f'{m.sigma}[S/m]'
        cmat = comp.material().create(nm, 'Common')
        cmat.label(m.name)
        cmat.propertyGroup('def').set('relpermittivity',
            [eps_s,'0','0', '0',eps_s,'0', '0','0',eps_s])
        cmat.propertyGroup('def').set('relpermeability',
            [mur_s,'0','0', '0',mur_s,'0', '0','0',mur_s])
        cmat.propertyGroup('def').set('electricconductivity',
            [sig_s,'0','0', '0',sig_s,'0', '0','0',sig_s])
    print(f'  材料: Air(全域) + {mat_count}种介质')

    # ---- 物理场 ----
    phys = comp.physics().create('emw', 'ElectromagneticWaves', 'geom1')
    phys.label('电磁波')

    # 端口
    for i, p in enumerate(data.ports):
        if p.port_type == 'lumped':
            tag = f'lport{i+1}'
            try:
                phys.create(tag, 'LumpedPort', 2)
                phys.feature(tag).label(f'Port{i+1}')
                phys.feature(tag).set('SourceType', 'Power')
            except Exception:
                # 标签冲突, 尝试替代
                tag = f'lport_{i+1}'
                phys.create(tag, 'LumpedPort', 2)
                phys.feature(tag).label(f'Port{i+1}')
        else:
            tag = f'port{i+1}'
            phys.create(tag, 'Port', 2)
            phys.feature(tag).label(f'Port{i+1}')
    port_types = set(p.port_type for p in data.ports)
    print(f'  端口: {len(data.ports)} ({",".join(port_types)}类型, 边界需手动选)')

    # PEC (安全创建, 避免与STP导入的pec1冲突)
    pec_tag = 'pec_user'
    try:
        phys.create(pec_tag, 'PerfectElectricConductor', 2)
    except Exception:
        for k in range(1, 100):
            pec_tag = f'pec_{k}'
            try:
                phys.create(pec_tag, 'PerfectElectricConductor', 2)
                break
            except Exception:
                continue
    phys.feature(pec_tag).label('PEC (自动)')
    print(f'  PEC: {pec_tag} 已创建 (边界需手动选)')

    # ---- 网格 ----
    mesh = comp.mesh().create('mesh1')
    mesh.create('ftet1', 'FreeTet')
    size = mesh.create('size1', 'Size')
    size.set('hauto', '4')  # 字符串避免 JPype int/bool 歧义
    mesh.run()
    print('  网格: FreeTet, auto=4')

    # ---- 求解 ----
    std = model.java.study().create('std1')
    freq_feat = std.create('freq', 'Frequency')
    if data.freq:
        fs = data.freq[0]
        plist = f'range({fs.start:.4g}[{freq_unit}],{fs.step:.4g}[{freq_unit}],{fs.stop:.4g}[{freq_unit}])'
        freq_feat.set('plist', plist)
        print(f'  频域: {fs.start:.3g} ~ {fs.stop:.3g} {freq_unit}, step {fs.step:.3g}')
    else:
        freq_feat.set('plist', f'1[{freq_unit}]')
        print(f'  [!] 频域未检测, 默认1{freq_unit}')

    # ---- 结果 ----
    res = model.java.result()
    res.table().create('tbl1', 'Table')
    pg = res.create('pg_S11', 'PlotGroup1D')
    pg.label('S参数 (dB)')
    glob = pg.create('glob1', 'Global')
    n_expr = min(len(data.ports), 2)
    exprs = [f'emw.S{i+1}{i+1}dB' for i in range(n_expr)]
    glob.set('expr', exprs)
    print(f'  结果: S参数绘图已配置')

    return model


def print_checklist(data, mph_path):
    print('\n╔══════════════════════════════════════════╗')
    print('║  [*] 手动操作清单                         ║')
    print('╚══════════════════════════════════════════╝')
    print(f'1. 打开: {mph_path}')
    step = 2
    for i, p in enumerate(data.ports):
        print(f'{step}. 组件1 -> 电磁波 -> Port{i+1} ({p.port_type}): 点击端口面')
        step += 1
    print(f'{step}. 组件1 -> 电磁波 -> PEC: 点击接地板+贴片面'); step += 1
    print(f'{step}. 组件1 -> 材料: 确认材料分配'); step += 1
    print('   - Air: 空气域')
    for m in data.materials:
        if 'air' not in m.name.lower() and m.epsr > 1.01:
            print(f'   - {m.name}: εr={m.epsr:.2f}')
    print(f'{step}. 右键 Study 1 -> 计算'); step += 1
    print(f'{step}. 查看 结果 -> S参数 (dB)')
    if data.has_param_sweep:
        print(f'\n  [!] 原TSP含内置参数扫描 ({data.param_sweep_info})')
        print('    迁移后不存在 — 请在COMSOL中手动配置 Parametric Sweep')


if __name__ == '__main__':
    main()
