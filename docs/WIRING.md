# Wiring

[Deutsch](WIRING.de.md)

> How to connect standard PC fans (4-pin PWM, also 3-pin) to the ESP32-S3-ETH. The electrical data was checked against
> the **Intel "4-Wire PWM Controlled Fans Specification" Rev 1.3**. **No warranty, wiring is at your own risk.**

## The principle in one sentence

The ESP **does not power the fans**: it only provides a weak **PWM control signal** (3.3 V) and **reads the tach speed**.
The current comes from a **separate 12 V power supply**. The power supply and the ESP need a **common ground**.

## What you need

- 4-pin PWM fans (3-pin fans work with limits, see below)
- a **12 V power supply** that fits the sum of your fans (see below)
- the ESP32-S3-ETH (powered by PoE or USB-C / 5 V)
- wire, and optionally small resistors and capacitors (see "Protection")

## 4-pin fan: pins

| Pin | Function | Intel color (reference only!) | Goes to |
|----:|----------|-------------------------------|---------|
| 1 | **GND** | black | common ground (power supply − **and** ESP GND) |
| 2 | **+12 V** | yellow | + of the 12 V power supply |
| 3 | **Sense / tach** | green | ESP GPIO (tach input) |
| 4 | **Control / PWM** | blue | ESP GPIO (PWM output) |

> ⚠️ **Always identify the pins by their POSITION (the mechanical key of the connector), never by wire color.** The
> Intel specification only *recommends* the colors and in practice they vary (Noctua uses other colors, some fans only
> have black wires, black/red/yellow is common in industry). Pin 1 is marked by the key of the connector.

The connector is a 4-pin keyed Molex KK 254 type (2.54 mm pitch). A 3-pin fan fits on a 4-pin header (pin 4 stays free).

## 3-pin fans

Pin 1 = GND, pin 2 = +12 V, pin 3 = tach, **no PWM wire**. Their speed could only be controlled through the supply
voltage, which this controller does **not** do. A 3-pin fan therefore **always runs at full speed** here (the tach is
still read). Use 4-pin fans if you want to control the speed. (Fans from ready-made PCs, some Dell models for example,
have their own pin order. Check before connecting.)

## Power and ground

- **12 V comes from a separate power supply**, never from the ESP. A GPIO cannot power a fan (it only provides a signal,
  about 5 mA at most).
- 🔌 **A common ground is required:** the minus of the 12 V power supply **must** be connected to a GND pin of the ESP.
  Without it, PWM and tach have no reference voltage: the fan does not react and the tach delivers garbage.
- With several fans: connect all GND wires to the common ground in a star.

### Sizing the power supply
A fan draws roughly **0.05–0.25 A at 12 V** in continuous operation (check the data sheet of your fan; large and server
fans need much more). The **starting current** is higher for a short time. Rule of thumb: sum of the continuous
currents + reserve for starting + safety margin. Example: 4 × 0.2 A = 0.8 A, so a 12 V / 2 A power supply is comfortable.

## The two signal wires per fan

### PWM (pin 4) → ESP GPIO (output)
- The ESP drives 25 kHz PWM here (3.3 V, push-pull). This is within the specification (target 25 kHz, allowed 21–28 kHz;
  above the audible range, so no whistling).
- **No external pull-up or pull-down on the PWM wire.** The pull-up is *inside the fan*. Another one would distort the
  speed curve.
- The signal is not inverted: **100 % = full speed, 0 % = minimum or off** (depends on the model, see calibration).

### Tach / sense (pin 3) → ESP GPIO (input)
- The tach is an **open-collector / open-drain output** with **2 pulses per turn**. It only pulls the wire to GND; the
  high level comes from a pull-up.
- The **internal pull-up of the ESP** does this here (the firmware sets `INPUT_PULLUP` to 3.3 V), so the signal swings
  cleanly between 3.3 V and 0 V. **No external pull-up needed.**
- 🛑 **NEVER pull the tach up to 12 V (or 5 V)** as a PC mainboard does. It destroys the 3.3 V GPIO immediately. Only
  use the internal 3.3 V pull-up of the ESP.

## ⚠️ Safety notes (please read)

1. **Never put supply voltage on a signal pin.** 12 V (or 5 V) on the PWM or tach GPIO destroys the pin. Only pin 2
   carries 12 V, and it goes to the power supply, not to the ESP.
2. **The ESP32-S3 is NOT 5 V tolerant.** In normal operation the ESP drives the PWM wire itself, which is fine. But
   whenever the pin is **high impedance** (boot, reset, before PWM starts, ESP without power), a fan with an *internal
   5 V pull-up* pulls the PWM wire up to 5.25 V, back into the 3.3 V pin. The current is limited to about 5 mA (no
   immediate damage, but not permitted in the long run). **One of these is enough:**
   - choose fans with a **3.3 V PWM pull-up** (Intel recommendation for new designs), **or**
   - put a **series resistor of about 100–330 Ω** into the PWM wire (limits the current, cheapest insurance).
3. **Failsafe if a wire breaks:** if the PWM signal is lost or pin 4 is not connected, a 4-pin fan runs at **100 %** and
   keeps cooling. This only applies to a broken wire or an ESP without power. If the ESP actively drives 0 %, the fan
   stays slow.

## Optional protection (recommended for longer wires)

- **About 100–330 Ω in series** in every PWM and tach wire: protects the GPIO and limits back-feed and short-circuit
  currents.
- **About 1 µF from tach to GND** (recommended by Noctua): smooths interference on long tach wires. The firmware also
  filters in software (glitch filter and median).

## Choosing GPIOs

**[HARDWARE.md](HARDWARE.md)** lists the GPIOs allowed for PWM and tach, and the ones that are used by Ethernet, USB or
boot. Every fan needs **one** PWM and **one** tach GPIO. Enter the pins in the web interface afterwards (see
[USAGE.md](USAGE.md)).

> This controller uses **one GPIO per fan** (no shared PWM bus). An open-drain buffer would only be needed to connect
> *one* output to *several* fans, which is not necessary here.

## Diagram (one fan)

```
            12 V power supply
              +12V  ───────────────────────► pin 2 (+12V, fan)
               GND  ──┬────────────────────► pin 1 (GND, fan)
                      │
                      └──────────► ESP GND   (COMMON GROUND, required!)

   ESP GPIO (PWM output) ──[~100–330 Ω]────► pin 4 (control/PWM, fan)
   ESP GPIO (tach input) ◄──────────────────  pin 3 (sense/tach, fan)
        (internal 3.3 V pull-up of the firmware; NO external 12 V pull-up!)
```

The same for every other fan with its own PWM and tach GPIO; 12 V and GND run in parallel from the same power supply
(GND in a star).

## After wiring

Create the fan in the web interface, assign the pins and, if it only starts reliably above a certain power, calibrate
the **minimum start**. The Intel specification only guarantees controlled operation down to about 20–30 %, below that it
depends on the fan. Details: **[USAGE.md](USAGE.md)**.
