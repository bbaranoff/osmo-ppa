# osmo-ppa

**PPA: `ppa:pl4ystore/ppa`** (Ubuntu 24.04) - <https://launchpad.net/~pl4ystore/+archive/ubuntu/ppa>

## Install and run, in ten lines

```sh
sudo add-apt-repository -y ppa:pl4ystore/ppa                                   # 1. the bench (this PPA)
sudo curl -fsSL https://obs.osmocom.org/projects/osmocom/public_key -o /usr/share/keyrings/osmocom.asc
echo "deb [signed-by=/usr/share/keyrings/osmocom.asc] https://downloads.osmocom.org/packages/osmocom:/latest/xUbuntu_24.04/ ./" | sudo tee /etc/apt/sources.list.d/osmocom.list   # 2. Osmocom's own packages
sudo apt update && sudo apt install -y osmo-banc-operator osmo-banc-no-rf calypso-firmware osmo-stp osmo-hlr osmo-mgw osmo-msc osmo-bsc osmo-bts-trx osmo-sip-connector asterisk git curl
for r in qosmo c54x_exe; do sudo git clone https://github.com/bbaranoff/$r /opt/GSM/$r && sudo /opt/GSM/$r/install.sh; done   # 3. the phone: ARM (QEMU, qosmocon), DSP (dspcon)
curl -fLO https://github.com/bbaranoff/osmo-operator/releases/download/debs-19042026/osmo-build-osmocom-bb_0.git.eac4eed1.noble_amd64.deb && sudo apt install -y ./osmo-build-osmocom-bb_*.deb   # mobile, ccch_scan
curl -fLO https://www.freecalypso.org/pub/GSM/Calypso/dsp-rom-3606-dump.txt    # 4. the TI DSP ROM: yours to fetch, in no package
sudo op_norf                                       # 5. run: Osmocom, the interface, no_rf (one BTS, ARFCN 1)
sudo dspcon --rom dsp-rom-3606-dump.txt            #    the DSP        (its own terminal)
sudo qosmocon                                      #    the ARM + firmware (its own terminal); then: sudo mobile -c /root/.osmocom/bb/mobile.cfg
```

In the mobile's VTY (`telnet 127.0.0.1 4247`): `enable`, `show ms` (service is normal), `call 1 600` (echo test).

State of this text (2026-12-06): the run lines are the ones that registered and placed the call
on the bench; the packages of the PPA install alone in a clean Ubuntu 24.04. The ten lines have
not been replayed together on a blank machine.

The CI/CD that sends the GSM bench to a Launchpad PPA (Ubuntu 24.04, noble).

Launchpad takes **source** packages and builds them itself. `ppa.sh` makes one per repository
(each carries its own `debian/`), signs it and sends it with `dput`:

| repository | package |
|---|---|
| [operator](https://github.com/bbaranoff/operator) | osmo-banc-operator |
| [pbx](https://github.com/bbaranoff/pbx) | osmo-banc-pbx |
| [no_rf](https://github.com/bbaranoff/no_rf) | osmo-banc-no-rf |
| [interface](https://github.com/bbaranoff/interface) | osmo-banc-interface |
| [osmo-gtk](https://github.com/bbaranoff/osmo-gtk) | osmo-gtk |
| [pmos](https://github.com/bbaranoff/pmos) | osmo-banc-pmos |
| [scripts](https://github.com/bbaranoff/scripts) | osmo-banc-scripts |
| [configs](https://github.com/bbaranoff/configs) | osmo-banc-configs |
| [calamares](https://github.com/bbaranoff/calamares) | osmo-banc-calamares |
| [addition](https://github.com/bbaranoff/addition) | osmo-banc-addition |
| [firmware](https://github.com/bbaranoff/firmware) | calypso-firmware |

Not in the PPA: what is compiled against Osmocom's own packages (qosmo, c54x_exe, osmocom-bb,
gr-gsm). A PPA build has no network and cannot use Osmocom's OBS repository; those stay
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
    sudo apt install osmo-banc-operator osmo-banc-no-rf calypso-firmware
