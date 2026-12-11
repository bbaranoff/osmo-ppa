# TP : un réseau GSM complet sur un seul PC, sans radio (4 h)

Ce TP utilise les paquets du PPA `ppa:pl4ystore/ppa`. Sur un seul ordinateur, on monte :

- un réseau Osmocom complet : STP, HLR, MGW, MSC, BSC et BTS ;
- une interface air simulée ;
- un téléphone Calypso émulé : son DSP TI C54x tourne dans un émulateur, son ARM dans QEMU, et il exécute la vraie couche 1 d'OsmocomBB.

On finit par passer un appel, échanger des SMS, regarder l'air comme avec une radio, et casser l'authentification exprès.

## Objectifs

À la fin du TP, vous savez :

1. installer le banc à partir du PPA, et dire ce que fait chaque paquet ;
2. démarrer le réseau, puis le téléphone, un élément à la fois, et vérifier chaque étape ;
3. suivre une inscription (Location Update) du côté du téléphone et du côté du réseau ;
4. passer un appel et envoyer un SMS entre deux téléphones ;
5. lire la voie descendante avec gr-gsm et Wireshark ;
6. expliquer pourquoi un téléphone dont la clé Ki est fausse est refusé.

## Prérequis

- Ubuntu 24.04 (noble), sur une machine physique ou une VM : 4 cœurs, 8 Go de RAM, 15 Go libres.
- Un compte avec `sudo`, et un accès à Internet pour l'installation.
- Savoir utiliser un terminal, `tmux` et `telnet`. Avoir des notions de GSM : cellule, IMSI, Ki, MSC/HLR.
- Wireshark : il n'est pas dans le PPA, on l'installe à l'étape 3.

## Déroulé

| Heure | Partie | Durée |
|---|---|---|
| 0:00 | 1. Installation | 30 min |
| 0:30 | 2. Le réseau Osmocom | 45 min |
| 1:15 | 3. Le téléphone et son inscription | 45 min |
| 2:00 | *Pause* | 15 min |
| 2:15 | 4. Appel, deuxième téléphone, SMS | 45 min |
| 3:00 | 5. L'air : gr-gsm, Wireshark, osmo-gtk | 35 min |
| 3:35 | 6. Casser l'authentification | 15 min |
| 3:50 | 7. Tout en une commande, et bilan | 10 min |

Dans ce texte, `$` désigne une commande à taper dans le shell et `>` une commande à taper dans un VTY Osmocom (ouvert avec telnet).

---

## 1. Installation (30 min)

### 1.1 Le dépôt et les paquets

```
$ sudo apt install -y curl
$ sudo add-apt-repository -y ppa:pl4ystore/ppa
$ sudo apt update && sudo apt install -y osmo-banc-repo
$ sudo apt update && sudo apt install -y operator-full
```

L'ordre compte. `osmo-banc-repo` ajoute le dépôt apt d'Osmocom (`osmocom:/latest`). Sans lui, apt installe les paquets Osmocom plus anciens d'Ubuntu, et le banc ne fonctionne pas avec eux.

Quel paquet choisir :

| Paquet | Ce qu'il installe |
|---|---|
| `operator-dsp` | le banc seul : réseau, interface, DSP, QEMU, mobile, PBX |
| `operator-grgsm` | le banc sans le DSP émulé, avec gr-gsm à la place |
| `operator-full` | les deux : **c'est celui du TP** |
| `operator-ppa` | tout le PPA, y compris `osmo-gtk`, `operator-tools` et les modules `osmo-banc-*` |

Si `osmo-gtk` n'est pas installé (il ne l'est pas avec `operator-full`), installez-le pour la partie 5 : `sudo apt install -y osmo-gtk`.

### 1.2 Les deux fichiers qu'aucun paquet ne peut livrer

Ces deux fichiers ne peuvent pas être redistribués dans un paquet. On les télécharge une fois :

```
$ sudo dspcon --dl-rom-web      # la ROM masque du DSP TI (version 3606, publiée par FreeCalypso)
$ sudo qosmocon --dl-l1-web     # le firmware couche 1 d'OsmocomBB (layer1.highram.bin)
```

### 1.3 Vérifier l'installation

```
$ operator-full status
```

