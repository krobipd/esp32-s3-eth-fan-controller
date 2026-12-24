# Hardware and build settings

[Deutsch](HARDWARE.de.md)

Board: **Waveshare ESP32-S3-ETH** (ESP32-S3R8, 16 MB flash W25Q128, 8 MB OPI PSRAM, W5500 Ethernet over SPI, PoE
header). Product page: <https://www.waveshare.com/esp32-s3-eth.htm>

## Arduino IDE settings (Tools menu)

| Setting | Value | Note |
|---|---|---|
| Board | **ESP32S3 Dev Module** | ESP32 Arduino core 3.3.x |
| USB CDC On Boot | **Enabled** | required (serial log over USB CDC) |
| **PSRAM** | **Disabled** | ⚠️ **critical**, see below |
| Flash Size | 16MB (128Mb) | matches the W25Q128 |
| Flash Mode | QIO | makes no practical difference for OTA images |
| Partition Scheme | with OTA support (two app slots) | the default has `app0`/`app1`; the image (about 0.93 MB) uses roughly 70 % of a slot |
| Upload | **over the network** | the device runs headless in the network, without USB |

### Building with `arduino-cli`

```sh
# 1) create the web interface asset (ui/index.html -> fan_controller/ui_asset.h)
tools/build_ui.sh

# 2) compile the firmware
arduino-cli compile --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc \
  --output-dir dist fan_controller
# -> dist/fan_controller.ino.bin
```

## ⚠️ Why PSRAM has to be disabled

The octal PSRAM of the ESP32-S3R8 uses the MSPI bus on **GPIO 33–37**. These pins are available as **tach inputs**
here. With `PSRAM=opi`, speed signals connected to them stop working. The board does have PSRAM, but its pins are
needed for the fans, so **PSRAM stays off.** The 512 KB of internal SRAM are more than enough for the controller.

## Pins

**W5500 (SPI, fixed wiring):**

| Signal | GPIO |
|---|---|
| MISO | 12 |
| MOSI | 11 |
| SCLK | 13 |
| CS | 14 |
| RST | 9 |
| INT | 10 (used by the Ethernet driver, blocked) |

SPI clock: 20 MHz (within the stable range of the W5500 with fixed wiring).

**GPIOs allowed for fans (PWM and tach):**
`1, 2, 4, 5, 6, 7, 8, 15, 16, 17, 18, 21, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 47, 48`

**Blocked (not for fans):** W5500 9–14, USB CDC 19/20, UART0 43/44, strapping and boot 0/3/45/46. GPIO 33–37 (flash and
PSRAM bus) are only free with `PSRAM=disabled`.

> GPIO 4/5/6/7 are the pins of the SD card slot. They are fine as long as no SD card is used.

## Limits of the peripherals (ESP32-S3)

- **LEDC (PWM):** 8 channels, so exactly 8 fans. PWM 25 kHz, 8 bit.
- **PCNT (hardware pulse counter):** 4 units. The first 4 fans are counted in hardware, the others by interrupt (with a
  glitch filter). Tach: 2 pulses per turn.
- 2 CPU cores: network, HTTP and MQTT run on core 0, control and measurement (speed, PWM, saving) on core 1, connected
  by FreeRTOS queues and a mutex.

## Libraries

Native `ETH.h` (W5500 via esp-netif and lwIP), `ESP32MQTTClient` / esp-mqtt (thread-safe, own task), `Update` (OTA),
`Preferences` (NVS), `SPI` and ESP-IDF (`driver/pcnt`, `esp_ota_ops`, `esp_task_wdt`).

## Updates and protection against bricking (short version)

The device can only be reached over the network (no USB), so **bricking it is not acceptable.** How it is protected:

- An update only writes to the inactive app partition. Bootloader and partition table are never touched.
- A freshly flashed image starts in `PENDING_VERIFY` and has to survive a **90 s health window**. Otherwise the
  bootloader goes back to the last good firmware by itself (`verifyRollbackLater()` and `commitIfPending()`).
- **Watchdog active** (8 s, panic → restart). No code path blocks for longer.
- An *intended* restart or a second update from the running image marks it as valid first (`commitIfPending`), so a
  restart within the 90 s does not roll back by accident.
