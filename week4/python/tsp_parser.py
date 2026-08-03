"""TSP 文件解析器 — 纯 Python 实现
解析 WavEDA .tsp 工程文件, 提取变量/材料/频段/端口/几何/STP等信息
参考 waveda-tsp-parser 的解析方式, 零外部依赖
"""
import os
import re
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field


# ================================================================
# 数据模型
# ================================================================

@dataclass
class TSPData:
    """TSP 解析结果"""
    tsp_file: str = ""
    name: str = ""
    project_type: str = "EM"              # EM / EM,Thermal,Elastic / etc.
    project_sub_type: str = ""            # Electric-Current / etc.
    vars: dict = field(default_factory=dict)
    materials: list = field(default_factory=list)     # [Material]
    freq: list = field(default_factory=list)
    ports: list = field(default_factory=list)
    solids: list = field(default_factory=list)
    observers: list = field(default_factory=list)
    boundaries: list = field(default_factory=list)
    units: dict = field(default_factory=dict)         # {length, freq, time, thermal}
    solver: dict = field(default_factory=dict)
    has_stp: bool = False
    stp_file: str = ""
    has_param_sweep: bool = False
    param_sweep_info: str = ""


@dataclass
class Material:
    """材料: 电磁 + 热学 + 力学 全部属性"""
    name: str = ""
    # 电磁
    epsr: float = 1.0; mur: float = 1.0
    sigma: float = 0.0; tand: float = 0.0
    em_type: str = "Normal"
    # 热学
    kappa: float = 0.0     # thermal conductivity
    rho: float = 0.0       # density
    cp: float = 0.0        # heat capacity
    # 力学
    young: float = 0.0     # Young's modulus (Pa)
    poisson: float = 0.0   # Poisson's ratio
    alpha: float = 0.0     # thermal expansion coeff
    # 模块标志
    has_em: bool = False; has_thermal: bool = False
    has_ela: bool = False; has_piezo: bool = False


@dataclass
class FreqSweep:
    start: float = 1.0
    stop: float = 2.0
    step: float = 0.01
    points: int = 101


@dataclass
class Port:
    name: str = "1"
    resistance: str = "50"
    port_type: str = "lumped"  # lumped | wave


@dataclass
class Solid:
    shape_type: str = "box"
    material: str = ""
    lx: float = 0; ly: float = 0; lz: float = 0
    r: float = 0; h: float = 0


# ================================================================
# 解析器
# ================================================================

