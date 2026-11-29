#!/usr/bin/env python3
"""
Samsung Galaxy Store APK fetcher for China Smart Manager (com.samsung.android.sm_cn).
Used by GitHub Actions to auto-fetch latest APK and upload to BizarreMod AIO releases.
Based on Samsung-Wallet-Fix fetch pattern by TheBizarreAbhishek.
"""

import re
import sys
import os
import urllib.request

# Samsung Galaxy Store API — CN Smart Manager via S24 Ultra China (SM-S9280, CHC)
SAMSUNG_API = (
    "https://vas.samsungapps.com/stub/stubDownload.as"
    "?appId=com.samsung.android.sm_cn"
    "&deviceId=SM-S9280"
    "&mcc=460&mnc=00&csc=CHC"
    "&sdkVer=34&pd=0"
    "&systemId=1608665720954"
    "&callerId=com.sec.android.app.samsungapps"
    "&abiType=64&extuk=0191d6627f38685f"
)

APK_FILENAME_PREFIX = "com.samsung.android.sm_cn"

def main():
    print("Querying Samsung Galaxy Store for China Smart Manager (com.samsung.android.sm_cn)...")
    try:
        req = urllib.request.Request(SAMSUNG_API, headers={"User-Agent": "SamsungApps"})
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = resp.read().decode("utf-8", errors="replace")
    except Exception as e:
        print(f"ERROR: {e}")
        sys.exit(1)

    rc = re.search(r"<resultCode>(\d+)</resultCode>", data)
    if not rc or rc.group(1) != "1":
        msg = re.search(r"<resultMsg>([^<]+)</resultMsg>", data)
        print(f"Samsung API Error: {msg.group(1) if msg else 'Unknown'}")
        print(f"Full response: {data}")
        sys.exit(1)

    uri_match = re.search(r"downloadURI><!\[CDATA\[([^\]]+)\]\]>", data)
    vc_match  = re.search(r"<versionCode>(\d+)</versionCode>", data)
    vn_match  = re.search(r"<versionName>([^<]+)</versionName>", data)
    sz_match  = re.search(r"<contentSize>(\d+)</contentSize>", data)

    if not uri_match:
        print("ERROR: Could not parse downloadURI from response")
        print(data)
        sys.exit(1)

    uri = uri_match.group(1)
    vc  = vc_match.group(1)  if vc_match  else "unknown"
    vn  = vn_match.group(1)  if vn_match  else "unknown"
    sz  = sz_match.group(1)  if sz_match  else "0"
    apk_filename = f"{APK_FILENAME_PREFIX}-{vn}.apk"

    print(f"Found: China Smart Manager v{vn} (code: {vc}), size: {int(sz)//(1024*1024)} MB")
    print(f"APK filename: {apk_filename}")

    # Write to GitHub Actions output
    github_output = os.environ.get("GITHUB_OUTPUT", "")
    if github_output:
        with open(github_output, "a") as f:
            f.write(f"version_code={vc}\n")
            f.write(f"version_name={vn}\n")
            f.write(f"download_url={uri}\n")
            f.write(f"apk_filename={apk_filename}\n")
            f.write(f"apk_size_mb={int(sz)//(1024*1024)}\n")
    else:
        print(f"version_code={vc}")
        print(f"version_name={vn}")
        print(f"download_url={uri}")
        print(f"apk_filename={apk_filename}")

    # Optionally download the APK (if OUTPUT_DIR env is set)
    output_dir = os.environ.get("OUTPUT_DIR", "")
    if output_dir:
        os.makedirs(output_dir, exist_ok=True)
        out_path = os.path.join(output_dir, apk_filename)
        print(f"Downloading APK to {out_path}...")
        try:
            req2 = urllib.request.Request(uri, headers={"User-Agent": "SamsungApps"})
            with urllib.request.urlopen(req2, timeout=120) as resp2, open(out_path, "wb") as f:
                downloaded = 0
                while True:
                    chunk = resp2.read(1024 * 1024)
                    if not chunk:
                        break
                    f.write(chunk)
                    downloaded += len(chunk)
                    print(f"  {downloaded//(1024*1024)} MB / {int(sz)//(1024*1024)} MB", end="\r")
            print(f"\nDone: {out_path} ({downloaded//(1024*1024)} MB)")
        except Exception as e:
            print(f"Download error: {e}")
            sys.exit(1)

if __name__ == "__main__":
    main()
