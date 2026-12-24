# Changelog

## 5.6.0

- The web interface is available in English and German. The language follows the browser and can be switched at the top right
- Error messages of the API and the log are now in English
- The guides for wiring, building, usage, MQTT and API are available in English and German
- Links to GitHub, Ko-fi and PayPal at the bottom of the web interface
- The firmware file in a release is now called `fan-controller.bin`
- MQTT topics, API addresses and stored settings are unchanged

## 5.5.0

- Rejected updates now answer with a real error code, so an update that failed no longer looks like a success
- Speed readings are more accurate, they use the time that has really passed between two measurements
- The log no longer fragments memory in continuous operation, and settings storage is no longer opened hundreds of times per second
- Queues and locks are created statically, so protection between the two cores can no longer fail silently
- Saving reports an error if a change could not be accepted, instead of dropping it
- Turning off Home Assistant discovery reliably removes the entries from the broker
- Tests for the parser, CSRF protection, the web interface and a full device mock, all run in CI before the build
- API, MQTT topics and stored settings are unchanged

## 5.4.3

- The fan form can be closed again and closes by itself when you switch tabs
- Larger web interface: wider fan tiles, bigger speed values, better use of wide screens

## 5.4.2

- Saving the MQTT settings only restarts the device if something has changed
- Changed fan pins show up on the dashboard immediately
- No more flickering fault indicator while a fan is starting up
- Network driver events are registered only once, also after a reset of the network chip

## 5.4.1

- The MQTT prefix is checked when saving, invalid characters are rejected
- The address of the MQTT broker is no longer written to the log

## 5.4.0

- Fixed a crash that could occur when renaming or deleting a fan under MQTT load
- Other websites can no longer change settings or restart the device through your browser (CSRF protection)
- A very slow upload can no longer block the web server and the update path

## 5.3.1

- Fixed: with Home Assistant discovery turned off, empty messages were still sent to `homeassistant/…` on the broker

## 5.3.0

- Home Assistant MQTT discovery (optional, off by default): each fan appears with target value and speed
- Documentation updated to version 5

## 5.2.0

- Light and dark theme, follows the system and can be switched
- Fixed: `info/status` could stay empty after connecting to the broker

## 5.1.0

- New MQTT topics `info/version` and `info/ip`, the online status moved to `info/status`
- `info` is reserved and can no longer be used as a fan name

## 5.0.0

- Network and fan control run on separate cores
- Native Ethernet driver and a thread-safe MQTT client with automatic reconnect
- A new firmware is only kept if the device is proven to be reachable, otherwise the previous one comes back
- The firmware version is shown in the web interface and in `/api/status`

## 4.0

First version in this repository: hardened firmware for continuous operation, web interface and documentation.