def parse_tsp(tsp_file: str) -> TSPData:
    """解析 WavEDA .tsp 工程文件"""
    data = TSPData()
    data.tsp_file = tsp_file
    data.name = os.path.splitext(os.path.basename(tsp_file))[0]

    with open(tsp_file, 'r', encoding='utf-8', errors='ignore') as f:
        raw = f.read()

    # 去掉 </project> 之后的二进制数据 + 去掉 base64 <Image> 标签
    close_idx = raw.rfind('</project>')
    if close_idx > 0:
        raw = raw[:close_idx + len('</project>')]
    raw = re.sub(r'<Image\s+Source="[^"]{100,}"\s*/>', '', raw)

    # 解析 XML
    try:
        root = ET.fromstring(raw)
        parse_ok = True
    except ET.ParseError:
        root = None
        parse_ok = False

    tsp_dir = os.path.dirname(tsp_file)

    # ---- 工程类型 (多物理场) ----
    if parse_ok:
        data.project_type = root.get('type', 'EM')
        data.project_sub_type = root.get('sub-type', '')
    else:
        m = re.search(r'<project[^>]*type="([^"]*)"', raw)
        if m: data.project_type = m.group(1)
        m = re.search(r'sub-type="([^"]*)"', raw)
        if m: data.project_sub_type = m.group(1)

    # ---- 单位 ----
    data.units = {'length': 'mm', 'freq': 'GHz', 'thermal': 'K', 'time': 'ns'}
    if parse_ok:
        pu = root.find('project-unit')
        if pu is not None:
            for k in ['length', 'freq', 'thermal', 'time']:
                v = pu.get(k, '')
                if v: data.units[k] = v
    else:
        m = re.search(r'<project-unit[^>]*length="([^"]*)"[^>]*freq="([^"]*)"', raw)
        if m:
            data.units['length'] = m.group(1)
            data.units['freq'] = m.group(2)

    # ---- 变量 ----
    if parse_ok:
        for v in root.iter('var'):
            name = v.get('name', '')
            expr = v.get('expression', '')
            val = _extract_number(expr)
            if val is not None and name:
                data.vars[_safe_name(name)] = val
    else:
        for m in re.finditer(r'<var\s+[^>]*name="([^"]*)"[^>]*expression="([^"]*)"', raw):
            val = _extract_number(m.group(2))
            if val is not None:
                data.vars[_safe_name(m.group(1))] = val

    # ---- 材料 (电磁 + 热学 + 力学) ----
    if parse_ok:
        for mat in root.iter('material'):
            mn = mat.get('name', '')
            m = Material()
            m.name = mn
            # 模块标志
            mm = mat.find('material-modules')
            if mm is not None:
                m.has_em = mm.get('EM', '0') == '1'
                m.has_thermal = mm.get('Thermal', '0') == '1'
                m.has_ela = mm.get('Ela', '0') == '1'
                m.has_piezo = mm.get('Piezo', '0') == '1'
            # 电磁
            em = mat.find('em-material')
            if em is not None:
                em_reg = em.get('EM-regular', '1,0,1,0')
                parts = [x.strip() for x in em_reg.split(',')]
                # WavEDA format: εr, σ, μr, tanδ_mag (verified against reference)
                if len(parts) >= 1: m.epsr = _float(parts[0], 1.0)
                if len(parts) >= 2: m.sigma = _float(parts[1], 0.0)
                if len(parts) >= 3: m.mur  = _float(parts[2], 1.0)
                if len(parts) >= 4: m.tand  = _float(parts[3], 0.0)
                # Dielectric loss tangent (separate attribute)
                lt = em.get('loss-tan', '')
                if lt: m.tand = _float(lt, 0.0)
                m.em_type = em.get('type', 'Normal')
            # 热学
            th = mat.find('thermal-material')
            if th is not None:
                m.kappa = _float(th.get('kappa'), 0.0)
                m.rho   = _float(th.get('rho'), 0.0)
                m.cp    = _float(th.get('cp'), 0.0)
            # 力学
            el = mat.find('ela-material')
            if el is not None:
                # module="young": parm1=E, parm2=nu
                if el.get('module', '') == 'young':
                    m.young = _float(el.get('parm1'), 0.0)
                    m.poisson = _float(el.get('parm2'), 0.0)
                m.rho = _float(el.get('rho'), m.rho)  # ela 也有 rho
                # thermal expansion from WavEDA (approximate)
                m.alpha = 0.0  # TSP doesn't directly give this
            data.materials.append(m)
    else:
        for m in re.finditer(r'<material[^>]*name="([^"]*)"[^>]*>(.*?)</material>', raw):
            mn = m.group(1); mb = m.group(2)
            em = re.search(r'EM-regular="([^"]*)"', mb)
            epsr = 1.0
            if em:
                parts = [x.strip() for x in em.group(1).split(',')]
                if parts: epsr = _float(parts[0], 1.0)
            data.materials.append(Material(name=mn, epsr=epsr))

    # 补充空气
    if not any('air' in m.name.lower() for m in data.materials):
        data.materials.append(Material(name='Air', epsr=1.0))

    # ---- 频段 ----
    if parse_ok:
        for fp in root.iter('frequency-pulse'):
            if 'EM' in fp.get('physics-type', '') and 'freq' in fp.get('type', ''):
                fs = FreqSweep()
                fs.start = _float(fp.get('start'), 1.0)
                fs.stop  = _float(fp.get('end'), 2.0)
                fs.step  = _float(fp.get('step'), 0.01)
                fs.points = int(_float(fp.get('point'), 101))
                data.freq.append(fs)
    else:
        for m in re.finditer(r'<frequency-pulse([^>]*)/>', raw):
            attrs = m.group(1)
            if 'freq-domain' in attrs and 'physics-type="EM"' in attrs:
                s = re.search(r'start="([^"]*)"', attrs)
                e = re.search(r'end="([^"]*)"', attrs)
                t = re.search(r'step="([^"]*)"', attrs)
                p = re.search(r'point="([^"]*)"', attrs)
                if s and e:
                    fs = FreqSweep()
                    fs.start = float(s.group(1)); fs.stop = float(e.group(1))
                    fs.step = float(t.group(1)) if t else 0.01
                    fs.points = int(float(p.group(1))) if p else 101
                    data.freq.append(fs)

    # ---- 端口 ----
    if parse_ok:
        for lp in root.iter('lumped-port'):
            data.ports.append(Port(
                name=lp.get('name', str(len(data.ports)+1)),
                resistance=lp.get('resistance', '50'),
                port_type='lumped'))
        for wp in root.iter('wave-port'):
            data.ports.append(Port(
                name=wp.get('name', str(len(data.ports)+1)),
                resistance=wp.get('resistance', '50'),
                port_type='wave'))
    else:
        for m in re.finditer(r'<lumped-port[^>]*name="([^"]*)"[^>]*resistance="([^"]*)"', raw):
            data.ports.append(Port(name=m.group(1), resistance=m.group(2), port_type='lumped'))

    # ---- 几何体 ----
    if parse_ok:
        for solid in root.iter('solid'):
            shape = solid.find('shape')
            if shape is not None:
                s = Solid()
                s.shape_type = shape.get('type', 'unknown')
                s.material = solid.get('material', '')
                s.lx = _float(shape.get('lx'), 0)
                s.ly = _float(shape.get('ly'), 0)
                s.lz = _float(shape.get('lz'), 0)
                s.r  = _float(shape.get('r'), 0)
                s.h  = _float(shape.get('h'), 0)
                data.solids.append(s)

    # ---- 求解器 ----
    if parse_ok:
        ps = root.find('project-solver')
        if ps is not None:
            data.solver = {
                'method': ps.get('method', 'fault'),
                'tolerance': ps.get('tolerance', '0.000001'),
                'max_iterations': ps.get('max-iterations', '10000'),
            }

    # ---- 边界条件 ----
    if parse_ok:
        for b in root.iter('boundary'):
            data.boundaries.append({
                'type': b.get('type', ''), 'name': b.get('name', ''),
                'material': b.get('material', ''), 'solid': b.get('solid', '')})

    # ---- 观察者 ----
    if parse_ok:
        for o in root.iter('observer'):
            data.observers.append({
                'name': o.get('name', ''), 'type': o.get('type', ''),
                'enabled': o.get('enabled', 'true')})

    # ---- 参数扫描检测 ----
    if parse_ok:
        ps_node = root.find('parameter-sweep')
        if ps_node is not None:
            pss = ps_node.find('parm-sweep')
            if pss is not None and pss.get('issweep') == '1':
                data.has_param_sweep = True
                pm = pss.find('parm')
                if pm is not None:
                    data.param_sweep_info = (
                        f"变量={pm.get('variable','')}, "
                        f"范围={pm.get('start','')}~{pm.get('end','')}, "
                        f"点数={pm.get('times','')}")

    # ---- STP 自动发现 ----
    base_name = os.path.splitext(os.path.basename(tsp_file))[0]
    patterns = [
        os.path.join(tsp_dir, f'{base_name}.stp'),
        os.path.join(tsp_dir, f'{base_name}.step'),
        os.path.join(tsp_dir, f'{base_name.replace("-", "_")}.stp'),
    ]
    for p in patterns:
        if os.path.isfile(p):
            data.stp_file = p; data.has_stp = True; break
    # 子目录搜索
    if not data.has_stp:
        for root_dir, _, files in os.walk(tsp_dir):
            for f in files:
                if f.lower().endswith('.stp'):
                    data.stp_file = os.path.join(root_dir, f)
                    data.has_stp = True
                    break
            if data.has_stp:
                break

    return data


