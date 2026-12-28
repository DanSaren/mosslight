#!/usr/bin/python3 -I
"""Tries the terminal's spells without a screen: every one in windows from tiny to huge, names of files that would like
to command the terminal, somebody who types before the greeting is over, and dungeons that play themselves to the end.
  tests/terminal.py [PROGRAM]     another build of native/realm, such as one made with EXTRA=-fsanitize=address"""
import concurrent.futures as cf, fcntl, os, pty, select, shutil, signal, struct, subprocess, sys, tempfile, termios, time
ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__))); REALM = os.path.realpath(sys.argv[1]) if len(sys.argv) > 1 else ROOT + '/native/realm'
HOME = tempfile.mkdtemp(prefix='mosslight-term.'); bad = []
os.makedirs(HOME + '/.config/mosslight'); os.makedirs(HOME + '/.local/share/mosslight'); os.makedirs(HOME + '/.cache/mosslight'); os.makedirs(HOME + '/road/deep/deeper')
shutil.copy(ROOT + '/shell/core/defaults.json', HOME + '/x.json')
open(HOME + '/.config/mosslight/term.env', 'w').write('ML_A="237;181;74"\nML_B="143;181;103"\nML_E="140;106;56"\nML_D="198;180;143"\nML_T="245;233;205"\nML_R="224;96;74"\nML_BG="0;0;0"\nML_SPELL="185;140;255"\nML_PLACE="' + ROOT + '/shell/worlds/forest"\nML_TAGS="forest cave"\nML_NAME="Test"\nML_GREET="1"\nML_PROMPT="1"\nML_FACE="hearts"\nML_TALES="1"\nML_WELCOME="scene"\nML_SKY="auto"\n')
open(HOME + '/.local/share/mosslight/journal.json', 'w').write('{"xp": 99, "calling": "mage", "quests": [{"t": "A \\u001b]0;evil\\u0007 quest \\ud83d\\ude00", "done": false}, {"t": "", "done": true}, {}], "fish": {"dace": {"n": 1, "best": 3}}}')
evil = 'evil\x1b]0;owned\x07\x1b[2J'
for n in (evil, 'wide \u754c\u754c\u754c name', 'x' * 200, '-n', 'a.png'): open(HOME + '/road/' + n, 'w').write('hello\n')
os.symlink('/nowhere/at/all', HOME + '/road/link'); os.mkdir(HOME + '/road/' + evil + 'dir')
env = {'HOME': HOME, 'PATH': '/usr/bin', 'TERM': 'foot', 'LANG': 'C.UTF-8', 'USER': 'hero', 'XDG_RUNTIME_DIR': HOME, 'ASAN_OPTIONS': 'detect_leaks=0', 'SHELL': '/bin/bash'}
def play(cmd, size, keys=(), limit=25):
    """runs it in a terminal of that size; keys: (after so many seconds, bytes). Returns what it wrote, and its result"""
    pid, fd = pty.fork()
    if not pid:
        time.sleep(.05); os.chdir(HOME + '/road'); os.execve(cmd[0], cmd, env)
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack('HHHH', size[1], size[0], 0, 0)); out, t0, keys = b'', time.time(), list(keys)
    while True:
        t = time.time() - t0
        if keys and t > keys[0][0]: os.write(fd, keys.pop(0)[1])
        if t > limit: os.kill(pid, signal.SIGKILL); os.waitpid(pid, 0); os.close(fd); return out, 'did not end'
        if select.select([fd], [], [], .03)[0]:
            try: d = os.read(fd, 65536)
            except OSError: d = b''
            if not d: break
            out += d
    st = os.waitpid(pid, 0)[1]; os.close(fd); return out, os.waitstatus_to_exitcode(st)
def spell(job):
    args, size, keys, fine = job; out, r = play([REALM, *args], size, keys)
    name = f"{' '.join(args)[:40]!r} at {size[0]}x{size[1]}"
    if r not in fine: bad.append(f'{name}: ended with {r}: {out[-600:]!r}')
    if b'\x1b]0;' in out or (b'\x1b[2J' in out and b'\x1b[?1049h' not in out): bad.append(f'{name}: let a file name command the terminal')
    if b'\x1b[?25l' in out and out.rfind(b'\x1b[?25h') < out.rfind(b'\x1b[?25l'): bad.append(f'{name}: left the cursor hidden')
    if b'\x1b[?1049h' in out and b'\x1b[?1049l' not in out: bad.append(f'{name}: did not give the window back')
