"""PyInstaller 编译脚本
产物:
  dist/waveda2comsol.exe       — 命令行版 (控制台)
  dist/WavEDA2COMSOL_GUI.exe   — 图形界面版 (无控制台, 支持批量转换)
"""
import subprocess, sys, os
os.chdir(os.path.dirname(os.path.abspath(__file__)))

# 通用参数
BASE = [sys.executable, '-m', 'PyInstaller', '--clean', '--noconfirm']
ADD_DATA = ['--add-data', f'tsp_parser.py{os.pathsep}.']

def build(name, script, windowed=False):
    print(f'\n=== 编译 {name}.exe ===')
    cmd = BASE + ['--name', name, '--onefile'] + ADD_DATA
    if windowed:
        cmd += ['--windowed']  # GUI: 无控制台窗口
    cmd.append(script)
    print(' '.join(cmd))
    subprocess.run(cmd, check=True)
    size = os.path.getsize(f'dist/{name}.exe')
    print(f'[OK] dist/{name}.exe ({size/1024/1024:.1f} MB)')

if __name__ == '__main__':
    # 图形界面版 (无控制台, 批量转换)
    build('WavEDA2COMSOL_GUI', 'waveda2comsol_gui.py', windowed=True)
    # 命令行版 (控制台, 单文件)
    build('waveda2comsol', 'waveda2comsol.py', windowed=False)
    print('\n==== 编译完成 ====')
