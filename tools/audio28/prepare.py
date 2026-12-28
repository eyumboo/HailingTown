"""Build gapless Godot loops and short cues from the local Sound recordings."""
from pathlib import Path
import json
import math
import os
import subprocess
import wave

import numpy as np


ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / ".tools" / "audio28"
DEST = ROOT / "game" / "audio"
FF = os.environ.get("FFMPEG") or str(next((ROOT / ".tools" / "preview" /
                                          "imageio_ffmpeg" / "binaries").glob("ffmpeg*.exe")))
RATE = 48000


def source(name):
    with wave.open(str(SRC / (name + ".wav")), "rb") as stream:
        assert stream.getframerate() == RATE and stream.getnchannels() == 2
        return np.frombuffer(stream.readframes(stream.getnframes()), "<i2").reshape(-1, 2) / 32768


def wave_file(path, data):
    with wave.open(str(path), "wb") as out:
        out.setnchannels(2)
        out.setframerate(RATE)
        out.setsampwidth(2)
        out.writeframes(np.rint(data * 32767).clip(-32768, 32767).astype("<i2").tobytes())


def ffmpeg(*args):
    return subprocess.run([FF, "-hide_banner", "-y", *map(str, args)],
                          capture_output=True, check=True).stderr.decode("utf-8", errors="replace")


def render_loop(key, period, blend, target):
    x = source(key)
    n = round(RATE * period)
    length = round(RATE * blend)
    y = x[:n].copy()
    if length:
        ratio = np.sin(np.linspace(0, math.pi / 2, length)[:, None]) ** 2
        y[:length] = x[n:n+length] * (1 - ratio) + y[:length] * ratio
    else:
        # The raw town, grassland and dive themes each span complete phrases.
        # Preserve the whole bar and soften only the two edges at the join.
        ramp = np.linspace(0, 1, 240)[:, None]
        y[:240] *= ramp
        y[-240:] *= ramp[::-1]
    temp = SRC / ("loop_" + key + ".wav")
    wave_file(temp, y)
    trace = ffmpeg("-i", temp, "-af", "loudnorm=I=-22:TP=-3:LRA=10:print_format=json",
                   "-f", "null", "-")
    reading = json.loads(trace[trace.rfind("{"):trace.rfind("}") + 1])
    db = min(target - float(reading["input_i"]), -4 - float(reading["input_tp"]))
    y *= 10 ** (db / 20)
    wave_file(temp, y)
    ogg = DEST / (key + ".ogg")
    ffmpeg("-v", "error", "-i", temp, "-c:a", "libvorbis", "-q:a", 5, ogg)
    ffmpeg("-v", "error", "-xerror", "-i", ogg, "-f", "null", "-")
    print("%-10s %6.2fs %6.1f LUFS  peak %.1f dBTP" %
          (key, period, float(reading["input_i"])+db, float(reading["input_tp"])+db))


def extract(bank, start, end):
    return source("foley"+str(bank))[round(start*RATE):round(end*RATE)].copy()


def limit(x, peak, rms):
    power = np.mean(x*x, axis=1)
    audible = power[power > np.max(power)*0.0005]
    gain = min(10**(rms/20) / np.sqrt(np.mean(audible)), 10**(peak/20) / np.max(abs(x)))
    return x * gain


def pitched(x, ratio):
    locations = np.arange(0, len(x), ratio)
    return np.stack([np.interp(locations, np.arange(len(x)), channel) for channel in x.T], axis=1)


def overlay(x, sample, seconds):
    start = int(RATE*seconds)
    result = np.zeros((max(len(x), len(sample)+start), 2))
    result[:len(x)] += x
    result[start:start+len(sample)] += sample
    return result


def cue(key, x, peak=-7, rms=-20):
    y = limit(x, peak, rms)
    y[:80] *= np.linspace(0,1,80)[:, None]
    y[-840:] *= np.linspace(1,0,840)[:, None]
    wave_file(DEST / (key+".wav"), y)


def main():
    DEST.mkdir(exist_ok=True)
    for key, duration, cross, loudness in [
        ("town", 64, 0, -20), ("wild", 60, 0, -20),
        ("dive", 60, 0, -20), ("boss", 56.25, .28, -19),
        ("battle", 24*4*60/140, .24, -19),
        ("sea", 23.5, 1.4, -27), ("wood", 19.5, 1.4, -27),
        ("abyss", 22.5, 1.4, -27), ("train", 16.5, 1.4, -27),
    ]:
        render_loop(key, duration, cross, loudness)
    click = extract(0, .14, .29)
    ping = extract(0, 2.075, 2.58)
    snap = extract(1, .018, .4)
    shine = extract(1, 2, 3.98)
    cue("click", click, -14, -27)
    cue("confirm", overlay(click * 1.4, ping, .018), -12, -25)
    cue("cancel", pitched(extract(0, 4.085, 4.29), .74), -12, -25)
    cue("hit", extract(0, 6.10, 6.49))
    cue("skill", extract(0, 8.22, 9.20))
    cue("break", extract(0, 10.04, 11.15))
    cue("capture", overlay(snap, pitched(shine, 1.65)*2.4, .18))
    cue("evolve", shine)
    cue("switch", extract(1, 4.015, 4.51))
    chime = extract(1, 5.95, 7.86)
    cue("win", overlay(chime, shine * 1.15, .17), -9, -23)
    # Slow the falling bell gesture to give a failed attempt a gentler landing.
    cue("lose", pitched(chime, .72), -12, -25)
    cue("sonar", extract(1, 10.03, 11.47), -11, -24)
    cue("chest", extract(1, 11.87, 13.37))
    cue("water", extract(2, .06, .93))
    cue("fire", extract(2, 2.04, 3.38))
    cue("thunder", extract(2, 3.96, 4.62))


if __name__ == "__main__":
    main()
