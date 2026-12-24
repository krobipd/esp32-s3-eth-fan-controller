# MQTT

[Deutsch](MQTT.de.md)

The device connects to an MQTT broker as a client (web interface: **Settings → MQTT**). The `deviceId` is derived from
the MAC address and looks like `ws-s3eth-XXXXXX`.

## Topics

Flat layout: device information under `info/`, and three values per fan under its name in lower case:

```
<prefix>/<deviceId>/info/status        online / offline        (retained, last will)
<prefix>/<deviceId>/info/version       firmware version (e.g. 5.6.0)   (retained)
<prefix>/<deviceId>/info/ip            current IP address      (retained)
<prefix>/<deviceId>/<fan>/speed        current value 0–100 %   (retained)
<prefix>/<deviceId>/<fan>/set          command 0–100           (not retained)
<prefix>/<deviceId>/<fan>/rpm          speed
```

`status`, `sys` and `info` are reserved and cannot be used as fan names.

Example (prefix `esp`, fan `fan-a`):

| Topic | Direction | Value |
|---|---|---|
| `esp/ws-s3eth-1A2B3C/info/status` | device → broker | `online` (retained), `offline` (last will) |
| `esp/ws-s3eth-1A2B3C/info/version` | device → broker | e.g. `5.6.0` (retained) |
| `esp/ws-s3eth-1A2B3C/info/ip` | device → broker | e.g. `10.0.0.42` (retained) |
| `esp/ws-s3eth-1A2B3C/fan-a/speed` | device → broker | e.g. `58` (current value in %, retained) |
| `esp/ws-s3eth-1A2B3C/fan-a/rpm` | device → broker | e.g. `864` |
| `esp/ws-s3eth-1A2B3C/fan-a/set` | broker → device | `0`–`100` (target value in %) |

Important:
- **Control** a fan only through `…/<fan>/set` (0–100). `…/speed` is the **current value**, published by the device and
  retained. Do NOT write to `speed`: current and target value on one topic would create a feedback loop, that is why
  `set` is separate.
- `set` messages without a digit are ignored (protection against wrong messages and cleared retained topics), so a fan
  does not drop to 0 % by accident.
- When a fan is renamed or deleted, the device clears the old retained `…/speed` topic.

## Example: ioBroker

The MQTT adapter (as broker or client) creates objects for incoming topics **by itself**, so there is nothing to set up
for `info/*`, `speed` and `rpm`. `esp/ws-s3eth-1A2B3C/fan-a/speed` becomes the object:

```
mqtt.0.esp.ws-s3eth-1A2B3C.fan-a.speed
```

To **control** a fan, write the target value (0–100) to the `set` state with `ack:false`:

```
mqtt.0.esp.ws-s3eth-1A2B3C.fan-a.set  =  60   (ack:false)
```

For this value to reach the broker, the adapter has to publish its own states on change (default in broker mode). To
check that a command arrives: the device logs every command it receives (web interface → System → Load logs:
`MQTT: set fan-a -> 60%`).

## Home Assistant (optional, off by default)

With **Settings → MQTT → Home Assistant discovery** the device publishes two retained discovery topics per fan, so Home
Assistant creates the entities by itself (discovery prefix fixed to `homeassistant`):

- `homeassistant/number/<deviceId>/<fan>/config`: target value 0–100 % as a slider
  (`command_topic`=`…/<fan>/set`, `state_topic`=`…/<fan>/speed`, `min:0`/`max:100`)
- `homeassistant/sensor/<deviceId>/<fan>_rpm/config`: speed (RPM)

All entities share one `device` block (grouped as one device in Home Assistant) and use
`availability_topic`=`…/info/status` (online/offline). When a fan is renamed or deleted, or the option is turned off,
the discovery topics are cleared, so no ghost entities remain. With **ioBroker** the option is not needed, the
`homeassistant/…` topics are ignored there.

> When you switch from an older, differently structured layout, your own logic (scripts, visualization) has to be moved
> to the new object IDs and the 0–100 scale. That is up to your home automation, not the firmware.
