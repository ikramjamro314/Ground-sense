import urllib.request
import re

url = "https://www.gstatic.com/bg3/boq-bard-web/islands/assets/islands-BtMIbXgl.js"
req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
with urllib.request.urlopen(req, timeout=15) as resp:
    js = resp.read().decode('utf-8')

print("JS len:", len(js))
# search for share or batchexecute RPC id
matches = re.findall(r'rpcId\s*:\s*["\']([^"\']+)["\']', js)
print("rpcIds found:", matches)

# look for "getShare" or "sharedChat" or "shared"
for m in re.finditer(r'share', js, re.IGNORECASE):
    s = max(0, m.start() - 50)
    e = min(len(js), m.end() + 50)
    if 'rpc' in js[s:e].lower() or 'batch' in js[s:e].lower():
        print("Share rpc context:", js[s:e])
