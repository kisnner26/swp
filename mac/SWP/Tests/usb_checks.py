"""Act as the rig on a macOS pseudo-terminal, including split packets and startup noise."""
import os
import pty
import select
import subprocess
import time


def command(fd):
    assert select.select([fd], [], [], 6)[0], "no llegó el comando del mac"
    return os.read(fd, 1)


def check_usb(root):
    source = (root / 'session60/top.bin').read_bytes()[:41900]
    for mode in ('ok', 'corrupt', 'disconnect', 'cancel', 'idle', 'existing'):
        output = root / (mode + '.usb')
        if mode == 'existing':
            output.write_bytes(b'original')
        master, slave = pty.openpty()
        try:
            with subprocess.Popen([root / 'contract', '--usb', os.ttyname(slave), output, mode]) as app:
                try:
                    if mode != 'existing':
                        assert command(master) == b'S'
                        if mode == 'disconnect':
                            os.close(master)
                            master = None
                        else:
                            if mode != 'idle':
                                os.write(master, b'boot SWP0' + bytes(420) + source[:2])
                                time.sleep(0.02)
                                payload = bytearray(source[2:])
                                if mode == 'corrupt':
                                    payload[800] ^= 1
                                    payload = payload[:1000]
                                if mode == 'cancel':
                                    payload = payload[:4200]
                                for offset in range(0, len(payload), 251):
                                    assert select.select([], [master], [], 3)[1]
                                    chunk = payload[offset:offset + 251]
                                    assert os.write(master, chunk) == len(chunk)
                            assert command(master) == b'X'
                    assert app.wait(timeout=6) == 0
                finally:
                    if app.poll() is None:
                        app.kill()
            if mode == 'ok':
                assert output.read_bytes() == source
            elif mode == 'existing':
                assert output.read_bytes() == b'original'
            else:
                assert not output.exists()
        finally:
            if master is not None:
                os.close(master)
            os.close(slave)
    print("usb virtual verificado en seis escenarios")
