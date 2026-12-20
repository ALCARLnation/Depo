"""Run against a clean disposable installation only. See docs/PILOT.md."""
import os
import sys
import subprocess
from pathlib import Path
from check_authoring import author, expect, sync_playwright

mode, folder = sys.argv[1:]
assert mode in ("create", "compare")
url = "http://127.0.0.1:3471"
base = url + "/bids/1/bid_revisions/1"
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium", chromium_sandbox=True)
    page = browser.new_page(viewport={"width": 1366, "height": 768})
    page.goto(url + "/session/new")
    page.fill("#tenant_slug", "personal")
    page.fill("#email_address", "owner@example.org")
    page.fill("#password", os.environ["FIXTURE_PASSWORD"])
    page.click("[type=submit]")
    page.wait_for_selector(".global")
    if mode == "create":
        author(page, url)
        page.on("dialog", lambda dialog: dialog.accept())
        page.locator(".tree button[title='Excavator (equipment)']").click()
        page.fill("input[name=operating_rate]", "100")
        page.get_by_text("Apply changes", exact=True).click()
        expect(page.locator(".totals")).to_contain_text("$575.00")
        page.goto(base + "/proposal_artifacts/new")
        page.get_by_text("Freeze & continue").click()
        page.wait_for_selector("text=Freeze & continue", state="hidden")
        page.get_by_text("Generate", exact=True).click()
        page.wait_for_url("**/proposal_artifacts/1")
    for key in ["export", "proposal_artifacts/1/download"]:
        response = page.request.get(base + "/" + key)
        assert response.ok
        data = response.body()
        if key == "export":
            assert b"Excavator" in data and b"500.00" in data
        else:
            assert data.startswith(b"%PDF") and len(data) > 2000
            text = subprocess.check_output(["pdftotext", "-", "-"], input=data).decode()
            assert "North water main" in text and "575.00" in text and "— Bid Proposal" in text
        path = Path(folder) / key.split("/")[-1]
        if mode == "create":
            path.write_bytes(data)
        else:
            assert path.read_bytes() == data
        print(mode, key, len(data))
