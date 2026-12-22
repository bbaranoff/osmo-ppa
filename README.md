# osmo-ppa

**apt repository: <https://c54x.org/git/c54x/>** (Ubuntu 24.04, hosted on the project's Gitea; it replaces the Launchpad PPA `ppa:pl4ystore/ppa`, whose packages were copied there)

## Install and run

```sh
sudo apt install -y curl                                                       # 0. Ubuntu 24.04 does not ship curl (used by step 3)
sudo curl -fsSL https://c54x.org/git/api/packages/c54x/debian/repository.key -o /etc/apt/keyrings/c54x.asc   # 1. the bench: the key of the repository
echo "deb [signed-by=/etc/apt/keyrings/c54x.asc] https://c54x.org/git/api/packages/c54x/debian noble main" | sudo tee /etc/apt/sources.list.d/c54x.list
sudo apt update && sudo apt install -y osmo-banc-repo   # 2. Osmocom's own repository (the network): its list and its key, in the package
sudo apt update && sudo apt install -y osmo-all      # or osmo-dsp: without GNU Radio, gr-osmosdr, gr-gsm
sudo dspcon --dl-rom-web        # 3. once: the TI DSP ROM, from FreeCalypso (your choice: it is in no package); it fetches, then ends
sudo qosmocon --dl-l1-web       #    once: the layer 1 firmware, from https://github.com/bbaranoff/firmware (board/compal_e88/layer1.highram.bin and .elf, into /opt/GSM/firmware); it fetches, then ends
sudo osmo-all tmux              # 4. everything, in one tmux session
telnet 127.0.0.1 4247           #    the mobile: enable, show ms (service is normal), call 1 600 (echo test, with: osmo-all pbx)
```

Choose one, apt does the rest (programs, configurations rendered at their places):

