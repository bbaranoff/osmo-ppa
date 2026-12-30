# osmo-banc-demo

```sh
# once: the apt repository of c54x.org and its key, then Osmocom's
sudo curl -fsSL https://c54x.org/git/api/packages/c54x/debian/repository.key -o /etc/apt/keyrings/c54x.asc
echo "deb [signed-by=/etc/apt/keyrings/c54x.asc] https://c54x.org/git/api/packages/c54x/debian noble main" | sudo tee /etc/apt/sources.list.d/c54x.list
sudo apt update && sudo apt install -y osmo-banc-repo && sudo apt update

sudo apt install demo               # = osmo-banc-demo: osmo-dsp, asciinema, tmux, figlet
demo                                # the whole demo, recorded: ~/osmo-banc-demo-DATE.cast
demo --rejouer                      # replays it (full-screen terminal, large font): for the projector
demo --sans-enreg                   # live, without recording
demo --stop                         # stops the demo and the bench
```

What it plays, typed live in tmux and recorded by asciinema (dspcon, qosmocon and mobile are killed first):

| | what |
|---|---|
| the little script | `apt update`, `apt upgrade -y`, `cat /etc/os-release`, `uname -a`, `date`: a plain, up-to-date Ubuntu |
| tab 1 reseau | `interface stop; osmocom stop; pbx stop`, then `interface && osmocom && pbx`, then `dspcon` |
| tab 2 qosmocon | `qosmocon`: QEMU Calypso and the layer 1 firmware |
| tab 3 mobile | `mobile`, left to register (`service is normal`) |
| the round 1 -> 2 -> 3 -> 4 | each tab again, explained; then in tab 4 |
| tab 4 appel | `banc-son` (the microphone: a dead input is switched to a live one), then `telnet 0 4247`: `enable`, `show ms`, `call 1 600` (Asterisk's echo), `call 1 hangup` |
| the end | the text on screen, still with the former Launchpad PPA: `sudo add-apt-repository ppa:pl4ystore/ppa`, `sudo apt update`, `sudo apt install demo` |

The DSP ROM and the layer 1 firmware are fetched first only when they are missing (they are in no package).
Subtitles explain every step on two yellow lines at the bottom; the tab bar stays on top.

**Made for a large room (CCC, 1500 seats)**: the recording is locked on a small grid (`DEMO_TAILLE=70x20`),
so that projected full width every character is huge; each step opens with a full-screen figlet title;
programs are shown one at a time, never as a mosaic of panes.

The bench keeps running after the demo, in its tabs (`tmux attach -t osmo-demo`; `demo --stop` stops everything). Settings: `DEMO_TAILLE`, `DEMO_FRAPPE` (s per character),
`DEMO_APPEL` (s of call), `DEMO_SYSTEME=0`, `DEMO_CAMPE_MAX`, `DEMO_FICHIER`
(`demo --help`). The pilot's log: `/tmp/osmo-demo-pilote.log`.
