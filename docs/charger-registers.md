# Reading the Nexus 9 charger chip (TI bq2419x)

Handy when checking whether the tablet is really charging and how fast.
All commands need a root shell (`adb shell`, then `su`).

## One-line status

```
ls /sys/bus/usb/devices/ | grep 3-; grep ^[018]: /sys/kernel/debug/regmap/*6b*/registers; cat /sys/class/power_supply/battery/current_now
```

- `3-1` listed: a USB accessory is connected and seen (`3-0:1.0` is just the port).
- `current_now` is in microamps. Positive = charging, negative = draining.

## Register 00: input limit

Last hex digit (bits 2:0) is the input current limit:

| Digit ends in | Limit  |
|---------------|--------|
| 2             | 500 mA |
| 3             | 900 mA |
| 4             | 1.2 A  |
| 5             | 1.5 A  |
| 6             | 2 A    |

With the upper bits added, typical values are `0x25` or `0x3d` for 1.5 A
(the difference is the minimum input voltage setting, 4.20 V vs 4.44 V).

## Register 01: mode

| Value | Meaning                                            |
|-------|----------------------------------------------------|
| `1b`  | Charge mode (normal)                               |
| `2b`  | OTG boost: the tablet is SUPPLYING 5 V from battery |

With the patched kernel this should never read `2b`.

## Register 08: status

| Value | Meaning                                               |
|-------|-------------------------------------------------------|
| `64`  | Charging, not limited by the supply                   |
| `6c`  | Charging, but the charger or cable cannot keep up     |
| `00`  | No input power                                        |
| `c0`  | OTG boost mode                                        |

## Register 09: faults

`10` = input fault (bad cable or a supply that collapses under load).

## Bench measurements (1.5 A wall charger, Y-cable, wireless AA dongle)

| Setup                                          | Battery current |
|------------------------------------------------|-----------------|
| Stock kernel, Y-cable, idle                    | about +535 mA   |
| 1.5 A kernel, Y-cable, no accessory            | about +1080 mA  |
| 1.5 A kernel, Y-cable, dongle + Android Auto   | +375 to +720 mA |
| Wall charger direct, no OTG                    | about +1160 mA  |
| Charger unplugged, stock kernel (boost on)     | about -1750 mA  |
| Charger unplugged, patched kernel, screen on   | about -500 mA   |

Register 08 read `6c` with the dongle attached, so the supply and cable
were the limit. A 3 A supply and a short, thick Y-cable should do better.