> **Question 1.** Pour chaque commande suivante, indiquez le paquet qui la fournit et son rôle :
> `interface`, `osmocom`, `dspcon`, `qosmocon`, `mobile`, `pbx`, `grgsm`.
> Aidez-vous de `dpkg -S $(command -v <commande>)` et de `<commande> --help`.

---

## 2. Le réseau Osmocom (45 min)

### 2.1 L'air, puis le cœur de réseau

On peut les démarrer dans n'importe quel ordre : si l'interface n'est pas encore là, la BTS l'attend.

```
$ sudo interface stop; sudo osmocom stop; sudo pbx stop      # on part d'un banc propre
$ sudo interface
$ sudo osmocom
$ sudo osmocom status
```

`interface` est l'air du banc. Elle comprend trois éléments :

- un pont entre `osmo-bts-trx` et le DSP émulé ;
- un multiplexeur de rafales par slot de temps ;
- une radio qui sert le même air en I/Q sur `rtl_tcp`, pour gr-gsm.

Commandes utiles :

```
$ interface show        # chaque valeur effective, avec sa provenance
$ interface status
$ osmocom list          # les modules du réseau
```

### 2.2 Les VTY

Chaque élément du réseau a une console (VTY), joignable en telnet :

| Port | Élément |
|---|---|
| 4239 | osmo-stp |
| 4241 | osmo-bts-trx |
| 4242 | osmo-bsc |
| 4243 | osmo-mgw |
| 4254 | osmo-msc |
| 4258 | osmo-hlr |

```
$ telnet 127.0.0.1 4242
> enable
> show bts 0
> show network
```

> **Question 2.** Quel est le PLMN (MCC-MNC) du réseau ? Quel ARFCN utilise la cellule ?
> La BTS est-elle connectée au BSC (OML et RSL) ?

### 2.3 Le HLR et ses abonnés

```
$ telnet 127.0.0.1 4258
> enable
> subscriber imsi 001010001000001 show
```

L'IMSI, le MSISDN et la clé Ki sont fixés par le plan du banc :

- IMSI : `001 01 0001 00000N`, pour le téléphone N ;
- Ki : `00112233445566778899aabbccdd` suivi de N sur un octet, puis de l'opérateur sur un octet ;
- MSISDN : `100100 + N`.

Le téléphone 1 a donc l'IMSI `001010001000001`, le Ki `…dd0101` et le numéro `100101`.

> **Question 3.** Quel algorithme d'authentification est associé à l'abonné ?
> Comparez l'IMSI et le Ki enregistrés dans le HLR avec ceux de la SIM du téléphone,
> dans `/root/.osmocom/bb/mobile.cfg` (section `test-sim`).

---

## 3. Le téléphone et son inscription (45 min)

Il faut trois terminaux, un par programme. Lancez-les dans cet ordre :

```
$ sudo dspcon               # terminal A : le DSP (c54x_exe sur la ROM masque)
$ sudo qosmocon             # terminal B : l'ARM (QEMU Calypso), qui charge layer1.highram.bin
$ sudo mobile -c /root/.osmocom/bb/mobile.cfg     # terminal C : la couche 2/3 OsmocomBB
```

Ce que l'on doit voir :

- **dspcon** : `DSP ready`, puis le moment où qosmocon se connecte. qosmocon prend le DSP à chaud : il peut démarrer avant ou après dspcon.
- **qosmocon** : le firmware se charge, puis la couche 1 démarre.
- **mobile** : la recherche de réseau, puis la sélection de la cellule, puis la mise à jour de localisation.

Suivez l'état du téléphone dans son VTY :

```
$ telnet 127.0.0.1 4247
> enable
> show ms
> show subscriber 1
> show cell 1
```

Le téléphone est inscrit quand `show ms` indique un service **normal**.

### 3.1 La même inscription, côté réseau

```
$ sudo tail -f /var/log/osmocom/osmo-msc.log
```

Pendant que le téléphone s'inscrit, relevez dans ce journal :

- la Location Update Request ;
- l'authentification (challenge, puis réponse) ;
- le chiffrement, s'il est configuré ;
- l'attribution du TMSI ;
- la Location Update Accept.

### 3.2 La même inscription, en paquets

