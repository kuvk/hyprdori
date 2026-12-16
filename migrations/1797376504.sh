#!/usr/bin/env bash
# hyprdori-archinstall now sets the zram page's larger reserve of free memory
# (vm.watermark_scale_factor = 125, the Arch wiki's value) only under 16 GiB: above, it holds back
# gigabytes, shown as used, for nothing. Drops the line on a machine with 16 GiB or more and puts
# the kernel's default (10) back at once, without a reboot.
conf=/etc/sysctl.d/99-vm-zram-parameters.conf
grep -q '^vm.watermark_scale_factor = 125$' "$conf" 2>/dev/null || exit 0
(($(awk '/^MemTotal:/ { print $2 }' /proc/meminfo) >= 16 * 1024 * 1024)) || exit 0
sudo -v || exit 1
sudo sed -i '/^vm.watermark_scale_factor = 125$/d' "$conf" || exit 1
sudo sysctl -q vm.watermark_scale_factor=10 || exit 1
echo "The kernel keeps its usual reserve of free memory again (vm.watermark_scale_factor 10)"
