<!-- 2026-12-20 • Updated UPS examples for privacy and the bounded shutdown procedure. -->
# Prerequisites

- you must have the [qemu guest installed and working](https://github.com/designworld-ca/Proxmox/blob/main/01_Migration.md#configure-the-proxmox-guest-vm) .

## Check the guest hook
Run the host script with `--dry-run` first. Confirm the guest agent works, the VM ID is correct and the hook exists inside the guest. Test the guest separately during a maintenance window. The live [host script](./shutdown_script.sh) requests host poweroff even if the guest fails.
