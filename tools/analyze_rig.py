#!/usr/bin/env python3
"""Capture and analyze the phase 0 optical rig."""
import argparse
import hashlib
import io
import json
import math
import struct
import sys
import tempfile
import time
from dataclasses import dataclass
from pathlib import Path

import numpy as np


HEADER = struct.Struct("<4sIQH")
MAGIC = b"SWP0"
PAIRS = 100
PAIR_US = 100
SIGNAL_OFFSET_US = 50
PACKET_BYTES = HEADER.size + 4 * PAIRS + 1
REFRESH_HZ = 120
HALF_US = 1e6 / REFRESH_HZ
PHASE_BINS = 400
PHASE_STEP_US = 2 * HALF_US / PHASE_BINS
POSITIONS = ("top", "center", "bottom")


class InvalidCapture(ValueError):
    """The optical or transport measurements are unsuitable for analysis."""


def crc8_byte(value):
    for _ in range(8):
        value = ((value << 1) ^ (0x07 if value & 0x80 else 0)) & 0xFF
    return value


CRC_TABLE = bytes(map(crc8_byte, range(256)))


def crc8(data):
    value = 0
    for byte in data:
        value = CRC_TABLE[value ^ byte]
    return value


@dataclass
class Acquisition:
    sequences: list
    timestamps_us: list
    samples: list

    def append(self, block):
        number = len(self.sequences) + 1
        magic, sequence, timestamp_us, pairs = HEADER.unpack_from(block)
        if magic != MAGIC or pairs != PAIRS:
            raise InvalidCapture(f"bloque {number}: cabecera inválida")
        if crc8(block[:-1]) != block[-1]:
            raise InvalidCapture(f"bloque {number}: crc8 incorrecto")
        if self.sequences and sequence != ((self.sequences[-1] + 1) & 0xFFFFFFFF):
            raise InvalidCapture(f"bloque {number}: secuencia discontinua")
        if self.timestamps_us:
            interval = timestamp_us - self.timestamps_us[-1]
            if abs(interval - PAIRS * PAIR_US) > 2000:
                raise InvalidCapture(f"bloque {number}: intervalo dma de {interval} us")
        samples = np.frombuffer(block, dtype="<u2", count=2 * PAIRS, offset=HEADER.size)
        if np.any(samples > 4095):
            raise InvalidCapture(f"bloque {number}: código adc fuera de 12 bits")
        self.sequences.append(sequence)
        self.timestamps_us.append(timestamp_us)
        self.samples.append(samples.reshape(PAIRS, 2))

    def time_axis(self):
        if len(self.timestamps_us) < 2:
            raise InvalidCapture("captura demasiado corta")
        start = self.timestamps_us[0]
        elapsed_us = np.array([stamp - start for stamp in self.timestamps_us])
        relative_pairs = PAIRS * np.arange(len(elapsed_us))
        slope, intercept = np.polyfit(relative_pairs, elapsed_us, 1)
        if abs(slope - PAIR_US) > 0.02 * PAIR_US:
            raise InvalidCapture(f"cadencia adc de {1e6 / slope:.1f} pares/s")
        timestamp_residual_us = elapsed_us - (relative_pairs * slope + intercept)
        if np.max(np.abs(timestamp_residual_us)) > 2000:
            raise InvalidCapture("deriva o salto persistente en timestamps dma")
        return slope * np.arange(len(self.samples) * PAIRS), float(slope)


def read_capture(path):
    acquisition = Acquisition([], [], [])
    with path.open("rb") as source:
        while packet := source.read(PACKET_BYTES):
            if len(packet) != PACKET_BYTES:
                raise InvalidCapture("bloque final truncado")
            acquisition.append(packet)
    return acquisition


