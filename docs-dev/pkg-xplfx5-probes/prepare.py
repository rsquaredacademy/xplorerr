from pathlib import Path
import shutil, subprocess
root = Path.cwd()
stage = root / '.pkg-xplfx5-tmp/current'
stage.mkdir(exist_ok=True)
files = subprocess.check_output(['git','ls-files','-z']).decode().split('\0')
files += ['tests/testthat/test-app-xplfx5-findings.R']
for name in filter(None, files):
    if name.split('/')[0] in ('docs','revdep','pkgdown','.github'): continue
    src = root / name
    if not src.is_file(): continue
    dst = stage / name
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)
