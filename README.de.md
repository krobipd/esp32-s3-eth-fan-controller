<div align="center">

<img src="docs/img/icon.svg" width="160" alt="Symbol von Fan Controller">

# ESP32-S3-ETH Fan Controller

**Steuert bis zu 8 PWM-Lüfter über das Netzwerk: Drehzahl-Rückmeldung, Weboberfläche, MQTT, für den Dauerbetrieb gebaut**

**Release:** [![Release](https://img.shields.io/github/v/release/krobipd/esp32-s3-eth-fan-controller?sort=semver&label=Release&color=2ea44f)](https://github.com/krobipd/esp32-s3-eth-fan-controller/releases/latest) [![Downloads](https://img.shields.io/github/downloads/krobipd/esp32-s3-eth-fan-controller/fan-controller.bin?label=Downloads&displayAssetName=false&color=2ea44f)](https://github.com/krobipd/esp32-s3-eth-fan-controller/releases)

**Build:** [![Build](https://github.com/krobipd/esp32-s3-eth-fan-controller/actions/workflows/build.yml/badge.svg)](https://github.com/krobipd/esp32-s3-eth-fan-controller/actions/workflows/build.yml) ![ESP32-S3](https://img.shields.io/badge/ESP32--S3-W5500%20%2F%20PoE-E7352C?logo=espressif&logoColor=white) ![Arduino](https://img.shields.io/badge/Arduino-Core%203.3.8-00979D?logo=arduino&logoColor=white) [![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**Support:** [![Ko-fi](https://img.shields.io/badge/Ko--fi-Support-ff5e5b?logo=ko-fi)](https://ko-fi.com/krobipd) [![PayPal](https://img.shields.io/badge/Donate-PayPal-blue.svg)](https://paypal.me/krobipd)

[English description](README.md)

</div>

---

Firmware für das **Waveshare ESP32-S3-ETH** (W5500-Ethernet, PoE). Sie steuert bis zu acht PWM-Lüfter, misst deren
Drehzahl und lässt sich über eine Weboberfläche oder MQTT bedienen. Typischer Einsatz: Netzwerk- und Servertechnik wie
NAS, USV oder Switches kühlen, während die Hausautomation bestimmt, wie schnell die Lüfter drehen. Kein WLAN, kein
Bluetooth, keine Cloud.

![Dashboard](docs/img/dashboard.de.png)

## Was die Firmware kann

- **Weboberfläche** mit Drehzahl in Echtzeit, Schiebereglern, Einrichten und Kalibrieren der Lüfter, MQTT-Einstellungen,
  Update und Protokoll. Hell und dunkel, englisch und deutsch.
- **MQTT** mit einfachem Aufbau, gespeicherten Werten und Online-Status.
- **Home Assistant** erkennt die Lüfter auf Wunsch von selbst, mit Sollwert und Drehzahl. **ioBroker** übernimmt die
  Werte über den MQTT-Adapter, jedes andere MQTT-System geht auch.
- **Für den Dauerbetrieb gebaut.** Netzwerk und Lüftersteuerung laufen auf getrennten Kernen, ein Watchdog startet das
  Gerät neu, wenn es hängt, und die Lüfter drehen, bevor das Netzwerk startet.
- **Sichere Updates über das Netzwerk.** Neue Firmware kommt in die inaktive Partition. Ist das Gerät danach nicht
  erreichbar, kommt die vorherige Firmware von selbst zurück.

## Voraussetzungen

- Ein Waveshare ESP32-S3-ETH, versorgt über USB oder PoE
- 4-Pin-PWM-Lüfter mit eigener 12-V-Versorgung und gemeinsamer Masse mit dem Board
- Auf Wunsch: ein MQTT-Broker

| | |
|---|---|
| **Lüfter** | bis zu 8, PWM mit 25 kHz, Drehzahlsignal mit 2 Impulsen je Umdrehung |
| **Netzwerk** | Ethernet (W5500), DHCP |
| **Geht nicht** | WLAN, HTTPS, Passwortschutz. Das Gerät gehört ins eigene Netz |

## Installation

1. **Lüfter verkabeln**, nur an erlaubte Pins: [WIRING.de.md](docs/WIRING.de.md).
2. **Firmware aufspielen.** Ein neues Board braucht sie einmal über USB, gebaut mit **abgeschaltetem PSRAM** und einem
   Partitionsschema mit zwei App-Bereichen: [BUILD.de.md](docs/BUILD.de.md). Danach `fan-controller.bin` aus dem
   [aktuellen Release](https://github.com/krobipd/esp32-s3-eth-fan-controller/releases/latest) laden und in der
   Weboberfläche unter **Firmware** hochladen.
3. **Lüfter einrichten** unter `http://<geräte-ip>/`: Name, Pins und bei Bedarf der Mindestwert zum Anlaufen:
   [USAGE.de.md](docs/USAGE.de.md).
4. **MQTT verbinden**, wenn die Hausautomation steuern soll: [MQTT.de.md](docs/MQTT.de.md).

In den ersten 90 Sekunden nach einem Update nicht vom Strom trennen, das Gerät prüft die neue Firmware noch.

> PSRAM muss abgeschaltet bleiben, weil es GPIO 33–37 belegt, die hier für Drehzahlsignale gebraucht werden.
> Einzelheiten in [HARDWARE.de.md](docs/HARDWARE.de.md).

## MQTT

```
<prefix>/<deviceId>/info/status    online/offline (gespeichert, Last Will)
<prefix>/<deviceId>/info/version   Firmware-Version (gespeichert)
<prefix>/<deviceId>/info/ip        aktuelle IP-Adresse (gespeichert)
<prefix>/<deviceId>/<fan>/speed    aktueller Wert 0–100 % (gespeichert)
<prefix>/<deviceId>/<fan>/set      Befehl 0–100
<prefix>/<deviceId>/<fan>/rpm      Drehzahl
```

Beispiel: `esp/ws-s3eth-1A2B3C/fan-a/set` = `60`.

## Dokumentation

| | |
|---|---|
| [HARDWARE.de.md](docs/HARDWARE.de.md) | Board, Arduino-Einstellungen, Pins |
| [WIRING.de.md](docs/WIRING.de.md) | Lüfter, Strom und Signale anschließen |
| [BUILD.de.md](docs/BUILD.de.md) | Bauen, Aktualisieren, Rettung |
| [USAGE.de.md](docs/USAGE.de.md) | Weboberfläche, Einrichten, Kalibrieren |
| [MQTT.de.md](docs/MQTT.de.md) | Topics, ioBroker, Home Assistant |
| [API.de.md](docs/API.de.md) | HTTP- und JSON-Schnittstelle |

## Selbst bauen

Nötig sind arduino-cli mit dem ESP32-Core 3.3.8 und die Bibliothek ESP32MQTTClient 1.1.3.

```sh
arduino-cli compile --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc --output-dir dist fan_controller
bash tools/run_tests.sh        # Tests der Logik und der Weboberfläche, ohne Gerät
bash tools/test_mock.sh        # Tests gegen den Geräteersatz
python3 tools/mock_api.py      # Weboberfläche ohne Gerät: http://127.0.0.1:8077
```

| Pfad | Inhalt |
|---|---|
| `fan_controller` | Firmware |
| `ui/index.html` | Weboberfläche, eingebettet mit `tools/build_ui.sh` |
| `tests/host` | Tests der Logik |
| `tools` | Skripte für Bau, Tests und Release, Geräteersatz |

## Änderungen

Alle Änderungen stehen in [CHANGELOG.md](CHANGELOG.md) (englisch).

## Entwicklung unterstützen

Fan Controller ist kostenlos und quelloffen. Wenn dir das Projekt hilft, freue ich mich über einen Kaffee:

[![Ko-fi](https://img.shields.io/badge/Ko--fi-Support-ff5e5b?style=for-the-badge&logo=ko-fi)](https://ko-fi.com/krobipd)
[![PayPal](https://img.shields.io/badge/Donate-PayPal-blue.svg?style=for-the-badge)](https://paypal.me/krobipd)

## Lizenz

[MIT](LICENSE). Nutzung auf eigenes Risiko, ohne Gewähr. Ein unabhängiges Projekt ohne Verbindung zu Waveshare oder
Espressif.