def serial_packets(link, deadline):
    pending = bytearray()
    synchronized = False
    idle = time.monotonic() + 3
    while True:
        if time.monotonic() >= min(deadline, idle):
            raise InvalidCapture("agotado el tiempo de recepción del rig")
        chunk = link.read(PACKET_BYTES - len(pending))
        if not chunk:
            continue
        idle = time.monotonic() + 3
        pending.extend(chunk)
        if not synchronized:
            magic_at = pending.find(MAGIC)
            if magic_at < 0:
                del pending[:max(0, len(pending) - len(MAGIC) + 1)]
                continue
            del pending[:magic_at]
        if len(pending) < PACKET_BYTES:
            continue
        if not synchronized:
            _, sequence, _, pairs = HEADER.unpack_from(pending)
            if sequence != 0 or pairs != PAIRS or crc8(pending[:-1]) != pending[-1]:
                del pending[0]
                continue
            synchronized = True
        yield bytes(pending)
        pending.clear()


def capture_serial(port, seconds, destination):
    try:
        import serial
    except ImportError as exc:
        raise ValueError("instala pyserial para capturar del puerto") from exc

    target_blocks = max(2, math.ceil(seconds * 1e6 / (PAIRS * PAIR_US)))
    acquisition = Acquisition([], [], [])
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(dir=destination.parent, delete=False) as output:
            temporary = Path(output.name)
            with serial.Serial(port, baudrate=115200, timeout=0.25, write_timeout=1) as link:
                link.reset_input_buffer()
                try:
                    link.write(b"S")
                    link.flush()
                    deadline = time.monotonic() + seconds + 5
                    packets = serial_packets(link, deadline)
                    for _ in range(target_blocks):
                        packet = next(packets)
                        acquisition.append(packet)
                        output.write(packet)
                finally:
                    interrupted = sys.exc_info()[0] is not None
                    try:
                        link.write(b"X")
                        link.flush()
                        time.sleep(0.05)
                        link.reset_input_buffer()
                    except serial.SerialException:
                        if not interrupted:
                            raise
            acquisition.time_axis()
        temporary.replace(destination)
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)
    return target_blocks


def marker_edges(time_us, reference):
    low, high = np.percentile(reference, (10, 90))
    span = high - low
    if span < 64:
        raise InvalidCapture("marcador de referencia sin amplitud suficiente")
    narrow_indices = np.flatnonzero((reference <= low + 0.35 * span) |
                                    (reference >= low + 0.65 * span))
    above = reference[narrow_indices] >= low + 0.65 * span
    changes = np.flatnonzero(above[1:] != above[:-1]) + 1
    if len(changes) < 61:
        raise InvalidCapture("se necesitan al menos 30 pares completos del marcador")
    middle = low + 0.5 * span
    edges = []
    for change in changes:
        previous, current = narrow_indices[change - 1:change + 1]
        samples = reference[previous:current + 1]
        crossed = samples >= middle if above[change] else samples <= middle
        before = previous + np.flatnonzero(crossed)[0] - 1
        ratio = (middle - reference[before]) / (
            float(reference[before + 1]) - reference[before]
        )
        edges.append(time_us[before] + ratio * (time_us[before + 1] - time_us[before]))
    intervals = np.diff(edges)
    if np.any(np.abs(intervals - HALF_US) > 0.10 * HALF_US):
        raise InvalidCapture("marcador irregular o fuera de 120 hz")
    rises = np.asarray(edges)[above[changes]]
    if len(rises) < 31:
        raise InvalidCapture("se necesitan al menos 30 pares completos del marcador")
    refresh = 2e6 / np.median(np.diff(rises))
    if abs(refresh - REFRESH_HZ) > 0.02 * REFRESH_HZ:
        raise InvalidCapture(f"frecuencia del marcador equivalente a {refresh:.2f} hz")
    return rises, float(refresh), float(np.percentile(np.abs(intervals - HALF_US), 99))


def contrast_map(profile):
    """Evaluate each circular start and each width through a half period."""
    half = PHASE_BINS // 2
    samples = np.tile(profile, 2)
    areas = (samples[:-1] + samples[1:]) / 2
    integral = np.concatenate(([0.0], np.cumsum(areas)))
    starts = np.arange(PHASE_BINS)[:, None]
    widths = np.arange(1, half + 1)
    a = (integral[starts + widths] - integral[starts]) / widths
    b = (integral[starts + half + widths] - integral[starts + half]) / widths
    # tolerate roundoff at the calibrated black level
    a = np.where(np.abs(a) < 1e-9, 0, a)
    b = np.where(np.abs(b) < 1e-9, 0, b)
    result = np.full_like(a, np.nan)
    np.divide(a - b, a + b, out=result, where=(a >= 0) & (b >= 0) & (a + b > 0))
    return result


