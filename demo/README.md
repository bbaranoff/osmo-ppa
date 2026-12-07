# osmo-banc-demo

```sh
sudo apt install osmo-banc-demo     # osmo-dsp, asciinema, tmux, figlet
demo                                # the whole demo, recorded: ~/osmo-banc-demo-DATE.cast
demo --rejouer                      # replays it (full-screen terminal, large font): for the projector
demo --sans-enreg                   # live, without recording
demo --stop                         # stops the demo and the bench
```

What it plays, typed live in tmux and recorded by asciinema:

| step | what |
|---|---|
| 0 SYSTEME | `apt-get update`, `apt-get upgrade -y`, `cat /etc/os-release`, `uname -a`, `date`: a plain, up-to-date Ubuntu |
| 1 INSTALL | `apt-get install -y osmo-dsp` |
| 2 ROM | `dspcon --dl-rom-web`, `qosmocon --dl-l1-web` (fetched once, in no package) |
| 3 BANC | `osmo-all pbx`: Osmocom network, air, DSP, ARM, mobile, Asterisk |
| 4 DSP, 5 ARM, 6 MOBILE | each program full window, until the mobile is camped (`service is normal`) |
| 7 APPEL 600 | `telnet 127.0.0.1 4247`: `enable`, `show ms`, `call 1 600` (Asterisk's echo), `call 1 hangup` |

**Made for a large room (CCC, 1500 seats)**: the recording is locked on a small grid (`DEMO_TAILLE=70x20`),
so that projected full width every character is huge; each step opens with a full-screen figlet title;
programs are shown one at a time, never as a mosaic of panes.

A bench already running is stopped first (5 s to cancel). The bench keeps running after the demo
(`osmo-all attach`, `osmo-all stop`). Settings: `DEMO_TAILLE`, `DEMO_FRAPPE` (s per character),
`DEMO_APPEL` (s of call), `DEMO_SYSTEME=0`, `DEMO_INSTALL=0`, `DEMO_CAMPE_MAX`, `DEMO_FICHIER`
(`demo --help`). The pilot's log: `/tmp/osmo-demo-pilote.log`.
