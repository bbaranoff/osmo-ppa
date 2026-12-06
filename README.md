# osmo-ppa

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
       gh variable set PPA -R bbaranoff/osmo-ppa --body ppa:YOUR_ID/YOUR_PPA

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
    ./ppa.sh --key KEY_ID --upload ppa:YOUR_ID/YOUR_PPA
    ./ppa.sh --clone                           # from fresh clones of GitHub instead of /opt/GSM

Version: `0.1+git<date>.<commit>~noble<rev>`, taken from git. Launchpad refuses a version it
already has: `--rev 2`.

## Using the PPA

    sudo add-apt-repository ppa:YOUR_ID/YOUR_PPA
    sudo apt install osmo-banc-operator osmo-banc-no-rf calypso-firmware
