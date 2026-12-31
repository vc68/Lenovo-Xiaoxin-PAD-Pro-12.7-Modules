#!/system/bin/sh

sleep 3

# Completely disable the magnetic keyboard input interfaces.
for e in /sys/class/input/event*; do
    [ -e "$e/device/name" ] || continue

    name="$(cat "$e/device/name" 2>/dev/null)"

    case "$name" in
        qwerty|keyboard_wakeup_devices)
            event="/dev/input/$(basename "$e")"

            # Prevent this input device from waking the system.
            [ -e "$e/device/power/wakeup" ] &&
                echo disabled > "$e/device/power/wakeup" 2>/dev/null

            # Block Android/userspace access to the device.
            chmod 000 "$event" 2>/dev/null
            ;;
    esac
done
