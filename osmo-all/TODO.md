# À faire — banc `osmo-all`, Magnetite (instance 2)

État au 14/12/2026.

- [ ] **QEMU de Magnetite à 80-90 % au repos** — l'ARM au repos n'est mis en veille que pour le
  firmware OsmocomBB (`calypso_trx.c`, `fw_utilisable()`), pas pour celui de TI.
  Issue : https://github.com/bbaranoff/qosmo/issues/1
- [ ] **L'appel de Magnetite se fige par intermittence après la prise du TCH** (2 passes sur 4 de
  `magnetite-demo` le 14/12) — le firmware cesse d'émettre (pont : « TCH rendu (plus de bloc du
  firmware depuis 12 s) »), l'écran reste sur « Calling 600 », clavier perdu ; une fois sur les
  deux le DSP ne revient plus au repos (`c54x_exe` à 90 %, lignes `busy` dans `magnetite-dsp.log`).
  Indépendant du son. Cause non trouvée. `magnetite-demo` redémarre le téléphone.
  (La ligne `[a5-arm] d_a5mode=5028` du journal n'est PAS le signe de la panne : elle sort aussi
  dans les passes réussies.)
- [ ] **Voix de Magnetite médiocre** — elle passe (pont/annexes.py, libgsm), le débit des trames est
  bon ; cause non trouvée.
- [ ] **Son des touches de Magnetite** — rien : l'instance tourne avec le port voix coupé
  (`CALYPSO_VSP=0`, `CALYPSO_TI_VOCODEUR_OFF=1`). Piste non essayée.
- [ ] **« SETUP to 600 » deux fois** dans le journal du MSC pour un seul appel de `magnetite-demo`.
- [ ] **`osmo-all a51`** — écrit, jamais lancé. Le pont ne lit pas l'ASSIGNMENT COMMAND chiffrée
  d'une instance annexe : son appel retombera.
- [ ] **Plusieurs instances annexes en appel** — un seul haut-parleur et un seul micro pour toutes.
- [ ] **Rien n'est commité ni poussé** : `osmo-all`, `magnetite-demo`, `magnetite-film` (ce dépôt) ;
  `c54x_exe` `src/pont.c` (sortie de la boucle sans fin sous plafond de cycles) ; `interface`,
  branche `tch-annexes` (commits locaux).
