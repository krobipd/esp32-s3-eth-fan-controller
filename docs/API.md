# HTTP API

[Deutsch](API.de.md)

The web interface is a static page, all data goes through this JSON API. Writing endpoints expect
`application/x-www-form-urlencoded` and answer with `{"ok":true}` or `{"ok":false,"error":"…"}`. Error texts are in
English, the web interface translates them. Write requests only fill queues and are carried out in the main loop,
separate from the network.

> **No authentication.** The device belongs in a network you trust: whoever can reach it can control and flash it.
> (A password lockout would be a risk of its own on a device without a way back over USB, so there is none by design.)

## GET

| Path | Answer |
|---|---|
| `/` | web interface (gzip, `text/html`) |
| `/api/status` | complete status as JSON (see below) |
| `/log.txt` | log of the current start (text, chunked) |
| `/prevlog.txt` | end of the log of the previous start |

### `GET /api/status` (excerpt)

```json
{
  "rev": 3,
  "fw_version": "5.6.0",
  "device": "ws-s3eth-1A2B3C",
  "ip": "10.0.0.42",
  "mqtt_connected": true,
  "boot_count": 12,
  "safe_mode": false,
  "reset_reason": "SW",
  "crash_streak": 0,
  "wdt": true,
  "ota_pending": false,
  "min_free_heap": 201000,
  "largest_block": 198000,
  "uptime_s": 3600,
  "core1_loops": 1234567,
  "net_loops": 1234890,
  "net_stack_hwm": 4304,
  "mqtt": { "enabled": true, "host": "10.0.0.5", "port": 1883, "user": "iob", "prefix": "esp", "hadisc": false },
  "free_pwm":  [1,2,8,15,16,17,33,34,39,48],
  "free_tach": [1,2,8,15,16,17,33,34,39,48],
  "fans": [
    { "index":0, "name":"fan-a", "present":true, "pwm":148, "pct":58, "rpm":864,
      "pwmPin":18, "tachPin":21, "fault":0, "validated":true, "inv":false,
      "cmin":15, "cnote":"120mm" }
  ]
}
```

- `fw_version`: running firmware version (Semver, single source in the code).
- `core1_loops` / `net_loops`: heartbeats of the two cores (control loop and network task). Both have to rise.
  `net_stack_hwm` is the free stack of the network task in bytes.
- `pwm`: raw 8-bit duty (0–255), `pct`: the percentage derived from it (0–100).
- `present`: completely configured (name and both pins). Slots that exist but are not configured yet appear with
  `present:false`, so they can be edited.
- `hadisc`: Home Assistant discovery (off by default).
- `rev`: revision counter, rises with **structural changes** (fan created, renamed, deleted, pins or calibration
  changed), not when only the speed changes. Clients can use it to see whether they have to rebuild their view.
- The MQTT **password** is never returned.
- `free_pwm` / `free_tach`: suitable GPIOs that are currently free (for the pin selection).

## POST

| Path | Fields | Effect |
|---|---|---|
| `/api/fan/set` | `idx`, `pct` (0–100) | set the power |
| `/api/fan/save` | `idx`, `name`, `pwm`, `tach`, `inv` (0/1) | change a fan; **`idx=-1` creates a new one** (uses the first free slot, `name` and pins are required) |
| `/api/fan/delete` | `idx` | delete a fan (any used slot) |
| `/api/calib` | `idx`, `cmin` (0–100), `cnote` | save the calibration |
| `/api/mqtt` | `enabled`, `host`, `port`, `user`, `pass`, `prefix`, `hadisc` | MQTT settings, followed by a restart if something has changed. An empty `pass` keeps the old one; `hadisc=1` turns Home Assistant discovery on, without the field it is off |
| `/api/safemode/reset` | – | reset crash counter and safe mode (takes effect after a restart) |
| `/api/reboot` | – | restart (marks an image that is still being checked as valid first) |
| `/ota` | body = `.bin` (`application/octet-stream`) | firmware update, followed by a restart |

### Examples (curl)

```sh
# fan 0 to 60 %
curl -X POST -d 'idx=0&pct=60' http://<ip>/api/fan/set

# read the status
curl http://<ip>/api/status

# flash a firmware (see BUILD.md for the protection against bricking)
curl -X POST --data-binary @fan-controller.bin \
  -H 'Content-Type: application/octet-stream' http://<ip>/ota
```

Hardening: the number of headers and the body size are limited, every request except the update has a total budget of
10 s (a slow client cannot block the loop), and answers are sent in chunks.
