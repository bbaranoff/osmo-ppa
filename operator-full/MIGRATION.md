# Migration d'osmo-operator vers des paquets indépendants

`osmo-operator-full` est le méta-paquet de cette migration : une dépendance par module, chaque
module construit depuis son propre dépôt. Un module migré, c'est une ligne de plus dans
`CORE` et dans les `Depends` de `debian/control` (`assemble.sh` vérifie que les deux disent la
même chose).

**État** : *migré* = paquet indépendant du PPA **et** dépendance d'`osmo-operator-full` ;
*à migrer* = pas encore dans `osmo-operator-full`.

## Le cœur (cette première version : ce qu'installe osmo-dsp)

| module | dépôt | paquet | état |
|---|---|---|---|
| operator | [github.com/bbaranoff/operator](https://github.com/bbaranoff/operator) | osmo-banc-operator | migré |
| pbx | [github.com/bbaranoff/pbx](https://github.com/bbaranoff/pbx) | osmo-banc-pbx | migré |
| interface | [github.com/bbaranoff/interface](https://github.com/bbaranoff/interface) | osmo-banc-interface | migré |
| osmocom-bb | `osmo-ppa/osmocom-bb` (OsmocomBB à un commit épinglé) | osmocom-bb-host | migré |
| qosmo | `osmo-ppa/qosmo` ([qosmo](https://github.com/bbaranoff/qosmo) à un commit épinglé) | qosmo | migré |
| c54x | `osmo-ppa/c54x` ([c54x_exe](https://github.com/bbaranoff/c54x_exe) à un commit épinglé) | c54x-exe | migré |

Sont aussi dans les `Depends`, comme dans osmo-dsp, sans être des modules du banc : `tmux` (le
paquet d'Ubuntu), `osmo-banc-repo` (le dépôt d'Osmocom et sa clé, de la source osmo-all
d'osmo-ppa), `osmo-bts-trx` et `osmo-sip-connector` (du dépôt d'Osmocom). Les autres services
Osmocom et Asterisk sont recommandés (`Recommends`), comme par osmo-dsp.

## Le reste d'osmo-operator

Seulement les modules que ce dépôt nomme déjà (README, commentaires de `ppa.sh`).

| module | dépôt | paquet | état |
|---|---|---|---|
| gr-gsm | `osmo-ppa/gr-gsm` (bkerler/gr-gsm à un commit épinglé) | gr-gsm | à migrer |
| grgsm_exe | `osmo-ppa/c54x` ([grgsm_exe](https://github.com/bbaranoff/grgsm_exe) à un commit épinglé) | grgsm-exe | à migrer |
| la commande osmo-all | `osmo-ppa/osmo-all` | osmo-dsp | à migrer |
| osmo-gtk | [github.com/bbaranoff/osmo-gtk](https://github.com/bbaranoff/osmo-gtk) (son `debian/`, non envoyé au PPA) | - | à migrer |
| pmos | [github.com/bbaranoff/pmos](https://github.com/bbaranoff/pmos) (son `debian/`, non envoyé au PPA) | - | à migrer |
| calamares | [github.com/bbaranoff/calamares](https://github.com/bbaranoff/calamares) (son `debian/`, non envoyé au PPA) | - | à migrer |
| addition | [github.com/bbaranoff/addition](https://github.com/bbaranoff/addition) (son `debian/`, non envoyé au PPA) | - | à migrer |
| firmware | [github.com/bbaranoff/firmware](https://github.com/bbaranoff/firmware) (dans aucun paquet : `qosmocon --dl-l1-web`) | - | à migrer |

Les anciens dépôts `no_rf` et `scripts` ne sont plus des modules : le README les dit repris
par interface (la commande `no_rf` y est) et répartis dans les autres.

## Critère de fin

« apt install osmo-operator-full sur une Ubuntu 24.04 vierge donne le même banc que
l'installation actuelle d'osmo-operator, vérifié par le workflow install ».

Le workflow : `gh workflow run install -R bbaranoff/osmo-ppa -f package=osmo-operator-full`.
