# Building and flashing

[Deutsch](BUILD.de.md)

## Requirements

- **Arduino IDE 2.x** or **arduino-cli**
- **ESP32 Arduino core 3.3.x** (boards manager URL from Espressif)
- Library **`ESP32MQTTClient`** (library manager). Ethernet uses the native `ETH.h` driver and MQTT uses esp-mqtt, both
  part of the core, as are `Update`, `Preferences`, `SPI` and `ESPmDNS`.
- For the web interface asset: `gzip`, `xxd` and `bash` (available on macOS and Linux)

## Step 1: Embed the web interface

The interface is one file, `ui/index.html`. A small script compresses it with gzip and writes it to the C header
`fan_controller/ui_asset.h`, which is compiled into the firmware:

```sh
tools/build_ui.sh
```

Repeat this step only if you change `ui/index.html`. The generated header is checked in, so a fresh clone compiles
right away.

## Step 2: Compile the firmware

### With arduino-cli

```sh
arduino-cli compile \
  --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc \
  --output-dir dist \
  fan_controller
# result: dist/fan_controller.ino.bin
```

### With the Arduino IDE

Open the sketch `fan_controller/fan_controller.ino` and set the following in the **Tools** menu (details in
[HARDWARE.md](HARDWARE.md)):

| Setting | Value |
|---|---|
| Board | ESP32S3 Dev Module |
| USB CDC On Boot | **Enabled** |
| **PSRAM** | **Disabled** (required, otherwise tach pins stop working, see HARDWARE.md) |
| Flash Size | 16MB (128Mb) |
| Partition Scheme | one with OTA support (two app slots) |

The image is about 0.93 MB, which is roughly 70 % of a 1.25 MB app slot.

## Step 3: Flash the device (over the network)

In a release the same file is called `fan-controller.bin`.

The device runs headless in the network, USB is not needed. The firmware is sent to the running device by HTTP POST:

```sh
curl -X POST --data-binary @dist/fan_controller.ino.bin \
  -H 'Content-Type: application/octet-stream' \
  http://<device-ip>/ota
```

Or in the web interface: tab **Firmware** → choose the `.bin` file → Upload & Flash.

> ### ⚠️ Protection against bricking: the 90 second health window
> After flashing, the new image starts in the state `PENDING_VERIFY`. If it runs **healthy for 90 s**, it marks itself
> as valid. If it crashes or hangs before that (watchdog), the bootloader goes back to the previous firmware
> **by itself**. Therefore:
> - Do **not cut the power** during the first 90 seconds after flashing.
> - An *intended* restart or a second update from the running image is fine, it marks itself as valid first.
> - A failed *upload* cannot brick the device: the old firmware keeps running until the restart.

## Step 4: Tests (no hardware needed, required before every release)

CI runs the same tests on every push and pull request:

```sh
bash tools/run_tests.sh     # host tests, syntax of the web interface and the tools
bash tools/test_mock.sh     # behaviour tests against the device mock
```

What is checked:

| Check | Why |
|---|---|
| Host tests with **every** compiler found, `-Wall -Wextra -Werror`, ASan and UBSan | clang and gcc warn about different things; the logic works with raw buffers and with time values that wrap at 32 bits |
| `node --check` on the inline JavaScript of `ui/index.html` | `build_ui.sh` turns the file into a byte array. The compiler only sees numbers, so a JavaScript syntax error would compile **without an error** and be flashed |
| Syntax of the Python and shell tools | otherwise they run for the first time during a release |
| Texts of the interface complete in English and German (`tools/check_texts.py`) | a new text without a translation would only be noticed on the device |
| `ui_asset.h` == `ui/index.html` | otherwise the flashed interface lags behind its source |
| 64 behaviour tests against `tools/mock_api.py` | make sure the mock has the **same** routes, checks, status codes and answers as the firmware (the OTA answer word for word, read from `fan_controller.ino`) |

The JavaScript is extracted **line by line** (`tools/extract_ui_js.py`): an error message from `node` points to the line
in `ui/index.html`, not to a position in an extract.

## Texts of the interface

The source of `ui/index.html` is English. The German texts are in the table `DE` in the same file, with the English
text as the key. Messages of the firmware are English and are translated with the same table.

## Working on the interface without a device

A mock server delivers `ui/index.html` and answers the `/api/*` requests, so the interface can be tested in the browser
without an ESP:

```sh
python3 tools/mock_api.py        # -> http://127.0.0.1:8077
```

The mock is a **complete stand-in for the device**: the same routes (and only those), the same input checks, the same
error texts and status codes, the same CSRF check. A stand-in that asks for less than the original would move errors to
the place where they cost most: a device without a way back over USB. `tools/test_mock.sh` makes sure of it.