def measure(acquisition, dark):
    time_us, pair_us = acquisition.time_axis()
    samples = np.concatenate(acquisition.samples)
    rises, refresh, marker_p99_us = marker_edges(time_us, samples[:, 0])
    signal_time = time_us + SIGNAL_OFFSET_US
    phase_us = np.arange(PHASE_BINS) * PHASE_STEP_US
    rises = rises[(rises >= signal_time[0]) & (rises + phase_us[-1] <= signal_time[-1])]
    if len(rises) < 30:
        raise InvalidCapture("se necesitan al menos 30 pares completos de señal")
    corrected = samples[:, 1].astype(float) - dark
    profile = np.interp(rises[:, None] + phase_us, signal_time, corrected).mean(axis=0)
    metrics = {
        "blocks": len(acquisition.samples),
        "duration_s": len(samples) * pair_us / 1e6,
        "pairs_per_s": 1e6 / pair_us,
        "marker_refresh_hz": refresh,
        "marker_interval_error_p99_us": marker_p99_us,
        "averaged_periods": len(rises),
        "signal_rail_fraction": float(np.mean((samples[:, 1] == 0) | (samples[:, 1] == 4095))),
    }
    return contrast_map(profile), metrics


def choose_window(maps, threshold, min_width_ms, fraction):
    step_ms = PHASE_STEP_US / 1000
    required = math.ceil(fraction * len(maps))
    minimum = math.ceil(min_width_ms / step_ms - 1e-9)
    ranked = np.sort(np.where(np.isfinite(maps), maps, -np.inf), axis=0)
    limiting = ranked[-required]
    starts, columns = np.where(limiting >= threshold)
    common = None
    if len(starts):
        longest = columns.max()
        candidates = starts[columns == longest]
        best = candidates[np.argmax(limiting[candidates, longest])]
        common = (int(best), int(longest))

    eligible = limiting[:, minimum - 1:]
    strongest = None
    if np.any(np.isfinite(eligible)):
        start, column = np.unravel_index(np.argmax(eligible), eligible.shape)
        strongest = (int(start), int(column + minimum - 1))

    def describe(indices):
        if indices is None:
            return None
        start, column = indices
        values = maps[:, start, column]
        return {
            "start_ms": round(start * step_ms, 12),
            "width_ms": round((column + 1) * step_ms, 12),
            "contrast": {
                position: float(value) if np.isfinite(value) else None
                for position, value in zip(POSITIONS, values, strict=True)
            },
            "positions_meeting_threshold": int(np.count_nonzero(values >= threshold)),
        }

    return {
        "passed": common is not None and common[1] + 1 >= minimum,
        "required_positions": required,
        "best_common_window": describe(common),
        "strongest_window_at_minimum_width_or_more": describe(strongest),
    }


def write_heatmaps(out, maps, summary, threshold):
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    step_ms = PHASE_STEP_US / 1000
    half_ms = HALF_US / 1000
    winner = summary["best_common_window"] or summary["strongest_window_at_minimum_width_or_more"]
    for position, values in zip(POSITIONS, maps, strict=True):
        fig, ax = plt.subplots(layout="constrained")
        plotted = ax.imshow(
            values.T, origin="lower", aspect="auto", interpolation="nearest",
            extent=(-step_ms / 2, 2 * half_ms - step_ms / 2, step_ms / 2,
                    half_ms + step_ms / 2),
            cmap="coolwarm", vmin=-1, vmax=1,
        )
        ax.set(xlim=(0, 2 * half_ms), ylim=(0, half_ms), title=position,
               xlabel="inicio desde el flanco ascendente (ms)", ylabel="ancho (ms)")
        if winner:
            value = winner["contrast"][position]
            color = "white" if value is not None and value >= threshold else "black"
            ax.plot(winner["start_ms"], winner["width_ms"], marker="o",
                    markeredgecolor="black", markerfacecolor=color, markersize=5)
        fig.colorbar(plotted, ax=ax, label="contraste (a - b) / (a + b)")
        fig.savefig(out / f"{position}.png", dpi=150)
        plt.close(fig)


