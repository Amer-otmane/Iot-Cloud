#!/usr/bin/env bash
# Adopt the existing Belgian resources after the interrupted Terraform apply.
set -euo pipefail
cd "$(dirname "$0")"
group_id=$(terraform state pull | python3 -c 'import json,sys; r=next(r for r in json.load(sys.stdin)["resources"] if r["type"]=="azurerm_resource_group" and r["name"]=="rg"); a=r["instances"][0]["attributes"]; assert a["name"]=="rg-siot" and a["location"].lower()=="belgiumcentral"; print(a["id"])')
subscription=$(cut -d/ -f3 <<< "$group_id")
args=(--subscription "$subscription" -g rg-siot)
# Instance view reads compute status without expanding NIC or public IP details.
issues=0
probe() {
  local label=$1 result
  shift
  if result=$("$@"); then
    printf '%-14s %s\n' "$label" "${result:-<empty>}"
    [[ -n "$result" ]] || issues=1
  else
    printf '%-14s lookup failed (see Azure error above)\n' "$label"
    issues=1
  fi
}
probe "VM power" az vm get-instance-view "${args[@]}" -n vm-siot-1 --query "instanceView.statuses[?starts_with(code, 'PowerState/')].displayStatus | [0]" -o tsv
probe "Public IP" az network public-ip show "${args[@]}" -n pip-siot-vm1 --query provisioningState -o tsv
probe "NIC" az network nic show "${args[@]}" -n nic-siot-vm1 --query provisioningState -o tsv
probe "VNet" az network vnet show "${args[@]}" -n vnet-siot --query provisioningState -o tsv
probe "NSG" az network nsg show "${args[@]}" -n nsg-siot --query provisioningState -o tsv
if ((issues)); then
  echo "Direct resource lookups are incomplete. Recent resource-group operations (UTC):"
  az monitor activity-log list "${args[@]}" --offset 4h --max-events 50 \
    --query "[].{Time:eventTimestamp,Operation:operationName.value,Status:status.value}" -o table
  exit 1
fi
vm=$(az vm show "${args[@]}" -n vm-siot-1 --query id -o tsv)
nsg=$(az network nsg show "${args[@]}" -n nsg-siot --query id -o tsv)
adopt() {
  local tracked
  tracked=$(terraform state list)
  if ! grep -Fxq "$1" <<< "$tracked"; then
    terraform import -input=false -var-file=belgium-demo.tfvars.example "$1" "$2"
  fi
}
nic=$(az vm show --ids "$vm" --query 'networkProfile.networkInterfaces[0].id' -o tsv)
[[ -n "$nic" ]] || { echo "VM returned no network interface ID." >&2; exit 1; }
subnet_id=$(az network nic show --ids "$nic" --query 'ipConfigurations[0].subnet.id' -o tsv)
[[ -n "$subnet_id" ]] || { echo "NIC returned no subnet ID." >&2; exit 1; }
printf 'Live network path: %s -> %s\n' "${nic##*/}" "${subnet_id##*/virtualNetworks/}"
expected="$group_id/providers/Microsoft.Network/virtualNetworks/vnet-siot/subnets/snet-siot"
if [[ ${subnet_id,,} != ${expected,,} ]]; then
  echo 'VM uses a different subnet than the Terraform configuration. Review the live path before planning.' >&2
  exit 1
fi
# Query the ARM resource directly by the ID returned by the NIC.
if ! subnet_json=$(az resource show --ids "$subnet_id" --api-version 2024-05-01 -o json); then
  echo 'Azure returned a subnet reference on the NIC, but its subnet lookup failed. No network change was made.' >&2
  exit 1
fi
attached=$(python3 -c 'import json,sys; p=json.load(sys.stdin)["properties"]; print((p.get("networkSecurityGroup") or {}).get("id", ""))' <<< "$subnet_json")
if [[ -n "$attached" ]]; then
  [[ ${attached,,} == ${nsg,,} ]] || { echo "Unexpected subnet security group; review before proceeding." >&2; exit 1; }

else
  echo 'Subnet has no security group attached. Review the proposed association before testing SSH.'
fi
adopt azurerm_network_security_group.nsg "$nsg"
adopt azurerm_linux_virtual_machine.vm "$vm"
if [[ -n "$attached" ]]; then adopt azurerm_subnet_network_security_group_association.main "$subnet_id"; fi
terraform plan -input=false -var-file=belgium-demo.tfvars.example
