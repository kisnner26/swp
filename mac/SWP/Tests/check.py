"""Test the Swift reader using real analyzer output and synthetic optical inputs."""
import json
import struct
from pathlib import Path
import subprocess
import sys
import shutil
import tempfile
from usb_checks import check_usb

app = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(app.parents[1] / 'tools'))
from analyze_rig import POSITIONS, analyze, synthetic_capture, crc8, measure, read_capture


def dark_capture():
    block = bytearray(419)
    struct.pack_into('<4s', block, 0, b'SWP0')
    struct.pack_into('<H', block, 16, 100)
    for i in range(100):
        struct.pack_into('<HH', block, 18 + i * 4, 300, 200)
    data = bytearray()
    for n in range(100):
        struct.pack_into('<IQ', block, 4, n, n * 10000)
        block[-1] = crc8(block[:-1])
        data.extend(block)
    return bytes(data)


def full_length(root):
    folder = root / 'session60'
    folder.mkdir()
    for pos, delay, contrast in zip(POSITIONS, (500, 1500, 2500), (0.76, 0.68, 0.51)):
        second = synthetic_capture(delay, contrast=contrast)
        path = folder / (pos + '.bin')
        with path.open('wb') as output:
            for n in range(6000):
                offset = n % 100 * 419
                packet = bytearray(second[offset:offset + 419])
                struct.pack_into('<IQ', packet, 4, n, 100000 + n * 10000)
                packet[-1] = crc8(packet[:-1])
                output.write(packet)
        measure(read_capture(path), 200)[0].tofile(folder / (pos + '.f64'))


def check(root):
    full_length(root)
    files = [root / (name + '.bin') for name in POSITIONS]
    for i, file in enumerate(files):
        file.write_bytes(synthetic_capture(500 + i * 1000))
    folder = root / 'session'
    folder.mkdir()
    for pos, path in zip(POSITIONS, files):
        shutil.copy(path, folder)
        measure(read_capture(path), 200)[0].tofile(root / (pos + '.f64'))
    (folder / 'dark.bin').write_bytes(dark_capture())
    (root / 'slow.bin').write_bytes(synthetic_capture(500, period_us=20000))
    (root / 'weak.bin').write_bytes(dark_capture())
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
    subprocess.run(['swiftc', '-O', '-swift-version', '6', '-module-cache-path', str(root / 'cache'),
                    app / 'Sources' / 'GlassesLink.swift', *sorted((app / 'Model').glob('*.swift')), *sorted((app / 'Tests').glob('*.swift')),
                    '-o', root / 'contract'], check=True)
    check_usb(root)
    subprocess.run([root / 'contract', root, app / 'Example.json'], check=True)


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as directory:
        check(Path(directory))
