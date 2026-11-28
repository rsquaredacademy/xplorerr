import os, sys, time, subprocess
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'pydeps'))
import psutil
timeout = int(os.environ.get('XPL_TIMEOUT', '600'))
cmd = ['C:/Program Files/Git/bin/bash.exe', 'C:/Users/DELL/.claude/bin/heavy-slot.sh', 'pkg-xplfx5'] + sys.argv[1:]
p = subprocess.Popen(cmd)
start = time.monotonic()
while p.poll() is None:
    try:
        children = psutil.Process(p.pid).children(recursive=True)
        too_big = any(c.memory_info().rss > 4 * 1024**3 for c in children if c.is_running())
        if too_big or time.monotonic() - start > timeout:
            print('Memory/timeout guard stopping process tree', flush=True)
            for c in reversed(children):
                try: c.kill()
                except psutil.Error: pass
            p.kill()
            sys.exit(124)
    except psutil.Error:
        pass
    time.sleep(1)
sys.exit(p.returncode)