| `sudo apt install osmo-all` | everything: the bench, GNU Radio, gr-osmosdr, gr-gsm |
|---|---|
| `sudo apt install osmo-dsp` | the same bench without GNU Radio, gr-osmosdr and gr-gsm |
| `sudo apt install demo` | (osmo-banc-demo) osmo-dsp, asciinema, tmux and the `demo` command: the bench from `apt update` to a call to 600, recorded, readable in a large room |
| `sudo apt install osmo-grgsm` | the bench with the gr-gsm layer 1 (grgsm-exe, gr-gsm, GNU Radio, gr-osmosdr), without the emulated C54x DSP |
| `sudo apt install operator-dsp` | exactly what `interface`, `osmocom`, `pbx`, `dspcon`, `qosmocon`, `mobile` need, as hard dependencies: the bench packages, osmo-stp, osmo-hlr, osmo-mgw, osmo-msc, osmo-bsc, osmo-bts-trx, osmo-sip-connector, asterisk, pulseaudio-utils, telnet ([operator-full MIGRATION.md](https://github.com/bbaranoff/operator-full/blob/main/MIGRATION.md)) |
| `sudo apt install operator-grgsm` | the same without c54x-exe (the C54x DSP), plus gr-gsm, grgsm-exe, GNU Radio, gr-osmosdr |
| `sudo apt install operator-full` | `operator-dsp`, `operator-grgsm` and every other package of the PPA: the launchers, the demo, each `osmo-banc-*` module (the old osmo-operator-full is removed by operator-dsp) |

osmo-banc-repo (line 2 above) gives apt Osmocom's repository: /etc/apt/sources.list.d/osmocom.list
and its key, /usr/share/keyrings/osmocom.asc, shipped in the package (nothing is fetched at install).
osmo-dsp, osmo-all and operator-full depend on it and on osmo-bts-trx and osmo-sip-connector; the other Osmocom
services and Asterisk are recommended: apt takes them with it.

By hand, one command per terminal:

    interface   osmocom   dspcon   qosmocon   mobile   [grgsm] [pbx]

| command | package | what |
|---|---|---|
| `osmocom` | osmo-banc-operator | the Osmocom network (STP, HLR, MGW, MSC, BSC, BTS), one cell, ARFCN 1 |
| `interface` | osmo-banc-interface | the air of the bench: the bridge BTS <-> DSP, its seed, its radio (I/Q over rtl_tcp) |
| `dspcon` | c54x-exe | the Calypso DSP (TI C54x) running its ROM |
| `qosmocon` | qosmo | the Calypso ARM in QEMU, with the layer 1 firmware |
| `mobile`, `ccch_scan`... | osmocom-bb-host | the phone's layers 2-3. `~/.osmocom/bb/mobile.cfg`: the voice by the DSP ROM (`io-handler l1phy`, with dspcon); `mobile_grgsm.cfg`: by gapk, for `grgsm_exe` |
| `grgsm capture\|decode\|livemon` | osmo-banc-interface + gr-gsm | gr-gsm on the radio of the interface, as on real air |
| `pbx` | osmo-banc-pbx | Asterisk and osmo-sip-connector. Data calls (CSD) stay in the MNCC switch of osmo-banc-operator (unit `osmo-mncc-csd`, between the MSC and osmo-sip-connector) |
| `install_configs` | osmo-banc-operator | the configurations at their places, rendered with their default values; done by the package at install |
| `osmo-all [ccch_scan] [pbx] [grgsm] [tmux]` | osmo-dsp | all of the above in one tmux session: a pane each, a window each. Data calls (CSD): `call 1 9600 data` on the VTY of the mobile, the bytes on the UNIX socket `/tmp/ms_data` (`interface instance N mobile`: `/tmp/ms_data<N>`) |

State of this text (2026-12-06). Done on the bench: registration and a call to 600 with these
programs; `grgsm capture` then `grgsm decode` on the radio (SCH and System Information read).
Done in a blank Ubuntu 24.04 container: install of operator, pbx, interface, a full build of gr-gsm. On a GitHub Ubuntu 24.04 runner: operator installs its
configurations rendered (no raw template), and keeps them when Asterisk is installed after. NOT done: the lines
above replayed together on a blank machine; `osmo-all` with the real programs (its tmux layout
was tried with stand-ins); a run of the packaged `qosmo`, `c54x-exe` and `gr-gsm` binaries.

## What is in the PPA

Launchpad takes **source** packages and builds them itself, without network. `ppa.sh` makes
them, signs them and sends them with `dput`:

| source | binary packages | from |
|---|---|---|
| osmo-banc-operator | osmo-banc-operator | [operator](https://github.com/bbaranoff/operator) (its `debian/`) |
| osmo-banc-pbx | osmo-banc-pbx | [pbx](https://github.com/bbaranoff/pbx) |
| osmo-banc-interface | osmo-banc-interface | [interface](https://github.com/bbaranoff/interface) |
| osmocom-bb-host | osmocom-bb-host | `osmocom-bb/`: OsmocomBB at a pinned commit + the bench's patch, `make nofirmware` |
| qosmo | qosmo | `qosmo/`: [qosmo](https://github.com/bbaranoff/qosmo) at a pinned commit: QEMU with the Calypso machine, qosmocon |
| c54x-exe | c54x-exe, grgsm-exe | `c54x/`: [c54x_exe](https://github.com/bbaranoff/c54x_exe) (the DSP emulator, dspcon) and [grgsm_exe](https://github.com/bbaranoff/grgsm_exe) at pinned commits |
| gr-gsm | gr-gsm | `gr-gsm/`: bkerler/gr-gsm at a pinned commit + three patches (BSIC/FN published by the receiver, grgsm_decode's optional UDP server, grgsm_livemon's `--args` reaching the osmosdr source); uses Ubuntu's gnuradio 3.10.9 and gr-osmosdr; creates the Python environment /opt/GSM/env and activates it in /etc/bash.bashrc |
| sound | osmo-banc-sound | `sound/`: `banc-son` and its user service, a live microphone for the voice (a dependency of osmo-dsp and osmo-grgsm) |
| perf (module, github.com/bbaranoff/perf) | osmo-banc-perf | `banc-rt` and its service: the chain (c54x_exe, QEMU, bridge, voice) in SCHED_RR, the BTS above it (a dependency of osmo-dsp and osmo-grgsm, recommended by c54x-exe) |
| demo | osmo-banc-demo, demo | `demo/`: the `demo` command (asciinema, tmux, figlet) |
| osmo-all | osmo-all, osmo-dsp, osmo-grgsm, osmo-banc-repo | `osmo-all/`: the three metapackages, the `osmo-all` command and osmo-banc-repo (Osmocom's repository: `repo/osmocom.list` and its key `repo/osmocom.asc`, expires 2027-12-31) |
| operator-full | operator-full | `operator-full/`: pins [operator-full](https://github.com/bbaranoff/operator-full) (the metapackages, the `operator-full` command: install, tools selection, start/stop) |

Ubuntu 24.04 has libosmocore 1.7 and no libosmo-gprs: libosmocore (and libosmo-gprs, osmo-gapk
for OsmocomBB) are in the sources of `osmocom-bb-host`, `qosmo` and `c54x-exe` and linked statically, so
these packages need no Osmocom library and replace none.

**The firmware and the TI DSP ROM are in no package.** `qosmocon --dl-l1-web` takes the layer 1
(`layer1.highram.bin` and `.elf`, Compal E88) in the
[firmware](https://github.com/bbaranoff/firmware) repository and puts it in
/opt/GSM/firmware/board/compal_e88, where qosmocon looks for it (`qosmocon -h`).
`dspcon --dl-rom-web` fetches the ROM when the user asks (`dspcon -h`).

Not sent (they keep their `debian/`, `--only` takes them): osmo-gtk, pmos, calamares, addition.
The former `no_rf` and `scripts` repositories: now in interface (the `no_rf` command is there) and split into the others.

Version: `<base>+git<date and time of the commit>.<commit>~noble<rev>`. Launchpad refuses a
version it already has: `--rev 2`.

## operator-full: three ways to install the same packages

`operator-full` (in the package, or `operator-full/operator-full` from this clone, before it is
installed) installs the core and says what is there:

    sudo operator-full install apt      # from the PPA: adds it (with its sources) and Osmocom's repository if missing, then apt install operator-full
    sudo operator-full install git      # from the git repositories: clones them, builds the same packages as the PPA (ppa.sh --binary), installs them
    sudo operator-full install source   # from the source packages of the PPA: apt source, built here, installed
    sudo operator-full source [qosmo ...]   # only the sources of the PPA, unpacked, and the machine ready to compile them
    operator-full status                # each module: installed or not, version, from the PPA or built here
    operator-full --help                # which one to type, in which case; --dry-run shows the steps of install and source

`apt source` downloads the source package of a module (as the PPA publishes it) and unpacks
it; `apt build-dep` installs what is needed to compile it. `sudo apt build-dep operator-full`
does it for every module at once: its Build-Depends are the union of theirs (compiling only, an
`apt install operator-full` does not take them). Both need the sources of the PPA
(deb-src): `operator-full install apt` enables them; by hand, on Ubuntu 24.04:

    sudo sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/pl4ystore-ubuntu-ppa-noble.sources && sudo apt update

The git and source ways build in `/usr/local/src/operator-full` (`--src DIR`), not in
/opt/GSM/<name> where the packages install their files. What they build ends in `+local1`:
for the same commit apt prefers it to the PPA's, a newer PPA version passes before it.
Both compile QEMU (qosmo): long.

## Once

1. A Launchpad account, and a PPA: <https://launchpad.net/~YOUR_ID/+activate-ppa>.
2. A GPG key, registered on Launchpad (<https://launchpad.net/~YOUR_ID/+editpgpkeys>):

       gpg --full-generate-key
       gpg --keyserver keyserver.ubuntu.com --send-keys KEY_ID
       gpg --fingerprint KEY_ID        # paste the fingerprint on Launchpad, decrypt the mail it sends

3. For the CI, in this repository (Settings > Secrets and variables > Actions):

       gpg --armor --export-secret-keys KEY_ID | gh secret set PPA_GPG_PRIVATE_KEY -R bbaranoff/osmo-ppa
       gh secret set PPA_GPG_PASSPHRASE -R bbaranoff/osmo-ppa          # asks for it; skip for a key without one
       gh variable set PPA -R bbaranoff/osmo-ppa --body ppa:pl4ystore/ppa

There is no Launchpad login on the command line for an upload: the signature of the package
is the login (`dput` sends by FTP, Launchpad checks the key).

## Sending

From GitHub: Actions > ppa > Run workflow, or

    gh workflow run ppa -R bbaranoff/osmo-ppa                       # everything
    gh workflow run ppa -R bbaranoff/osmo-ppa -f only=operator,interface
    gh workflow run ppa -R bbaranoff/osmo-ppa -f rev=2              # the same commit again

Without the secrets the workflow still builds the source packages, unsigned, and keeps them
as an artifact: nothing is sent.

From the bench (repositories in /opt/GSM):

    ./ppa.sh                                   # dry run, unsigned, into ./ppa/
    ./ppa.sh --key KEY_ID --upload ppa:pl4ystore/ppa
    ./ppa.sh --clone                           # from fresh clones of GitHub instead of /opt/GSM

Version: `0.1+git<date>.<commit>~noble<rev>`, taken from git. Launchpad refuses a version it
already has: `--rev 2`.

## Self-hosted apt repository (replaces the Launchpad PPA, 2026-12-17)

The packages are published in the Debian registry of the Gitea of c54x.org (`https://c54x.org/git/c54x/`, distribution `noble`, component `main`):

```sh
sudo curl -fsSL https://c54x.org/git/api/packages/c54x/debian/repository.key -o /etc/apt/keyrings/c54x.asc
echo "deb [signed-by=/etc/apt/keyrings/c54x.asc] https://c54x.org/git/api/packages/c54x/debian noble main" | sudo tee /etc/apt/sources.list.d/c54x.list
sudo apt update && sudo apt install osmo-banc-repo operator-full
```

- **Your own packages**: `./ppa.sh --binary --out DIR` builds `.deb` for this machine, `GITEA_TOKEN=... ./publish.sh DIR/*.deb` publishes them (any Gitea user can do it in their own namespace: `GITEA_OWNER=<you>`).
- **Built on the VPS**: `vps/c54x-build` (installed by `vps/install.sh`, a systemd timer at 03:30) refreshes the pull mirrors, builds every repository of the bench with `ppa.sh --clone --binary` from those mirrors (git `insteadOf` sends `github.com/bbaranoff/*` to the Gitea), installs the missing build dependencies and publishes the new `.deb`. A commit already published is not rebuilt (same version = HTTP 409, ignored).
- Launchpad is not needed anymore; its 183 packages were copied to the registry.