def analyze(paths, dark, out, threshold, min_width_ms, fraction):
    fingerprints = {}
    for position, path in zip(POSITIONS, paths, strict=True):
        with path.open("rb") as source:
            digest = hashlib.file_digest(source, "sha256").hexdigest()
        if digest in fingerprints:
            raise InvalidCapture(f"{position} y {fingerprints[digest]} repiten la misma captura")
        fingerprints[digest] = position
    maps, captures = [], {}
    for position, path in zip(POSITIONS, paths, strict=True):
        try:
            values, metrics = measure(read_capture(path), dark)
        except InvalidCapture as exc:
            raise InvalidCapture(f"{position}: {exc}") from exc
        maps.append(values)
        captures[position] = {"path": str(path), **metrics}
    maps = np.stack(maps)
    summary = {
        "captures": captures,
        "dark_adc": dark,
        "threshold": threshold,
        "min_width_ms": min_width_ms,
        "fraction": fraction,
        "resolution_ms": PHASE_STEP_US / 1000,
        **choose_window(maps, threshold, min_width_ms, fraction),
    }
    out.mkdir(parents=True, exist_ok=True)
    write_heatmaps(out, maps, summary, threshold)
    (out / "summary.json").write_text(json.dumps(summary, indent=2, allow_nan=False) + "\n")
    return summary


def synthetic_capture(delay_us, contrast=1.0, period_us=2 * HALF_US, dma_interval_us=10000):
    packets = []
    for block in range(100):
        time_us = (PAIRS * block + np.arange(PAIRS)) * PAIR_US
        reference = np.where((time_us - 500) % period_us < period_us / 2, 3200, 200)
        light = (time_us + SIGNAL_OFFSET_US - 500 - delay_us) % period_us < period_us / 2
        signal = 200 + np.where(light, 2000 * (1 + contrast), 2000 * (1 - contrast)) / 2
        samples = np.column_stack((reference, signal)).astype("<u2")
        packet = HEADER.pack(MAGIC, (0xFFFFFFFE + block) & 0xFFFFFFFF,
                             100000 + block * dma_interval_us, PAIRS) + samples.tobytes()
        packets.append(packet + bytes([crc8(packet)]))
    return b"".join(packets)


