#!/usr/bin/env python3
"""Prime Lens Camera 셔터음 합성 (직접 만든 소리 → 라이선스 문제 없음, CREDITS.md 참고).

부드러운 기계식 리프 셔터: '열림' 딸깍(0ms) + '닫힘' 딸깍(약 55ms).
각 딸깍 = 짧게 감쇠하는 금속 공진(2.1kHz·3.4kHz) + 저역 '툭'(170Hz) + 저역 통과한 노이즈.
같은 파형을 두 크기로 저장한다 (44.1kHz, 16bit, mono):
  - assets/sounds/shutter.wav    피크 -14 dBFS: AOSP 기본 camera_click.ogg 보다 50ms 창 RMS 기준 약 8dB 작게
                                 (체감 약 55%). 한국 밖: 시스템 음량·무음 모드를 따름.
  - assets/sounds/shutter_kr.wav 피크 -6 dBFS (+8 dB): AOSP 기본 셔터음과 같은 크기. 한국: 제조사가
                                 TTA 표준(60~68 dBA)에 맞춰 둔 '강제 셔터음' 스트림으로 재생 → 기본 카메라와
                                 같은 크기가 되도록 맞춘 것. dBA 는 박스에서 잴 수 없음(실기기 측정 필요).
실행: python3 tool/synth_shutter.py
"""
import wave
import numpy as np

SR = 44100
PEAK_DBFS = -14.0
PEAK_DBFS_KR = -6.0  # +8 dB = AOSP 기본 셔터음 크기
rng = np.random.default_rng(7)


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def click(length_s, gain, bright):
    n = int(length_s * SR)
    t = np.arange(n) / SR
    noise = lowpass(rng.standard_normal(n), 2500 * bright) * np.exp(-t / 0.004)
    ping = (np.sin(2 * np.pi * 2100 * t) * 0.5 + np.sin(2 * np.pi * 3400 * t) * 0.25) * np.exp(-t / 0.006) * bright
    thump = np.sin(2 * np.pi * 170 * t) * np.exp(-t / 0.012) * 0.9
    attack = np.minimum(1.0, t / 0.0008)  # 0.8ms 페이드인 (딱딱한 클릭 방지)
    return (noise * 0.8 + ping + thump) * attack * gain


total = np.zeros(int(0.16 * SR))
for start, gain, bright in [(0.000, 1.0, 1.0), (0.055, 0.75, 0.7)]:
    c = click(0.08, gain, bright)
    i = int(start * SR)
    total[i:i + len(c)] += c[: len(total) - i]

# 꼬리 페이드아웃 + 피크 정규화
fade = int(0.02 * SR)
total[-fade:] *= np.linspace(1, 0, fade)
total /= np.max(np.abs(total))


def write(path, peak_dbfs):
    x = total * (10 ** (peak_dbfs / 20))
    pcm = (x * 32767).astype('<i2')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    rms = 20 * np.log10(np.sqrt(np.mean(x ** 2)))
    print(f'{path}: peak {peak_dbfs:.1f} dBFS, rms {rms:.1f} dBFS, {len(x)/SR*1000:.0f} ms')


write('assets/sounds/shutter.wav', PEAK_DBFS)
write('assets/sounds/shutter_kr.wav', PEAK_DBFS_KR)
