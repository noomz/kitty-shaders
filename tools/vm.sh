#!/bin/sh
# Run a command inside the tart test VM, so live lanes never touch the operator's desktop.
#   tools/vm.sh <command...>
# Start the VM first with the repo and kitty cache shared:
#   tart run aero-probe --dir=ks:<repo> --dir=kcache:$HOME/.cache/kitty-shaders
# In the guest the repo is at "/Volumes/My Shared Files/ks".  KS_VM_NAME picks another VM.
set -eu
vm="${KS_VM_NAME:-aero-probe}"
ip="$(tart ip "$vm")"
exec sshpass -p "${KS_VM_PASSWORD:-admin}" ssh -q -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$HOME/.cache/kitty-shaders/known_hosts" \
    "${KS_VM_USER:-admin}@$ip" "$@"
