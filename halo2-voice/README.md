# Halo 2 voice chat, live

Makes your microphone sound like voice chat on the original Xbox. `halo2voice.exe` takes the microphone, squeezes it through a voice codec the way the Xbox did, unpacks it again and plays the result to any output you choose, without stopping. Send it to Voicemeeter and everything that listens to Voicemeeter (OBS, Discord, a game) hears the 2004 version of you. Windows 10 or 11.

## Build it

You need [git](https://git-scm.com) and 64-bit gcc for Windows (MinGW-w64) on the PATH. In this folder:

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
```

The first time this downloads two libraries into `deps`. The result is one file, `halo2voice.exe`, with no DLLs to install.

## Use it

Start `halo2voice.exe`. The first time it lists your microphones and outputs; type a number for each. It remembers them in `settings.txt`. Press Q to stop.

```text
[#######                       ] talking    waiting  10 ms  gaps 0  skipped 0
```

- **The bar** is your loudness. If it stays `silent` while you talk, use `--gain 2` or more. If it says `TOO LOUD`, use `--gain 0.5`.
- **gaps** counts moments when the output ran dry. A few in the first seconds are normal, because the program is finding out how evenly your device takes its sound. A number that keeps growing means crackling.
- **skipped** counts 10 ms pieces left out so that the delay does not grow. A few are normal.

| Option | What it does |
| --- | --- |
| `--choose` | Asks for the devices again |
| `--list` | Shows the devices and stops |
| `--input "Realtek" --output "VAIO3"` | Uses these devices; part of a name is enough |
| `--gain 2` | Makes the microphone louder, or quieter below 1 |
| `--no-gate` | Also sends the pauses, which the Xbox did not |
| `--file in.wav out.wav` | Changes a recording instead of the microphone |

### With Voicemeeter

1. In halo2voice, choose the real microphone as the input and a Voicemeeter input that nothing else uses as the output. In Voicemeeter Potato, `Voicemeeter VAIO3 Input` is a good one.
2. In Voicemeeter, look at the strip of the real microphone. Note which **B** buttons are lit, then turn all its A and B buttons off. Otherwise people hear you twice.
3. On the VAIO3 strip, light the B buttons that you noted, and no A button, or you will hear yourself with a delay.

Programs that used the microphone through Voicemeeter now get the Xbox voice, with nothing to change in them.

### With OBS

Add an **Audio Input Capture** and choose the Voicemeeter output that you lit, for example `Voicemeeter Out B3`. Mute any other source that carries the plain microphone. If your voice and the picture do not match, open **Advanced Audio Properties** and change **Sync Offset** for the source that is early.

## How close is it?

| | Halo 2 on the Xbox | This program |
| --- | --- | --- |
| Samples a second | 8,000 | 8,000 |
| Bits a second | 3,200 | 3,200 |
| Frame | 20 ms in 8 bytes | 20 ms in 8 bytes |
| Method | Sends pitch, hiss, loudness and the shape of the mouth, then builds a new voice from them | The same idea |
| Input | Every second of 16,000 samples, with no filter | The same |
| Pauses | Not sent: quieter than 600 of 32,768, for 200 ms | The same |
| Codec | Calls itself `SC.01.08.00` | [Codec 2](https://github.com/drowe67/codec2), mode 3200 |

The Xbox column comes from [halo2-xbox-libs](https://github.com/andrewnakas/halo2-xbox-libs), a study of the voice library inside the game, which its authors check against the retail program byte for byte. It is not a Microsoft document. The codec's name is a guess: Microsoft's DirectX used one called [Voxware SC03](https://documentation.help/DirectPlay/voicecodecs.htm) that also has 3,200 bits at 8,000 samples. It was not Speex.

The original codec is not used because it was never released, and the study leaves out its number tables, which exist only on the game disc. So the character is the same, but the two would not sound identical side by side.

## Speed

Measured on a Core i9-12900K:

- **Work:** about 0.07 ms for every 20 ms of sound. A graphics card would not help: sending the sound there and back takes longer than the work.
- **Delay:** about 110 to 120 ms from sound in to sound out, steady over a run. This was measured through Windows' audio system without a real microphone, so your devices and Voicemeeter add a little. Codec and framing need about 30 to 50 ms of it, the rest is Windows' audio buffers.

## Licenses

`build.ps1` downloads these; no code of theirs is in this folder.

- Codec 2 1.2.0: LGPL 2.1. If you pass `halo2voice.exe` on to others, its terms apply.
- miniaudio 0.11.25: public domain or MIT-0.
