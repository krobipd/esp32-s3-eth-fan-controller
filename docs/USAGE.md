# Usage and configuration

[Deutsch](USAGE.de.md)

After the first start the device gets an IP address by DHCP (Ethernet, no Wi-Fi). The address is shown in the serial
log. You can also look it up in your router (host name or MAC address) or read it by MQTT
(`<prefix>/<deviceId>/info/status` becomes "online", `…/info/ip` shows the current address). The running firmware
version is shown at the top of the web interface and under `…/info/version`.

Open the web interface at **`http://<device-ip>/`**. It is available in English and German: the language follows your
browser, the button **DE** / **EN** at the top right switches it. The browser remembers your choice.

## The web interface

Four tabs:

### Dashboard
Live overview of all configured fans: name, current speed (RPM), a slider for the power (0–100 %) and a status light.
The slider takes effect immediately. Status display: ETH, MQTT, WDT (watchdog) and a safe mode banner if it is active.

### System
Health of the device in continuous operation: lowest free memory and largest free block (fragmentation), uptime, starts,
last reset reason, crashes in a row, watchdog and OTA status. Also the log (current and previous start) and buttons to
reboot and, in safe mode, to reset it.

### Settings
- **Fans**: create, edit, delete. Per fan: name, PWM pin, tach pin, "Invert PWM". Pins that are in use or not suitable
  are hidden.
- **Calibration**: minimum start in % (some fans only start at 20 %, for example) and a note.
- **MQTT**: enabled, host, port, user, password, prefix.

### Firmware
Update upload with progress and monitoring of the restart. Shows the state of the check ("being checked" during the
first 90 s, then "confirmed").

## Setting up a fan (step by step)

1. **Settings → "+ New fan"** creates an empty slot and opens the editor.
2. Enter a **name** (lower case letters, digits, `_`, `-`, up to 19 characters; reserved: `status`, `sys`, `info`). The
   name is part of the MQTT topic.
3. Choose the **PWM pin** and the **tach pin** from the list (allowed GPIOs: [HARDWARE.md](HARDWARE.md), wiring:
   [WIRING.md](WIRING.md)).
4. **Save.** The fan appears on the dashboard.
5. Optional **calibration**: use the slider to find the percentage at which the fan starts reliably, and enter it as
   "Minimum start".

Notes:
- **Invert** only if your PWM signal is inverted (for example by a level shifter with a transistor). Otherwise the fan
  runs the wrong way round (100 % = stop).
- The speed is calculated with **2 pulses per turn** (standard for PC fans). If a fan turns but shows no RPM, the tach
  wiring or the pull-up is usually the reason (see WIRING.md).

## Robustness (what the device does by itself)

- **Watchdog** (8 s): if the controller hangs, it restarts by itself.
- **Safe mode**: after 3 crashes in a row all fans run at a fixed **70 %**, MQTT is turned off, the web interface and
  updates stay reachable for the rescue. A banner points it out; "Reset safe mode" in the System tab clears it (after a
  restart).
- **Restoring the power**: the last values are saved and applied after a restart **before** the network starts. The fans
  turn again right away, even without a network.
- **Storm shield**: an implausible number of tach pulses (interference) pauses the measurement for a short time instead
  of loading the device.

## Status codes (fault) of the fans

| Code | Meaning |
|---|---|
| 0 | OK |
| 1 | pin not allowed |
| 2 | pin cannot trigger interrupts (tach) |
| 3 | fan should turn (duty > 0) but there are no tach pulses → check the wiring |
| 4 | pulse storm (interference) → measurement paused, cooldown |

See also [MQTT.md](MQTT.md) for ioBroker and home automation, and [API.md](API.md) for the HTTP interface.
