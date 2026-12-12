"""Check the firmware serializer against the real Python receiver on a host."""
from pathlib import Path
import subprocess
import tempfile
import unittest

from analyze_rig import read_capture


class PacketTest(unittest.TestCase):
    def test_firmware_stream(self):
        source = Path(__file__).resolve().parents[1] / "firmware/rig/test/packet.cpp"
        with tempfile.TemporaryDirectory() as directory:
            binary = Path(directory) / "packet"
            capture = Path(directory) / "capture.bin"
            subprocess.run(["c++", "-std=c++17", "-Wall", "-Wextra", "-Werror",
                            str(source), "-o", str(binary)], check=True)
            capture.write_bytes(subprocess.check_output([str(binary)]))
            self.assertEqual(capture.stat().st_size, 838)
            data = read_capture(capture)
            self.assertEqual(data.sequences, [0xffffffff, 0])
            start = 0x0123456789abcdef
            self.assertEqual(data.timestamps_us, [start, start + 10000])
            for block in data.samples:
                self.assertEqual(block.tolist(), [[i, 4095 - i] for i in range(100)])


if __name__ == "__main__":
    unittest.main()
