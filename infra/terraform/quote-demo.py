"""Show the public Linux compute quote for the proposed Belgium VM."""
import json
from urllib.parse import urlencode
from urllib.request import urlopen

filters = ("serviceName eq 'Virtual Machines' and armRegionName eq 'belgiumcentral' "
           "and armSkuName eq 'Standard_D2as_v4' and priceType eq 'Consumption'")
url = "https://prices.azure.com/api/retail/prices?" + urlencode({"$filter": filters})
rates = set()
while url:
    with urlopen(url, timeout=30) as response:
        page = json.load(response)
    for item in page["Items"]:
        label = " ".join(item[key] for key in ("productName", "skuName", "meterName")).lower()
        if any(word in label for word in ("windows", "spot", "low priority")):
            continue
        if item["unitOfMeasure"] == "1 Hour" and item["currencyCode"] == "USD" and item["retailPrice"] > 0:
            rates.add(item["retailPrice"])
    url = page.get("NextPageLink")
if len(rates) != 1:
    raise SystemExit("No unique regular Linux rate returned. Check the Azure pricing calculator.")
rate = rates.pop()
print(f"Belgium Central D2as v4, Linux compute only: USD {rate:.4f}/hour, "
      f"USD {2 * rate:.2f} for a 2-hour demo, USD {730 * rate:.2f} for 730 hours.")
