#!/usr/bin/env bash
# Run from the same laptop and network used for SSH.
set -euo pipefail
client_ip=$(curl -4fsS --noproxy '*' --max-time 10 https://api.ipify.org)
allowed=$(az network nsg rule show -g rg-siot --nsg-name nsg-siot -n allow-ssh-from-my-ip --query sourceAddressPrefix -o tsv)
python3 - "$client_ip" "$allowed" <<'PY'
import ipaddress, sys
client = ipaddress.IPv4Address(sys.argv[1])
rule = ipaddress.IPv4Network(sys.argv[2], strict=False)
print("SSH rule includes laptop IPv4:", client in rule)
PY
private_ip=$(az network nic show -g rg-siot -n nic-siot-vm1 --query 'ipConfigurations[0].privateIPAddress' -o tsv)
az network watcher test-ip-flow -g rg-siot --vm vm-siot-1 \
  --direction Inbound --protocol TCP --local "$private_ip:22" --remote "$client_ip:50000" \
  --query '{Access:access,Rule:ruleName}' -o table
