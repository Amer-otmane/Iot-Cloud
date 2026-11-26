#!/usr/bin/env bash
# Run on the laptop whose outbound SSH connection should be allowed.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
address=$(curl -4fsS --noproxy '*' --max-time 10 https://api.ipify.org)
cidr=$(python3 -c 'import ipaddress,sys; print(str(ipaddress.IPv4Address(sys.argv[1])) + "/32")' "$address")
rule=(az network nsg rule)
target=(-g rg-siot --nsg-name nsg-siot -n allow-ssh-from-my-ip)
# Match the subscription in our backend before editing the live rule.
expected=$(terraform state pull | python3 -c 'import json,sys
r=next(r for r in json.load(sys.stdin)["resources"] if r["type"]=="azurerm_network_security_group" and r["name"]=="nsg")
print(r["instances"][0]["attributes"]["id"])')
actual=$("${rule[@]}" show "${target[@]}" --query id -o tsv)
[[ ${actual,,} == "${expected,,}/securityrules/allow-ssh-from-my-ip" ]] || { echo 'Unexpected Azure rule ID; stopping.' >&2; exit 1; }
tmp=$(mktemp ./ssh-ip.auto.tfvars.XXXXXX)
trap 'rm -f "$tmp"' EXIT
printf 'my_ip = "%s"\n' "$cidr" > "$tmp"
"${rule[@]}" update "${target[@]}" --source-address-prefixes "$cidr" -o none
mv "$tmp" ssh-ip.auto.tfvars
./check-ssh.sh
