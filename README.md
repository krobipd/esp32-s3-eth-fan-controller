<div align="center">

<img src="docs/img/icon.svg" width="160" alt="Fan Controller icon">

# ESP32-S3-ETH Fan Controller

**Controls up to 8 PWM fans over the network: speed feedback, web interface, MQTT, built for continuous operation**

**Release:** [![Release](https://img.shields.io/github/v/release/krobipd/esp32-s3-eth-fan-controller?sort=semver&label=Release&color=2ea44f)](https://github.com/krobipd/esp32-s3-eth-fan-controller/releases/latest) [![Downloads](https://img.shields.io/github/downloads/krobipd/esp32-s3-eth-fan-controller/fan_controller.ino.bin?label=Downloads&displayAssetName=false&color=2ea44f)](https://github.com/krobipd/esp32-s3-eth-fan-controller/releases)

**Build:** [![Build](https://github.com/krobipd/esp32-s3-eth-fan-controller/actions/workflows/build.yml/badge.svg)](https://github.com/krobipd/esp32-s3-eth-fan-controller/actions/workflows/build.yml) ![ESP32-S3](https://img.shields.io/badge/ESP32--S3-W5500%20%2F%20PoE-E7352C?logo=espressif&logoColor=white) ![Arduino](https://img.shields.io/badge/Arduino-Core%203.3.8-00979D?logo=arduino&logoColor=white) [![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**Support:** [![Ko-fi](https://img.shields.io/badge/Ko--fi-Support-ff5e5b?logo=ko-fi)](https://ko-fi.com/krobipd) [![PayPal](https://img.shields.io/badge/Donate-PayPal-blue.svg)](https://paypal.me/krobipd)

[Deutsche Beschreibung](README.de.md)

</div>

---

Firmware for the **Waveshare ESP32-S3-ETH** (W5500 Ethernet, PoE). It drives up to eight PWM fans, reads their speed
and is controlled through a web interface or MQTT. Typical use: cooling network and server hardware such as a NAS, a
UPS or switches, while your home automation decides how fast the fans run. No Wi-Fi, no Bluetooth, no cloud.

![Dashboard](docs/img/dashboard.png)

## Features

- **Web interface** with live speed, sliders, fan setup and calibration, MQTT settings, updates and logs. Light and dark
  theme. The interface is in German.
- **MQTT** with a simple topic layout, retained values and online status.
- **Home Assistant** discovery built in (optional): each fan appears by itself with target value and speed.
  **ioBroker** picks up the topics through its MQTT adapter, any other MQTT system works too.
- **Built for continuous operation.** Network and fan control run on separate cores, a watchdog restarts the device if
  it hangs, and the fans start before the network does.
- **Safe updates over the network.** A new firmware goes into the inactive partition. If the device is not reachable
  afterwards, the previous firmware comes back by itself.

## Requirements

- A Waveshare ESP32-S3-ETH board, powered by USB or PoE
- 4-pin PWM fans with their own 12 V supply and a common ground with the board
- Optional: an MQTT broker

| | |
|---|---|
| **Fans** | up to 8, PWM at 25 kHz, speed signal with 2 pulses per turn |
| **Network** | Ethernet (W5500), DHCP |
| **Not supported** | Wi-Fi, HTTPS, password protection. Keep the device in your own network |

## Installation

1. **Wire the fans** to allowed pins: [WIRING.md](docs/WIRING.md).
2. **Install the firmware.** A new board needs it once over USB, built with **PSRAM disabled** and a partition scheme
   with two app slots: [BUILD.md](docs/BUILD.md). After that, download `fan_controller.ino.bin` from the
   [latest release](https://github.com/krobipd/esp32-s3-eth-fan-controller/releases/latest) and upload it in the web
   interface under **Firmware**.
3. **Set up the fans** at `http://<device-ip>/`: name, pins and, if needed, the minimum start value:
   [USAGE.md](docs/USAGE.md).
4. **Connect MQTT** if you want to control the fans from your home automation: [MQTT.md](docs/MQTT.md).

Do not cut the power during the first 90 seconds after an update, the device is still checking the new firmware.

> PSRAM has to stay disabled because it occupies GPIO 33–37, which are used for speed signals here. Details in
> [HARDWARE.md](docs/HARDWARE.md).

## MQTT

```
<prefix>/<deviceId>/info/status    online/offline (retained, last will)
<prefix>/<deviceId>/info/version   firmware version (retained)
<prefix>/<deviceId>/info/ip        current IP address (retained)
<prefix>/<deviceId>/<fan>/speed    current value 0–100 % (retained)
<prefix>/<deviceId>/<fan>/set      command 0–100
<prefix>/<deviceId>/<fan>/rpm      speed
```

Example: `esp/ws-s3eth-1A2B3C/fan-a/set` = `60`.

## Documentation

The detailed documentation is in German.

| | |
|---|---|
| [HARDWARE.md](docs/HARDWARE.md) | board, Arduino settings, pins |
| [WIRING.md](docs/WIRING.md) | connecting fans, power and signals |
| [BUILD.md](docs/BUILD.md) | building, updating, recovery |
| [USAGE.md](docs/USAGE.md) | web interface, setup, calibration |
| [MQTT.md](docs/MQTT.md) | topics, ioBroker, Home Assistant |
| [API.md](docs/API.md) | HTTP and JSON interface |

## Building

Needs arduino-cli with the ESP32 core 3.3.8 and the library ESP32MQTTClient 1.1.3.

```sh
arduino-cli compile --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc --output-dir dist fan_controller
bash tools/run_tests.sh        # tests of the logic and the web interface, no device needed
bash tools/test_mock.sh        # tests against the device mock
python3 tools/mock_api.py      # web interface without a device: http://127.0.0.1:8077
```

| Path | Content |
|---|---|
| `fan_controller` | firmware |
| `ui/index.html` | web interface, embedded with `tools/build_ui.sh` |
| `tests/host` | tests of the logic |
| `tools` | build, test and release scripts, device mock |

Code comments and log files are in German.

## Changelog

All changes are listed in [CHANGELOG.md](CHANGELOG.md).

## Support Development

Fan Controller is free and open source. If you find it useful, consider buying me a coffee:

[![Ko-fi](https://img.shields.io/badge/Ko--fi-Support-ff5e5b?style=for-the-badge&logo=ko-fi)](https://ko-fi.com/krobipd)
[![PayPal](https://img.shields.io/badge/Donate-PayPal-blue.svg?style=for-the-badge)](https://paypal.me/krobipd)

## License

[MIT](LICENSE). Use at your own risk, without warranty. This is an independent project and not affiliated with
Waveshare or Espressif.