Le mobile et la BTS envoient leurs trames en GSMTAP sur l'UDP 4729 :

```
$ sudo apt install -y wireshark
$ sudo wireshark -k -i lo -f "udp port 4729" &
```

Pour rejouer l'inscription, redémarrez `mobile` (Ctrl-C, puis relancez-le).

> **Question 4.** Dans Wireshark, retrouvez dans l'ordre : le SI3 de la cellule,
> le RACH (Channel Request), l'Immediate Assignment, la Location Updating Request,
> l'Authentication Request (relevez le RAND), l'Authentication Response (relevez le SRES),
> puis la Location Updating Accept. Sur quel canal logique passe chacun de ces messages ?

> **Question 5.** Pourquoi le téléphone, une fois inscrit, s'identifie-t-il avec un TMSI plutôt
> qu'avec son IMSI ? Que verrait un attaquant qui écoute l'air ?

---

## Pause (15 min)

---

## 4. Appel, deuxième téléphone, SMS (45 min)

### 4.1 Un appel vers le service d'écho

```
$ sudo pbx            # Asterisk et osmo-sip-connector, après osmocom
$ telnet 127.0.0.1 4247
> enable
> call 1 600
```

Le numéro 600 est l'écho d'Asterisk : ce que dit le téléphone lui revient. Pour raccrocher : `> call 1 hangup`.

> **Question 6.** Suivez l'appel dans `osmo-msc.log` (CC SETUP, CALL PROCEEDING, ALERTING, CONNECT).
> Par quels éléments passe la voix entre le téléphone et Asterisk ? Pensez à osmo-mgw.

### 4.2 Un deuxième téléphone

L'interface peut accueillir d'autres téléphones à chaud. Chacun a son propre DSP, sa propre socket L1CTL, sa propre SIM et son propre abonné dans le HLR :

```
$ sudo interface instance 2 abonne      # crée l'abonné 001010001000002 (Ki …dd0201, numéro 100102)
$ sudo interface instance 2 dspcon      # terminal D
$ sudo interface instance 2 qosmocon    # terminal E
$ sudo interface instance 2 mobile      # terminal F
$ sudo interface instance 2             # l'état de l'instance 2
```

Le VTY du téléphone 2 est sur le port `4347` : 4247, plus 100 par instance supplémentaire.

> **Question 7.** Vérifiez dans le HLR (`subscriber imsi 001010001000002 show`) que l'abonné
> existe et que son Ki est bien celui de la configuration générée,
> `/tmp/interface/mobile_instance2.cfg`.

### 4.3 Un SMS du téléphone 1 vers le téléphone 2

```
$ telnet 127.0.0.1 4247
> enable
> sms 1 100102 Bonjour depuis le telephone 1
```

Le SMS doit apparaître dans le terminal F.

> **Question 8.** Un SMS utilise-t-il un canal de trafic (TCH) ? Retrouvez dans Wireshark le
> canal qui le transporte (SDCCH, SAPI 3) et les messages CP-DATA / RP-DATA.

> **Pour aller plus loin.** Appelez le téléphone 2 depuis le téléphone 1 (`call 1 100102`),
> puis décrochez dans le VTY du téléphone 2 (`call 1 answer`).

---

## 5. L'air : gr-gsm, Wireshark, osmo-gtk (35 min)

L'interface sert l'air en I/Q, comme le ferait une clé RTL-SDR. gr-gsm s'en sert donc exactement comme d'une vraie radio :

```
$ grgsm                         # la radio, la cellule, les outils trouvés
$ grgsm capture -T 5 air.cfile  # 5 s d'I/Q de la voie descendante
$ grgsm decode air.cfile        # BCCH du slot 0 ; sortie GSMTAP visible dans Wireshark
$ grgsm livemon                 # en continu, en GSMTAP sur l'UDP 4729
```

> **Question 9.** Avec `grgsm livemon` et Wireshark, observez le paging du téléphone 2
> pendant qu'on l'appelle. Quelle identité porte le Paging Request : IMSI ou TMSI ?

### 5.1 osmo-gtk

```
$ osmo-gtk
```

Parcourez les onglets :

- **Air** : la constellation et l'I/Q ;
- **Trames** : la trame TDMA ;
- **Core** et **L23** : le réseau et le téléphone ;
- **Journaux** : les journaux de chaque étape.

