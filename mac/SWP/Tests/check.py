"""Test the Swift reader using real analyzer output and synthetic optical inputs."""
import json
import struct
from pathlib import Path
import subprocess
import sys
import tempfile

app = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(app.parents[1] / 'tools'))
from analyze_rig import POSITIONS, analyze, synthetic_capture, crc8


def check(root):
    files = [root / (name + '.bin') for name in POSITIONS]
    for i, file in enumerate(files):
        file.write_bytes(synthetic_capture(500 + i * 1000))
    good = files[0].read_bytes()
    (root / "short.bin").write_bytes(good[:-1])
    (root / "dropped.bin").write_bytes(good[:419] + good[838:])
    (root / "clock.bin").write_bytes(synthetic_capture(500, dma_interval_us=10500))
    for name, offset, value in [('header', 0, b'xxxx'), ('adc', 18, b'\xff\xff'),
                                ('backwards', 427, struct.pack('<Q', 1)), ('corrupt', 20, b'\x02')]:
        changed = bytearray(good)
        changed[offset:offset+len(value)] = value
        start = offset // 419 * 419
        if name != 'corrupt':
            changed[start + 418] = crc8(changed[start:start + 418])
        (root / (name + '.bin')).write_bytes(changed)
    result = analyze(files, 200, root / 'pass', 0.6, 2.5, 0.7)
    files[-1].write_bytes(synthetic_capture(2500, contrast=0.4))
    analyze(files, 200, root / 'fail', 0.6, 2.5, 0.7)
    analyze(files, 200, root / 'custom', 0.6, 2.5, 2/3)
    for name, data in {
        'missing': json.dumps(dict(result, captures={})),
        'invalid': '{',
        'contradiction': json.dumps(dict(result, passed=False)),
        'oversize': json.dumps(result) + ' ' * 1_048_576,
    }.items():
        (root / name).mkdir()
        (root / name / 'summary.json').write_text(data)
    subprocess.run(['swiftc', '-swift-version', '6', '-module-cache-path', str(root / 'cache'),
                    *sorted((app / 'Model').glob('*.swift')), *sorted((app / 'Tests').glob('*.swift')),
                    '-o', root / 'contract'], check=True)
    subprocess.run([root / 'contract', root, app / 'Example.json'], check=True)


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as directory:
        check(Path(directory))
