#!/usr/bin/env bash
# Read-only SKU lookup using the signed-in Azure CLI subscription.
set -euo pipefail
if [[ ${1:-} == --allowed ]]; then
  for region in belgiumcentral austriaeast italynorth germanywestcentral francecentral; do
    printf '\n%s\n' "$region"
    az vm list-skus --location "$region" --resource-type virtualMachines --all --output json |
      python3 "$(dirname "$0")/vm-candidates.py" "$region"
  done
  exit
fi
if [[ ${1:-} == --candidates ]]; then
  az vm list-skus --resource-type virtualMachines --all \
    --query "[?name=='Standard_B1s' || name=='Standard_B2ats_v2' || contains(locations, 'germanywestcentral') || contains(locations, 'GermanyWestCentral')].{name:name,locations:locations,restrictions:restrictions,capabilities:capabilities}" \
    --output json | python3 "$(dirname "$0")/vm-candidates.py"
  exit
fi
regions=("$@")
if (( ${#regions[@]} == 0 )); then
  regions=(germanywestcentral francecentral westeurope northeurope)
fi
for region in "${regions[@]}"; do
  printf '\n%s\n' "$region"
  az vm list-skus --location "$region" --resource-type virtualMachines --size Standard_B --all \
    --query "[?name=='Standard_B1s' || name=='Standard_B2ats_v2'].{Size:name,LocationBlocks:length(restrictions[?type=='Location']),RestrictedZones:join(',', restrictions[?type=='Zone'].restrictionInfo.zones[])}" \
    --output table
done
