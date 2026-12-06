# osmo-ppa

**PPA: `ppa:pl4ystore/ppa`** (Ubuntu 24.04) - <https://launchpad.net/~pl4ystore/+archive/ubuntu/ppa>

## Install and run, in ten lines

```sh
sudo add-apt-repository -y ppa:pl4ystore/ppa                                   # 1. the bench and the OsmocomBB host programs (this PPA)
sudo curl -fsSL https://obs.osmocom.org/projects/osmocom/public_key -o /usr/share/keyrings/osmocom.asc
echo "deb [signed-by=/usr/share/keyrings/osmocom.asc] https://downloads.osmocom.org/packages/osmocom:/latest/xUbuntu_24.04/ ./" | sudo tee /etc/apt/sources.list.d/osmocom.list   # 2. Osmocom's own packages
sudo apt update && sudo apt install -y osmo-banc-operator osmo-banc-no-rf osmocom-bb-host osmo-stp osmo-hlr osmo-mgw osmo-msc osmo-bsc osmo-bts-trx osmo-sip-connector asterisk git curl
for r in qosmo c54x_exe; do sudo git clone https://github.com/bbaranoff/$r /opt/GSM/$r && sudo /opt/GSM/$r/install.sh; done   # 3. the phone: ARM (QEMU, qosmocon), DSP (dspcon)
sudo op_norf                                       # 4. run: Osmocom, the interface, no_rf (one BTS, ARFCN 1)
sudo dspcon --dl-rom-web                           #    the DSP; fetches the TI ROM from FreeCalypso (your choice: it is in no package)
sudo qosmocon --dl-l1-web                          #    the ARM; fetches layer1.highram.bin/.elf from github.com/bbaranoff/firmware
sudo mobile -c /root/.osmocom/bb/mobile.cfg        #    the phone's layers 2-3 (each of the three in its own terminal)
telnet 127.0.0.1 4247                              #    enable, show ms (service is normal), call 1 600 (echo test)
```

Later runs: `dspcon` and `qosmocon` alone (the ROM and the firmware are kept).

State of this text (2026-12-06): the run lines are the ones that registered and placed the call
on the bench, and both downloads were run; `osmocom-bb-host` and the bench packages install
alone in a clean Ubuntu 24.04. The ten lines have not been replayed together on a blank machine.

Launchpad takes **source** packages and builds them itself. `ppa.sh` makes one per repository
(each carries its own `debian/`), signs it and sends it with `dput`:

| repository | package |
|---|---|
| [operator](https://github.com/bbaranoff/operator) | osmo-banc-operator |
| [pbx](https://github.com/bbaranoff/pbx) | osmo-banc-pbx |
| [no_rf](https://github.com/bbaranoff/no_rf) | osmo-banc-no-rf |
| [interface](https://github.com/bbaranoff/interface) | osmo-banc-interface |
| [scripts](https://github.com/bbaranoff/scripts) | osmo-banc-scripts |
| [configs](https://github.com/bbaranoff/configs) | osmo-banc-configs |
| OsmocomBB (`osmocom-bb/`: pinned commits + the bench's patch) | osmocom-bb-host |

`osmocom-bb-host`: mobile, ccch_scan, bcch_scan, cell_log, cbch_sniff, modem, osmocon, osmoload,
trxcon, gprsdecode, virtphy (`make nofirmware`). Ubuntu 24.04 has libosmocore 1.7 and no
libosmo-gprs: libosmocore, libosmo-gprs and osmo-gapk are in the source and linked statically,
so the package needs no Osmocom library and replaces none.

Not sent by default (they keep their `debian/`, `--only` takes them): osmo-gtk, pmos, calamares,
addition, firmware. The firmware and the TI DSP ROM are in no package of the PPA: `qosmocon
--dl-l1-web` and `dspcon --dl-rom-web` fetch them when the user asks.

Not in the PPA: what is compiled against Osmocom's own packages (qosmo, c54x_exe, gr-gsm). A PPA build has no network and cannot use Osmocom's OBS repository; those stay
`.deb` files on the GitHub releases. The TI DSP ROM is in no package (`dspcon -h`).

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
    gh workflow run ppa -R bbaranoff/osmo-ppa -f only=no_rf,interface
    gh workflow run ppa -R bbaranoff/osmo-ppa -f rev=2              # the same commit again

Without the secrets the workflow still builds the source packages, unsigned, and keeps them
as an artifact: nothing is sent.

From the bench (repositories in /opt/GSM):

    ./ppa.sh                                   # dry run, unsigned, into ./ppa/
    ./ppa.sh --key KEY_ID --upload ppa:pl4ystore/ppa
    ./ppa.sh --clone                           # from fresh clones of GitHub instead of /opt/GSM

Version: `0.1+git<date>.<commit>~noble<rev>`, taken from git. Launchpad refuses a version it
already has: `--rev 2`.

## Using the PPA

    sudo add-apt-repository ppa:pl4ystore/ppa
    sudo apt install osmo-banc-operator osmo-banc-no-rf osmocom-bb-host