> **Question 10.** Sur la constellation, à quoi ressemble une rafale GMSK ?
> Pourquoi le module du signal est-il constant ?

---

## 6. Casser l'authentification (15 min)

Dans le HLR, remplacez la clé du téléphone 2 par une clé fausse :

```
$ telnet 127.0.0.1 4258
> enable
> subscriber imsi 001010001000002 update aud2g comp128v1 ki 00000000000000000000000000000000
```

Ensuite, redémarrez le `mobile` du téléphone 2 (terminal F : Ctrl-C, puis la même commande).

> **Question 11.** Que montre `show ms` sur le VTY 4347 ? Qu'indique `osmo-msc.log` ?
> Expliquez avec les mots RAND, SRES et Kc pourquoi le réseau refuse le téléphone,
> alors que l'IMSI est connu.

Remettez la bonne clé :

```
$ sudo interface instance 2 abonne
```

---

## 7. Tout en une commande, et bilan (10 min)

Arrêtez le téléphone 2 (Ctrl-C dans les terminaux F, E, puis D), puis le téléphone 1 (C, B, A).
Relancez ensuite le banc complet en une seule commande :

```
$ sudo osmo-all stop
$ sudo osmo-all pbx tmux        # interface, osmocom, pbx, dspcon, qosmocon, mobile dans un tmux
```

Les variantes :

| Option | Ce qu'elle change |
|---|---|
| `--rom-free` | le DSP exécute la ROM libre, qui vocode elle-même |
| `--no-rom` | pas de DSP : la couche 1 est celle de gr-gsm |
| `ccch_scan` | `ccch_scan` remplace `mobile` |
| `grgsm` | lance aussi `grgsm livemon` |

Pour arrêter : `sudo osmo-all stop`.

> **Bilan.** Dessinez la chaîne complète, du micro du téléphone jusqu'à Asterisk. Indiquez pour
> chaque maillon le programme, le paquet qui le fournit et le protocole utilisé
> (L1CTL, sockets du DSP, rafales TRX en UDP, Abis/IP, A/SCCPlite ou AoIP, GSUP, MNCC/SIP, RTP).

---

## Annexe A : où regarder quand ça ne marche pas

| Symptôme | Où regarder |
|---|---|
| `dspcon` dit que la ROM est absente | `sudo dspcon --dl-rom-web` |
| `qosmocon` dit que le firmware est absent | `sudo qosmocon --dl-l1-web` |
| la BTS attend | l'interface ne tourne pas : `sudo interface`, puis `interface status` |
| le téléphone reste en recherche de réseau | `/tmp/interface/pont.log`, puis `sudo osmocom status` |
| « Network forbidden » ou refus d'authentification | le Ki du HLR n'est pas celui de la SIM (partie 6) |
| l'appel vers le 600 échoue | `sudo pbx status` ; pbx doit être lancé **après** osmocom |
| journaux du réseau | `/var/log/osmocom/osmo-{bsc,msc,hlr}.log` |
| journaux d'osmo-all | `/tmp/osmo-all/*.log`, `sudo osmo-all attach` |

## Annexe B : les paquets utilisés

| Paquet | Commande | Rôle |
|---|---|---|
| `osmo-banc-repo` | | dépôt apt d'Osmocom et sa clé |
| `osmo-banc-operator` | `osmocom` | les services du réseau et leurs configurations |
| `osmo-banc-interface` | `interface` | l'air simulé : pont, multiplexeur, radio rtl_tcp, instances |
| `c54x-exe` | `dspcon` | le DSP TI C54x émulé |
| `qosmo` | `qosmocon` | l'ARM Calypso dans QEMU |
| `osmocom-bb-host` | `mobile`, `ccch_scan` | couches 2/3 d'OsmocomBB |
| `osmo-banc-pbx` | `pbx` | Asterisk et osmo-sip-connector |
| `gr-gsm`, `grgsm-exe` | `grgsm` | gr-gsm sur l'air du banc |
| `osmo-all` | `osmo-all` | tout le banc dans un tmux |
| `osmo-gtk` | `osmo-gtk` | l'interface graphique |
| `operator-full` | `operator-full` | installation et état du banc |