quick = [['spells'], ['names'], ['hero'], ['say', 'hello there, how are you'], ['say', '-w', 'owl'], ['say', evil], ['quest'], ['loot'], ['loot', '/usr/bin'], ['map'], ['map', '/usr'], ['inspect', evil, 'x' * 200, 'link', '.', '-n'], ['fishing', 'book'], ['greet'], ['greet', '3'], ['guess', 'gti'], ['guess', evil], ['arrive', HOME + '/road/deep'], ['cast', 'true'], ['cast', 'echo one; false'], ['cast', 'no-such-program-here'], ['nonsense']]
fine = {'cast': (0, 1, 127), 'guess': (127,), 'nonsense': (127,)}
sizes = [(12, 5), (40, 12), (80, 24), (210, 60)]
jobs = [(a, s, [(.4, b'')], fine.get(a[0], (0,))) for a in quick for s in sizes]
jobs += [(a, s, [(.5, b' '), (.7, b'\x1b[A\x1b[C'), (.9, b'1b'), (1.2, last)], (0,)) for a, last in ((['camp'], b'q'), (['camp', '1'], b'\x03'), (['fishing'], b'q'), (['delve', 'watch', '5'], b'q'), (['delve'], b'\x1b'), ) for s in sizes]
for j in jobs:   # leaving the dungeon is asked twice
    if j[0] == ['delve']: j[2].append((1.6, b'y'))
jobs += [(['warp', 'deep'], (80, 24), [], (0,)), (['warp', 'nowhere'], (80, 24), [], (1,)), (['warp'], (80, 24), [(.6, b'dee'), (.9, b'\n')], (0,)), (['warp'], (30, 8), [(.6, b'\x1b')], (130,))]
def shell(face):
    """somebody types while the greeting still plays: nothing may be lost, and nothing may be printed as an error"""
    h = tempfile.mkdtemp(dir=HOME); shutil.copytree(HOME + '/.config', h + '/.config'); shutil.copytree(HOME + '/.local', h + '/.local'); p = h + '/.config/mosslight/term.env'; s = open(p).read().replace('"hearts"', f'"{face}"'); open(p, 'w').write(s)
    pid, fd = pty.fork()
    if not pid: os.chdir(h); os.execve('/bin/bash', ['bash', '--rcfile', ROOT + '/bin/termrc', '-i'], dict(env, HOME=h))
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack('HHHH', 30, 100, 0, 0)); out, t0, sent = b'', time.time(), 0
    lines = [(.25, b'echo early$((40+2))\n'), (2.5, b'false\n'), (2.8, b'mkdir -p a/b; cd a/b; echo at:${PWD##*/}\n'), (3.3, b'type -t hero warp quest; exit 7\n')]
    while time.time() - t0 < 12:
        if sent < len(lines) and time.time() - t0 > lines[sent][0]: os.write(fd, lines[sent][1]); sent += 1
        if select.select([fd], [], [], .05)[0]:
            try: d = os.read(fd, 65536)
            except OSError: break
            if not d: break
            out += d
    else: os.kill(pid, signal.SIGKILL)
    r = os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]); os.close(fd)
    if r != 7: bad.append(f'prompt {face}: the shell ended with {r}')
    for w in (b'early42', b'at:b', b'function'):
        if w not in out: bad.append(f'prompt {face}: "{w.decode()}" is missing: {out[-900:]!r}')
    for w in (b'syntax error', b'unbound', b'bad substitution', b'command not found'):
        if w in out: bad.append(f'prompt {face}: {out[-900:]!r}')
def dungeon(seed):
    r = subprocess.run([REALM, 'delve', '--bot', str(seed), '9000', '--god'], env=env, capture_output=True, text=True, timeout=50)
    if r.returncode or not r.stdout.startswith('won'): bad.append(f'dungeon {seed} could not be finished: {r.stdout}{r.stderr[-500:]}')
def drawings():
    for d, _, files in list(os.walk(ROOT + '/terminal/art')) + list(os.walk(ROOT + '/shell/worlds')):
        for f in files:
            if not f.endswith('.txt'): continue
            for i, l in enumerate(open(d + '/' + f, encoding='utf-8'), 1):
                a, _, m = l.rstrip('\n').partition('¦')
                if m.strip() and not l.startswith('#') and len(m.rstrip()) > len(a): bad.append(f'{f}:{i}: more colours than letters')
    ids = lambda p: {f.rsplit('.', 1)[0] for f in os.listdir(ROOT + p)}
    for x in ids('/shell/companions') - ids('/terminal/art/friends'): bad.append(f'the companion {x} has no drawing in terminal/art')
    for x in ids('/shell/worlds'):
        if not os.path.exists(f'{ROOT}/shell/worlds/{x}/letters.txt'): bad.append(f'the world {x} has no letters.txt')
try:
    play([REALM, 'arrive', HOME], (80, 24)); play([REALM, 'arrive', HOME + '/road/deep/deeper'], (80, 24)); drawings()
    if len(sys.argv) < 2: os.environ.pop('REALM', None)
    with cf.ThreadPoolExecutor(8) as many, cf.ThreadPoolExecutor(max(1, min(2, (os.cpu_count() or 2) - 1))) as few:
        todo = [many.submit(spell, j) for j in jobs] + [many.submit(shell, f[:-3]) for f in sorted(os.listdir(ROOT + '/terminal/prompts'))] + [few.submit(dungeon, s) for s in range(1, 25)]
        for t in todo: t.result()
finally: shutil.rmtree(HOME, ignore_errors=True)
for b in bad: print('NOT OK ', b)
print(f'{len(todo)} things tried: ' + (f'{len(bad)} went wrong.' if bad else 'all fine.')); sys.exit(bool(bad))
