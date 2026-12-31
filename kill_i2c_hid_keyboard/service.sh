#!/system/bin/sh

sleep 3

HID="0018:17EF:6175.0001"
HID_SYS="/sys/bus/hid/devices/$HID"

# Only unbind the specific Lenovo HID keyboard.
# DO NOT unbind the I2C parent 5-0060.

if [ -d "$HID_SYS" ]; then
    DRIVER="$(readlink -f "$HID_SYS/driver" 2>/dev/null)"

    if [ -n "$DRIVER" ] && [ -e "$DRIVER/unbind" ]; then
        echo "$HID" > "$DRIVER/unbind" 2>/dev/null
    fi
fi
