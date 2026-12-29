#!/bin/bash
# The XP-18 pre-rig twin, serial whole-run form (the xp15 precheck
# class; the pre-rig validation directive): the whole runner twin over
# the STAGED runner + twin bytes (the dhq row + the POS_DHQ arm),
# static jq ahead of the distro's. Run twice; the whole outputs must
# be byte-identical (the stability law).
export REPO=/mnt/c/Projects/vllm-xpu
export PATH=/root/xg/jq-1.8.1/bin:$PATH
cd /mnt/c/Projects/vllm-xpu || exit 2
bash tools/vllm-xpu/run_battery_twin.sh
echo "TWIN_RC=$?"