def selftest():
    assert PACKET_BYTES == 419
    assert crc8(b"123456789") == 0xF4
    good = synthetic_capture(500)
    first_live_block = PACKET_BYTES * 2
    live = io.BytesIO(b"ruidoSWP0" + good[:first_live_block] + good[first_live_block:])
    packets = serial_packets(live, time.monotonic() + 1)
    assert next(packets) == good[first_live_block:first_live_block + PACKET_BYTES]
    assert next(packets) == good[first_live_block + PACKET_BYTES:first_live_block + 2 * PACKET_BYTES]
    profile = np.roll(np.repeat([1000.0, 0.0], PHASE_BINS // 2), -30)
    assert contrast_map(profile)[PHASE_BINS - 10, 29] == 1
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        captures = [root / f"{position}.bin" for position in POSITIONS]
        for path, delay in zip(captures, (500, 1500, 2500), strict=True):
            path.write_bytes(synthetic_capture(delay))
        outcome = analyze(captures, 200, root / "pass", 0.6, 2.5, 0.7)
        assert outcome["passed"] and outcome["required_positions"] == 3, outcome
        best = outcome["best_common_window"]
        assert best["positions_meeting_threshold"] == 3 and best["width_ms"] >= 2.5
        assert all((root / "pass" / f"{position}.png").stat().st_size > 0 for position in POSITIONS)
        assert json.loads((root / "pass" / "summary.json").read_text()) == outcome

        captures[-1].write_bytes(captures[0].read_bytes())
        try:
            analyze(captures, 200, root / "duplicate", 0.6, 2.5, 0.7)
        except InvalidCapture as exc:
            assert "misma captura" in str(exc)
        else:
            raise AssertionError("se aceptó una copia de la primera toma")
        captures[-1].write_bytes(synthetic_capture(2500, contrast=0.4))
        outcome = analyze(captures, 200, root / "fail", 0.6, 2.5, 0.7)
        assert not outcome["passed"] and outcome["best_common_window"] is None, outcome
        relaxed = analyze(captures, 200, root / "relaxed", 0.6, 2.5, 2 / 3)
        assert relaxed["passed"] and relaxed["required_positions"] == 2, relaxed

        path = root / "invalid.bin"
        invalid_captures = (
            (good[:-1], "truncado"),
            (good[:PACKET_BYTES - 1] + bytes([good[PACKET_BYTES - 1] ^ 1]) + good[PACKET_BYTES:],
             "crc8"),
            (good[:PACKET_BYTES] + good[2 * PACKET_BYTES:], "secuencia"),
            (synthetic_capture(500, dma_interval_us=10500), "cadencia adc"),
            (synthetic_capture(500, period_us=2e6 / 100), "120 hz"),
        )
        for data, expected in invalid_captures:
            path.write_bytes(data)
            try:
                measure(read_capture(path), 200)
            except InvalidCapture as exc:
                assert expected in str(exc), exc
            else:
                raise AssertionError(f"captura inválida aceptada: {expected}")

        short_map = np.zeros((3, PHASE_BINS, PHASE_BINS // 2))
        short_map[:, -5, 58] = 0.8
        short = choose_window(short_map, 0.6, 2.5, 0.7)
        assert not short["passed"] and short["best_common_window"]["width_ms"] < 2.5
        short_map[:, -5, 59] = 0.8
        edge = choose_window(short_map, 0.6, 2.5, 0.7)
        assert edge["passed"] and edge["best_common_window"]["width_ms"] == 2.5
        short_map[2] = np.roll(short_map[2], 1, axis=0)
        assert not choose_window(short_map, 0.6, 2.5, 0.7)["passed"]
    print("selftest: pase, fallo, ventana común, límite de ancho e integridad verificados")


def main():
    parser = argparse.ArgumentParser(description="captura y análisis óptico de swp")
    parser.add_argument("--selftest", action="store_true")
    parser.add_argument("--port")
    parser.add_argument("--seconds", type=float, default=60)
    parser.add_argument("--save", type=Path)
    for position in POSITIONS:
        parser.add_argument(f"--{position}", type=Path)
    parser.add_argument("--dark", type=float)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--threshold", type=float, default=0.6)
    parser.add_argument("--min-width-ms", type=float, default=2.5)
    parser.add_argument("--fraction", type=float, default=0.7)
    args = parser.parse_args()

    paths = (args.top, args.center, args.bottom)
    analysis_requested = any(value is not None for value in (*paths, args.dark, args.out))
    capture_requested = args.port is not None or args.save is not None
    if sum((args.selftest, analysis_requested, capture_requested)) != 1:
        parser.error("elige un modo: --selftest, --port/--save o --top/--center/--bottom")
    if args.selftest:
        selftest()
        return 0

    try:
        if capture_requested:
            if not args.port or args.save is None or not math.isfinite(args.seconds) or args.seconds <= 0:
                parser.error("indica --port, --save y una duración positiva")
            count = capture_serial(args.port, args.seconds, args.save)
            print(f"captura guardada en {args.save}: {count} bloques")
            return 0

        if not all(paths) or args.dark is None or args.out is None:
            parser.error("indica --top, --center, --bottom, --dark y --out")
        if not 0 <= args.dark <= 4095 or not 0 <= args.threshold <= 1:
            parser.error("--dark debe estar entre 0 y 4095 y --threshold entre 0 y 1")
        if not 0 < args.min_width_ms <= HALF_US / 1000 or not 0 < args.fraction <= 1:
            parser.error("--min-width-ms debe ser positivo y caber en medio período; --fraction va de 0 a 1")
        summary = analyze(paths, args.dark, args.out, args.threshold, args.min_width_ms, args.fraction)
        result = "pase óptico" if summary["passed"] else "fallo óptico"
        print(f"{result}: {args.out / 'summary.json'}")
        return 0 if summary["passed"] else 1
    except (OSError, ValueError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
