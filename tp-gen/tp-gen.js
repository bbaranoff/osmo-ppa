// tp-gen.js - une variante du TP « banc GSM sans radio » par élève (c54x.org/tp)
// La graine (le nom de l'élève, son numéro...) fixe tous les tirages : la même graine redonne la
// même variante, au correcteur comme à l'élève.
//
// Tirés au hasard : Ki, IMSI, MSISDN, IMEI (et sa version logicielle), MNC, LAC, Cell ID, T3212,
// RXLEV_ACCESS_MIN. FIXES : MCC 001 (réseau de test), ARFCN 1 et BSIC 7 : le pont de l'interface ne
// filtre pas les fréquences (la cellule s'entend sur tous les ARFCN), un autre ARFCN ne serait pas
// vu tel quel par le téléphone.

// FNV-1a puis mulberry32 : un générateur pseudo-aléatoire reproductible
function graineVersEtat(s) {
  let h = 0x811c9dc5;
  for (const c of new TextEncoder().encode(String(s).trim().toLowerCase())) { h ^= c; h = Math.imul(h, 0x01000193) >>> 0; }
  return h || 1;
}
function generateur(graine) {
  let a = graineVersEtat(graine);
  const suivant = () => { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const entre = (min, max) => min + Math.floor(suivant() * (max - min + 1));
  const chiffres = n => Array.from({ length: n }, () => entre(0, 9)).join("");
  const hex = n => Array.from({ length: n }, () => entre(0, 255).toString(16).padStart(2, "0")).join("");
  return { entre, chiffres, hex };
}
function cleLuhn(d14) {
  let s = 0;
  for (let i = 0; i < 14; i++) { let d = +d14[i] * (i % 2 ? 2 : 1); s += d > 9 ? d - 9 : d; }
  return (10 - s % 10) % 10;
}

// la variante d'une graine
function variante(graine) {
  const g = generateur(graine);
  const mnc = String(g.entre(2, 99)).padStart(2, "0");          // 01 reste au banc de référence
  const lac = g.entre(2, 65533);                                // ni 0, ni 1 (référence), ni 65534/65535 (réservés)
  const ci = g.entre(1, 65535);
  const t3212 = g.entre(1, 30);                                 // x 6 min
  const ram = g.entre(0, 20);                                   // RXLEV_ACCESS_MIN : -110 + ram dBm
  const msin = chiffres10(g);
  const imsi = "001" + mnc + msin;
  const ki = g.hex(16);
  const msisdn = String(g.entre(20000, 99999));                 // 5 chiffres : jamais 600, ni le plan du banc
  const imei14 = "35" + g.chiffres(12);
  const imei = imei14 + cleLuhn(imei14);
  const sv = String(g.entre(0, 98)).padStart(2, "0");
  // le téléphone 2 (interface instance 2) : IMSI + 1, Ki avec l'octet 15 = 02, MSISDN du plan d'interface
  const imsi2 = (BigInt(imsi) + 1n).toString().padStart(15, "0");
  const ki2 = ki.slice(0, 28) + "02" + ki.slice(30);
  const op = parseInt(imsi.slice(5, 9), 10);
  const msisdn2 = String(100000 + op * 100 + 2);
  return { graine: String(graine).trim(), mcc: "001", mnc, lac, ci, t3212, ram, imsi, ki, msisdn, imei, sv,
           imeisv: imei14 + sv, imsi2, ki2, msisdn2, arfcn: 1, bsic: 7 };
}
function chiffres10(g) { return g.chiffres(10); }

// les commandes pour poser la variante sur le banc
function commandes(v) {
  const kiOct = v.ki.match(/../g).join(" ");
  return [
    "# 1. Le réseau : /etc/osmocom/osmo-bsc.cfg (section network, puis bts 0)",
    `sudo sed -i -e 's/^\\( *mobile network code\\) .*/\\1 ${v.mnc}/' \\`,
    `            -e 's/^\\( *cell_identity\\) .*/\\1 ${v.ci}/' \\`,
    `            -e 's/^\\( *location_area_code\\) .*/\\1 0x${v.lac.toString(16).padStart(4, "0")}/' \\`,
    `            -e 's/^\\( *rxlev access min\\) .*/\\1 ${v.ram}/' /etc/osmocom/osmo-bsc.cfg`,
    `grep -q 'timer net T3212' /etc/osmocom/osmo-bsc.cfg \\`,
    `  && sudo sed -i 's/^\\( *timer net T3212\\) .*/\\1 ${v.t3212}/' /etc/osmocom/osmo-bsc.cfg \\`,
    `  || sudo sed -i 's/^\\( *mobile network code .*\\)$/\\1\\n timer net T3212 ${v.t3212}/' /etc/osmocom/osmo-bsc.cfg`,
    "# 2. Le MSC : le même MNC",
    `sudo sed -i 's/^\\( *mobile network code\\) .*/\\1 ${v.mnc}/' /etc/osmocom/osmo-msc.cfg`,
    "sudo osmocom restart msc bsc bts",
    "# 3. Votre abonné dans le HLR (telnet 127.0.0.1 4258, puis enable)",
    `subscriber imsi ${v.imsi} create`,
    `subscriber imsi ${v.imsi} update msisdn ${v.msisdn}`,
    `subscriber imsi ${v.imsi} update aud2g comp128v1 ki ${v.ki}`,
    "# 4. Votre téléphone : /root/.osmocom/bb/mobile.cfg (ms 1, puis test-sim)",
    `sudo sed -i -e 's/^\\( *imei\\) [0-9]* [0-9]*$/\\1 ${v.imei} ${v.sv}/' \\`,
    `            -e 's/^\\( *imsi\\) [0-9]*$/\\1 ${v.imsi}/' \\`,
    `            -e 's/^\\( *ki comp128\\) .*/\\1 ${kiOct}/' \\`,
    `            -e 's/^\\( *rplmn\\) .*/\\1 001 ${v.mnc}/' /root/.osmocom/bb/mobile.cfg`,
  ].join("\n");
}
if (typeof module !== "undefined") module.exports = { variante, commandes, cleLuhn, graineVersEtat };
