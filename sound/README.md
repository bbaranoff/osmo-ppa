# osmo-banc-sound

A live microphone for the voice of the GSM bench.

The voice of the bench records **the default input** (`pont.vsp_audio`: `parec @DEFAULT_SOURCE@`; gapk; the
loopback to `gsm_mic`). On a laptop that default is often the **headset jack**: with no headset plugged in it
gives **exact zeros**, the DSP codes silence and the other end hears nothing, while the built-in microphone
works and nobody listens to it (seen 2026-12-07: `calypso_pcm_ul` at 8000 samples/s, all zero).

`banc-son` (user service `osmo-banc-sound`, in the desktop session, enabled for every user at install):

- a recording of the bench on a hardware input that gives only zeros is **moved** to the first input that
  has a signal, which becomes the **default input** (the next start of the voice takes it);
- a microphone at 90 % or more is brought down to **40 %** (at 100 % a built-in microphone clips at 32767);
- a **muted** input is never judged (the mute is your choice); a real microphone, even in a silent room, is
  never exact zero.

```sh
banc-son etat                       # the inputs, which is dead, who records what (changes nothing)
banc-son                            # once
systemctl --user status osmo-banc-sound
journalctl --user -u osmo-banc-sound
```

Settings: `/etc/default/osmo-banc-sound` (`BANC_SON=0` to disable, `BANC_SON_APPS`, `BANC_SON_VOLUME`,
`BANC_SON_PERIODE`), then `systemctl --user restart osmo-banc-sound`.

Package `osmo-banc-sound`, built by `ppa.sh` from `sound/` (`assemble.sh`); a dependency of `osmo-dsp` and
`osmo-grgsm`.
