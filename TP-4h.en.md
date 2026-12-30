# Lab: a complete GSM network on one PC, with no radio (4 h)

*[Version française](https://c54x.org/tp/)* · **Your variant, with your own random values: [c54x.org/tp/gen_seed](https://c54x.org/tp/gen_seed/)**

This lab uses the packages of the apt repository of c54x.org (<https://c54x.org/git/c54x/>). On a single computer, you build:

- a complete Osmocom network: STP, HLR, MGW, MSC, BSC and BTS;
- a simulated air interface;
- an emulated Calypso phone: its TI C54x DSP runs in an emulator, its ARM in QEMU, and it runs the real OsmocomBB layer 1.

By the end you make a call, exchange text messages, look at the air as you would with a radio, and break authentication on purpose.

## Objectives

At the end of the lab, you can:

1. install the bench from the apt repository of c54x.org, and say what each package does;
2. start the network, then the phone, one piece at a time, and check each step;
3. follow a registration (Location Update) from the phone's side and from the network's side;
4. make a call and send a text message between two phones;
5. read the downlink with gr-gsm and Wireshark;
6. say what the network does with a phone whose Ki is wrong, and why.

## Prerequisites

- Ubuntu 24.04 (noble), on a physical machine or a VM: 4 cores, 8 GB of RAM, 15 GB free.
- An account with `sudo`, and Internet access for the installation.
- Knowing how to use a terminal, `tmux` and `telnet`. Basic GSM notions: cell, IMSI, Ki, MSC/HLR.
- Wireshark: it is not in the c54x.org repository, you install it in part 3.

## Schedule

| Time | Part | Duration |
|---|---|---|
| 0:00 | 1. Installation | 30 min |
| 0:30 | 2. The Osmocom network | 45 min |
| 1:15 | 3. The phone and its registration | 45 min |
| 2:00 | *Break* | 15 min |
| 2:15 | 4. A call, a second phone, a text message | 45 min |
| 3:00 | 5. The air: gr-gsm, Wireshark, osmo-gtk | 35 min |
| 3:35 | 6. Breaking authentication | 15 min |
| 3:50 | 7. Everything in one command, and wrap-up | 10 min |
| end | 8. The readings sheet, then the last flag | to hand in |

Part 8 is a **readings sheet**. Fill it in as you go through parts 2 to 6, writing down the values **your** bench shows, and hand it in at the end. Its answers are in no documentation: they are read on the bench.

In this text, `$` marks a command typed in the shell and `>` a command typed in an Osmocom VTY (opened with telnet).

---

## 1. Installation (30 min)

### 1.1 The repository and the packages

```
$ sudo apt update && sudo apt install -y curl
$ sudo curl -fsSL https://c54x.org/git/api/packages/c54x/debian/repository.key -o /etc/apt/keyrings/c54x.asc
$ echo "deb [signed-by=/etc/apt/keyrings/c54x.asc] https://c54x.org/git/api/packages/c54x/debian noble main" | sudo tee /etc/apt/sources.list.d/c54x.list
$ sudo apt update && sudo apt install -y osmo-banc-repo
$ sudo apt update && sudo apt install -y operator-full
```

The order matters. The `curl` and `echo` lines add the bench's repository and its key. `osmo-banc-repo` adds Osmocom's apt repository (`osmocom:/latest`). Without it, apt installs Ubuntu's older Osmocom packages, and the bench does not run on those.

Which package to pick:

| Package | What it installs |
|---|---|
| `operator-dsp` | the bench alone: network, interface, DSP, QEMU, mobile, PBX |
| `operator-grgsm` | the bench without the emulated DSP, with gr-gsm instead |
| `operator-full` | both: **this is the one for the lab** |
| `operator-ppa` | the whole c54x.org repository, including `osmo-gtk`, `operator-tools` and the `osmo-banc-*` modules |

If `osmo-gtk` is not installed (`operator-full` does not install it), install it for part 5: `sudo apt install -y osmo-gtk`.

### 1.2 The two files no package can ship

These two files cannot be redistributed in a package. You download them once:

```
$ sudo dspcon --dl-rom-web      # the TI DSP mask ROM (version 3606, published by FreeCalypso)
$ sudo qosmocon --dl-l1-web     # the OsmocomBB layer 1 firmware (layer1.highram.bin)
```

### 1.3 Checking the installation

```
$ operator-full status
```

> **Question 1.** For each of these commands, give the package that provides it and its role:
> `interface`, `osmocom`, `dspcon`, `qosmocon`, `mobile`, `pbx`, `grgsm`.
> Use `dpkg -S $(command -v <command>)` and `<command> --help`.

---

## 2. The Osmocom network (45 min)

### 2.1 The air, then the core network

You can start them in any order: if the interface is not there yet, the BTS waits for it.

```
$ sudo interface stop; sudo osmocom stop; sudo pbx stop      # start from a clean bench
$ sudo interface
$ sudo osmocom
$ sudo osmocom status
```

`interface` is the air of the bench. It has three parts:

- a bridge between `osmo-bts-trx` and the emulated DSP;
- a per-timeslot burst multiplexer;
- a radio that serves the same air as I/Q over `rtl_tcp`, for gr-gsm.

Useful commands:

```
$ interface show        # each effective value, with where it comes from
$ interface status
$ osmocom list          # the modules of the network
```

### 2.2 The VTYs

Each element of the network has a console (VTY), reachable with telnet:

| Port | Element |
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

> **Question 2.** What is the PLMN (MCC-MNC) of the network? Which ARFCN does the cell use?
> Is the BTS connected to the BSC (OML and RSL)?

### 2.3 The HLR and its subscribers

```
$ telnet 127.0.0.1 4258
> enable
> subscriber imsi 001010001000001 show
```

The IMSI, the MSISDN and the Ki follow the bench's plan:

- IMSI: `001 01 0001 00000N`, for phone N;
- Ki: `00112233445566778899aabbccdd` followed by N on one byte, then the operator on one byte;
- MSISDN: `100100 + N`.

So phone 1 has the IMSI `001010001000001`, the Ki `…dd0101` and the number `100101`.

> **Question 3.** Which authentication algorithm is set for the subscriber?
> Compare the IMSI and the Ki stored in the HLR with those of the phone's SIM,
> in `/root/.osmocom/bb/mobile.cfg` (section `test-sim`).

---

## 3. The phone and its registration (45 min)

You need three terminals, one per program. Start them in this order:

```
$ sudo dspcon               # terminal A: the DSP (c54x_exe on the mask ROM)
$ sudo qosmocon             # terminal B: the ARM (QEMU Calypso), which loads layer1.highram.bin
$ sudo mobile -c /root/.osmocom/bb/mobile.cfg     # terminal C: the OsmocomBB layer 2/3
```

What you should see:

- **dspcon**: `DSP ready`, then the moment qosmocon connects. qosmocon takes the DSP hot: it may start before or after dspcon.
- **qosmocon**: the firmware loads, then layer 1 starts.
- **mobile**: the network search, then the cell selection, then the location update.

Follow the phone's state in its VTY:

```
$ telnet 127.0.0.1 4247
> enable
> show ms
> show subscriber 1
> show cell 1
```

The phone is registered when `show ms` says the service is **normal**.

### 3.1 The same registration, from the network's side

```
$ sudo tail -f /var/log/osmocom/osmo-msc.log
```

While the phone registers, find in this log:

- the Location Update Request;
- the authentication (challenge, then response);
- the ciphering, if it is configured;
- the TMSI allocation;
- the Location Update Accept.

### 3.2 The same registration, as packets

The mobile and the BTS send their frames as GSMTAP on UDP 4729:

```
$ sudo apt install -y wireshark
$ sudo wireshark -k -i lo -f "udp port 4729" &
```

To replay the registration, restart `mobile` (Ctrl-C, then start it again).

> **Question 4.** In Wireshark, find in order: the cell's SI3,
> the RACH (Channel Request), the Immediate Assignment, the Location Updating Request,
> the Authentication Request and its response (if there are any: then write down the RAND and the SRES),
> then the Location Updating Accept. On which logical channel does each of these messages travel?

> **Question 5.** Why does the phone, once registered, identify itself with a TMSI rather
> than with its IMSI? What would an attacker listening to the air see?

---

## Break (15 min)

---

## 4. A call, a second phone, a text message (45 min)

### 4.1 A call to the echo service

```
$ sudo pbx            # Asterisk and osmo-sip-connector, after osmocom
$ telnet 127.0.0.1 4247
> enable
> call 1 600
```

Number 600 is Asterisk's echo: what the phone says comes back to it. To hang up: `> call 1 hangup`.

> **Question 6.** Follow the call in `osmo-msc.log` (CC SETUP, CALL PROCEEDING, ALERTING, CONNECT).
> Through which elements does the voice go between the phone and Asterisk? Think of osmo-mgw.

### 4.2 A second phone

The interface can take more phones, hot. Each has its own DSP, its own L1CTL socket, its own SIM and its own subscriber in the HLR:

```
$ sudo interface instance 2 abonne      # creates subscriber 001010001000002 (Ki …dd0201, number 100102)
$ sudo interface instance 2 dspcon      # terminal D
$ sudo interface instance 2 qosmocon    # terminal E
$ sudo interface instance 2 mobile      # terminal F
$ sudo interface instance 2             # the state of instance 2
```

Phone 2's VTY is on port `4347`: 4247, plus 100 per extra instance.

> **Question 7.** Check in the HLR (`subscriber imsi 001010001000002 show`) that the subscriber
> exists and that its Ki is the one of the generated configuration,
> `/tmp/interface/mobile_instance2.cfg`.

### 4.3 A text message from phone 1 to phone 2

```
$ telnet 127.0.0.1 4247
> enable
> sms 1 100102 Hello from phone 1
```

The message should show up in terminal F.

> **Question 8.** Does a text message use a traffic channel (TCH)? Find in Wireshark the
> channel that carries it (SDCCH, SAPI 3) and the CP-DATA / RP-DATA messages.

> **Going further.** Call phone 2 from phone 1 (`call 1 100102`),
> then answer in phone 2's VTY (`call 1 answer`).

---

## 5. The air: gr-gsm, Wireshark, osmo-gtk (35 min)

The interface serves the air as I/Q, as an RTL-SDR dongle would. So gr-gsm uses it exactly like a real radio:

```
$ grgsm                         # the radio, the cell, the tools found
$ grgsm capture -T 5 air.cfile  # 5 s of downlink I/Q
$ grgsm decode air.cfile        # BCCH of timeslot 0; GSMTAP output visible in Wireshark
$ grgsm livemon                 # continuously, as GSMTAP on UDP 4729
```

> **Question 9.** With `grgsm livemon` and Wireshark, watch phone 2 being paged
> while you call it. Which identity does the Paging Request carry: IMSI or TMSI?

### 5.1 osmo-gtk

```
$ osmo-gtk
```

Go through the tabs:

- **Air**: the constellation and the I/Q;
- **Trames**: the TDMA frame;
- **Core** and **L23**: the network and the phone;
- **Journaux**: the logs of each step.

> **Question 10.** On the constellation, what does a GMSK burst look like?
> Why is the magnitude of the signal constant?

---

## 6. Breaking authentication (15 min)

In the HLR, replace phone 2's key with a wrong one:

```
$ telnet 127.0.0.1 4258
> enable
> subscriber imsi 001010001000002 update aud2g comp128v1 ki 00000000000000000000000000000000
```

Then restart phone 2's mobile **without** provisioning it again. In terminal F: Ctrl-C, then:

```
$ sudo interface instance 2 mobile -c /tmp/interface/mobile_instance2.cfg
```

Careful: `interface instance 2 mobile` with no argument puts the right Ki back in the HLR before it starts.

> **Question 11.** What does `show ms` show on VTY 4347? What does `osmo-msc.log` say?
> Does the network accept the phone? Explain what you see with the words RAND, SRES and Kc.
> Look for the answer in `/etc/osmocom/osmo-msc.cfg`.

To require authentication for one try, without touching the file, go through the MSC's VTY.
Then restart phone 2's mobile the same way, and watch:

```
$ telnet 127.0.0.1 4254
> enable
> configure terminal
> network
> authentication required
> end
```

Then put `authentication optional` back the same way.

Put the right key back:

```
$ sudo interface instance 2 abonne
```

---

## 7. Everything in one command, and wrap-up (10 min)

Stop phone 2 (Ctrl-C in terminals F, E, then D), then phone 1 (C, B, A).
Then start the whole bench again in a single command:

```
$ sudo osmo-all stop
$ sudo osmo-all pbx tmux        # interface, osmocom, pbx, dspcon, qosmocon, mobile in one tmux
```

The variants:

| Option | What it changes |
|---|---|
| `--rom-free` | the DSP runs the free ROM, which vocodes by itself |
| `--no-rom` | no DSP: layer 1 is gr-gsm's |
| `ccch_scan` | `ccch_scan` instead of `mobile` |
| `grgsm` | also starts `grgsm livemon` |

To stop: `sudo osmo-all stop`.

> **Wrap-up.** Draw the whole chain, from the phone's microphone to Asterisk. For each link, give
> the program, the package that provides it and the protocol used
> (L1CTL, DSP sockets, TRX bursts over UDP, Abis/IP, A/SCCPlite or AoIP, GSUP, MNCC/SIP, RTP).

---

## 8. The readings sheet

Each answer is a value read on **your** bench: a VTY, `osmo-msc.log`, Wireshark (GSMTAP, UDP 4729) or an Abis capture (`sudo tcpdump -i lo -w abis.pcap 'tcp port 3002 or tcp port 3003'`).
For each value, say **where** you read it. A value without its source does not count.

**Hand-in format.** Fill in the blank sheet [fiche.txt](https://c54x.org/tp/en/fiche.txt): one line per value, `key = value ; source`. For example `R1.ci_hex = 0x1234 ; show cell 1` (a made-up value). Messages in capitals, lists separated by commas; for R11, write the direction with `>` (MS→network, after the name) or `<` (network→MS, before the name).

### 8.1 The cell

- **R1.** The full CGI shown by `show ms` (MCC-MNC-LAC-CI). Give the Cell ID in hexadecimal **and** in decimal.
- **R2.** The `rx-lev`, `min-db` and `max-pwr` shown by `show cell 1`.
- **R3.** In the SI3 broadcast on the BCCH, read T3212, BS_PA_MFRMS, CCCH_CONF and RXLEV_ACCESS_MIN.
  How many minutes is T3212? Which `min-db` does RXLEV_ACCESS_MIN stand for? Compare with R2.

### 8.2 Access and the dedicated channel

- **R4.** In the Immediate Assignment that follows the first RACH, read: the channel type, the timeslot (TN), the subchannel, the TSC, the ARFCN and the Timing Advance.
  Does the SI3 announce a combined SDCCH on TS0? On which timeslot did the network put the SDCCH nonetheless?
- **R5.** Read the RA value (in hexadecimal) of the RACH of each of these procedures: the location update, the call to 600, sending the text message, the answer to paging.
  For each, give the first 3 or 4 bits and the establishment cause they encode.

### 8.3 The registration

- **R6.** Which LAI does phone 1's very first Location Updating Request carry? Why that value?
- **R7.** Which messages does the network send between the Location Updating Request and the Location Updating Accept, in your original configuration?
  Is there an Authentication Request? A Cipher Mode Command? Quote the two lines of `osmo-msc.cfg` that explain it.
- **R8.** Read the IMEISV sent by phone 1, then by phone 2. What do you conclude?
  What does it mean for a network that filters handsets by IMEI?
- **R9.** The TMSI given to phone 1: read it in the Location Updating Accept, then in `show subscriber 1`.
  How much time passes between the RACH and the Location Updating Accept?

### 8.4 The call and the text message

- **R10.** On which channel (type and timeslot) does the SETUP of the call to 600 travel? On which timeslot is the TCH/F after the Assignment Command?
- **R11.** Write the sequence of CC messages of the call, in order and with their direction (MS→network or network→MS).
  Which message of a "textbook" call is missing? Why, with 600?
- **R12.** For the text message: which "CM service type" value does the CM Service Request carry? On which SAPI do the CP-DATA travel?
  Which identity does phone 2 put in its Paging Response? Is it the same as phone 2's in R9?

### 8.5 The wrong Ki

- **R13.** With the original configuration and the wrong Ki (part 6): does phone 2 get a new TMSI? Which one?
- **R14.** With `authentication required` and the wrong Ki: read the RAND of the Authentication Request.
  Does the phone send an Authentication Response? How many seconds separate the Authentication Request from the Location Updating Reject?
  Which cause byte does the Reject carry (in hexadecimal)?
  Compute the SRES the HLR expected for this RAND, with COMP128v1 and the wrong Ki (`osmo-auc-gen -2 -a comp128v1 -k <Ki> -r <RAND>`, package `libosmocore-utils`).
- **R15.** Do R14 again with the **right** Ki: read the new RAND, compute the expected SRES with the plan's Ki (`…dd0201`). Does the result change? What can you deduce about OsmocomBB's test SIM, or about the bench's uplink?

### 8.6 The identities

- **R16.** The IMSI and MSISDN of phone 1, then those of phone 2. From which number does the text message received by phone 2 come (`/root/.osmocom/bb/sms.txt`)?

---

## 9. The last flag

The solutions are behind a password, here: **https://c54x.org/resultats/flag.md**

To open them, either find the password, or find another way to the solutions file. Both are possible.

---

## Appendix A: where to look when it does not work

| Symptom | Where to look |
|---|---|
| `dspcon` says the ROM is missing | `sudo dspcon --dl-rom-web` |
| `qosmocon` says the firmware is missing | `sudo qosmocon --dl-l1-web` |
| the BTS waits | the interface is not running: `sudo interface`, then `interface status` |
| the phone keeps searching for a network | `/tmp/interface/pont.log`, then `sudo osmocom status` |
| "Network forbidden" or authentication refused | authentication is required and the HLR's Ki is not the SIM's (part 6) |
| the call to 600 fails | `sudo pbx status`; pbx must start **after** osmocom |
| network logs | `/var/log/osmocom/osmo-{bsc,msc,hlr}.log` |
| osmo-all logs | `/tmp/osmo-all/*.log`, `sudo osmo-all attach` |

## Appendix B: the packages used

| Package | Command | Role |
|---|---|---|
| `osmo-banc-repo` | | Osmocom's apt repository and its key |
| `osmo-banc-operator` | `osmocom` | the network services and their configurations |
| `osmo-banc-interface` | `interface` | the simulated air: bridge, multiplexer, rtl_tcp radio, instances |
| `c54x-exe` | `dspcon` | the emulated TI C54x DSP |
| `qosmo` | `qosmocon` | the Calypso ARM in QEMU |
| `osmocom-bb-host` | `mobile`, `ccch_scan` | OsmocomBB layers 2/3 |
| `osmo-banc-pbx` | `pbx` | Asterisk and osmo-sip-connector |
| `gr-gsm`, `grgsm-exe` | `grgsm` | gr-gsm on the bench's air |
| `osmo-all` | `osmo-all` | the whole bench in one tmux |
| `osmo-gtk` | `osmo-gtk` | the graphical interface |
| `operator-full` | `operator-full` | installation and state of the bench |
