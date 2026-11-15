"""Create the original Midnight Run score using only Python's standard library.

Two synchronized 8-bar stems, 120 BPM, mono 16-bit PCM at 22050 Hz.
Run this file to rebuild the shipped music; Python is not needed to play.
"""
from array import array
from pathlib import Path
import math
import random
import wave

RATE = 22050
DURATION = 16
COUNT = RATE * DURATION
TAU = math.tau
rng = random.Random(2026)
theme = [0.0] * COUNT
pursuit = [0.0] * COUNT


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def add(buffer, start, duration, voice):
    # Wrap tails around the loop boundary for a seamless repeating score.
    for i in range(int(duration * RATE)):
        buffer[(int(start * RATE) + i) % COUNT] += voice(i / RATE, duration)


def pluck(note, volume):
    frequency = hz(note)

    def voice(t, duration):
        env = min(1.0, t * 250) * math.exp(-t * 10) * min(1.0, (duration - t) * 100)
        return volume * env * (math.sin(TAU * frequency * t) + 0.25 * math.sin(TAU * frequency * 2 * t))

    return voice


chords = [(45, 60, 64, 69), (41, 60, 65, 69), (48, 60, 64, 67), (43, 59, 62, 67)]
for bar in range(8):
    root, *notes = chords[bar % 4]
    start = bar * 2.0
    for note in notes:
        frequency = hz(note)

        def pad(t, duration, f=frequency):
            envelope = math.sin(math.pi * t / duration) ** 2
            return 0.037 * envelope * (math.sin(TAU * f * t) + 0.35 * math.sin(TAU * f * 1.003 * t))

        add(theme, start, 2.3, pad)
    for step in range(8):
        note = root if step % 4 != 3 else root + 12
        add(theme, start + step * 0.25, 0.23, pluck(note, 0.17))
        arp = notes[[0, 1, 2, 1, 0, 2, 1, 2][step]] + 12
        add(theme, start + step * 0.25, 0.32, pluck(arp, 0.058))
    for step in range(16):
        note = notes[[0, 1, 2, 1][step % 4]] + 12
        add(pursuit, start + step * 0.125, 0.16, pluck(note, 0.075))
        if step % 2 == 0:
            def hat(t, duration):
                return (rng.random() * 2 - 1) * math.exp(-t * 100) * min(1, t * 2000) * 0.08
            add(pursuit, start + step * 0.125, 0.07, hat)
    for beat in range(4):
        def kick(t, duration):
            return math.sin(TAU * (48 * t + 1.4 * (1 - math.exp(-t * 32)))) * math.exp(-t * 20) * min(1, t * 1000) * 0.33
        add(pursuit, start + beat * 0.5, 0.3, kick)
        if beat % 2 == 1:
            def snare(t, duration):
                noise = (rng.random() * 2 - 1) * 0.18 + math.sin(TAU * 185 * t) * 0.09
                return noise * math.exp(-t * 23) * min(1, t * 1000)
            add(pursuit, start + beat * 0.5, 0.22, snare)

for name, samples in [("midnight_theme.wav", theme), ("pursuit_layer.wav", pursuit)]:
    peak = max(abs(sample) for sample in samples)
    assert 0.01 < peak < 1.0, (name, peak)
    pcm = array("h", (round(sample * 32767) for sample in samples))
    destination = Path(__file__).parent / name
    with wave.open(str(destination), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(pcm.tobytes())
    print(f"Created {name}: {DURATION}s, peak {peak:.3f}, {destination.stat().st_size} bytes")
