#!/bin/sh
set -eu
# Install only the compiled, argument-free helper. USB access lasts
# until the cable is disconnected or ownership is restored.
cd "$(dirname "$0")"
usb=$(lsusb -d 03fd:0008 | awk '{print "/dev/bus/usb/"$2"/"substr($4,1,3)}')
test -c "$usb"
chown mattis "$usb"
install -o root -g root -m 755 smi_channel /usr/local/sbin/informer-channel
rule=$(mktemp)
echo 'mattis ALL=(root) NOPASSWD: /usr/local/sbin/informer-channel ""' > "$rule"
visudo -cf "$rule"
install -o root -g root -m 440 "$rule" /etc/sudoers.d/informer-channel
rm "$rule"