# ================================================================
# 辅助函数
# ================================================================

def _extract_number(expr: str):
    """从表达式中提取数值 (如 '3.38'  3.38, 'w/2'  None)"""
    m = re.search(r'[\d.\-]+', expr)
    if m:
        try:
            return float(m.group())
        except ValueError:
            pass
    return None


def _float(s, default=0.0):
    try:
        return float(s.strip()) if s.strip() else default
    except (ValueError, AttributeError):
        return default


def _safe_name(name: str) -> str:
    """MATLAB兼容的变量名"""
    return re.sub(r'[^a-zA-Z0-9_]', '_', name)


# ================================================================
# 命令行测试
# ================================================================

if __name__ == '__main__':
    import sys
    tsp = sys.argv[1] if len(sys.argv) > 1 else None
    if not tsp:
        tsp = input('TSP 文件路径: ').strip().strip('"')
    data = parse_tsp(tsp)
    print(f'变量: {len(data.vars)}')
    print(f'材料: {len(data.materials)}')
    for m in data.materials:
        print(f'  - {m.name}: er={m.epsr}, mur={m.mur}')
    print(f'频段: {len(data.freq)}')
    for f in data.freq:
        print(f'  - {f.start}~{f.stop} GHz, step={f.step}')
    print(f'端口: {len(data.ports)}')
    print(f'STP: {data.stp_file if data.has_stp else "未找到"}')
    print(f'单位: {data.units}')
    print(f'几何体: {len(data.solids)}')
    print(f'内置扫参: {data.has_param_sweep} ({data.param_sweep_info})')
