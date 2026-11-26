#!/usr/bin/env bash
# Attach the configured NSG only after checking the live VM network path.
set -euo pipefail
cd "$(dirname "$0")"
group_id=$(terraform state pull | python3 -c 'import sys,json
resources=json.load(sys.stdin)["resources"]
g=next(r for r in resources if r["type"]=="azurerm_resource_group" and r["name"]=="rg")["instances"][0]["attributes"]
assert g["name"]=="rg-siot" and g["location"].lower()=="belgiumcentral"
print(g["id"])')
scope=(--subscription "$(cut -d/ -f3 <<< "$group_id")" -g rg-siot)
nic=$(az vm show "${scope[@]}" -n vm-siot-1 --query 'networkProfile.networkInterfaces[0].id' -o tsv)
subnet=$(az network nic show --ids "$nic" --query 'ipConfigurations[0].subnet.id' -o tsv)
network="$group_id/providers/Microsoft.Network"
expected="$network/virtualNetworks/vnet-siot/subnets/snet-siot"
[[ ${subnet,,} == ${expected,,} ]] || { echo 'Unexpected VM subnet; stopping.' >&2; exit 1; }
az network vnet show "${scope[@]}" -n vnet-siot --query provisioningState -o tsv | grep -Fx Succeeded
nsg=$(az network nsg show "${scope[@]}" -n nsg-siot --query id -o tsv)
[[ -n "$nsg" ]]
read_attachment() {
  az network vnet subnet show --ids "$subnet" --query networkSecurityGroup.id -o tsv
}
attached=$(read_attachment)
if [[ -z "$attached" ]]; then
  az network vnet subnet update --ids "$subnet" --network-security-group "$nsg" -o none
elif [[ ${attached,,} != ${nsg,,} ]]; then
  echo 'Subnet already has a different NSG; stopping.' >&2
  exit 1
fi
attached=$(read_attachment)
[[ ${attached,,} == ${nsg,,} ]] || { echo 'Azure has not confirmed the attachment; stopping.' >&2; exit 1; }
echo 'Confirmed: snet-siot is attached to nsg-siot.'
tracked=$(terraform state list)
if ! grep -Fxq azurerm_subnet_network_security_group_association.main <<< "$tracked"; then
  terraform import -input=false -var-file=belgium-demo.tfvars.example azurerm_subnet_network_security_group_association.main "$subnet"
fi
