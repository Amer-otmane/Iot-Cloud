"""Summarize subscription SKU data supplied by check-vm-sizes.sh."""
import json
import sys

included = {"Standard_B1s", "Standard_B2ats_v2"}
target = sys.argv[1].lower() if len(sys.argv) > 1 else None
if target:
    included.add("Standard_B2pts_v2")
offers = set()
local = set()
for sku in json.load(sys.stdin):
    caps = {item["name"]: item["value"] for item in sku["capabilities"]}
    for region in sku["locations"]:
        region = region.lower()
        if target and region != target:
            continue
        # Conservatively omit candidates with even a zonal restriction in this region.
        if any(region in {loc.lower() for loc in (r.get("restrictionInfo", {}).get("locations") or r.get("values", []))}
               for r in sku["restrictions"]):
            continue
        name = sku["name"]
        if name in included:
            offers.add((region, name))
        elif (region == (target or "germanywestcentral") and name.startswith("Standard_")
              and caps.get("CpuArchitectureType") == "x64"
              and caps.get("vCPUs") in {"1", "2"} and 4 <= float(caps.get("MemoryGB", 0)) <= 8):
            local.add((name, caps["vCPUs"], caps["MemoryGB"]))

print("Student-offer candidates (B2pts_v2 requires Arm64):" if target else "Student-offer x86 candidates (region, size):")
for row in sorted(offers):
    print(*row)
if not offers:
    print("None found.")
print("Small x64 alternatives to price against credits (size, vCPUs, GiB):")
for row in sorted(local):
    print(*row)
if not local:
    print("None found.")
