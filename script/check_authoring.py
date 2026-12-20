"""Opt-in Chromium test. Creates a new bid in the local disposable demo database."""
import os
from playwright.sync_api import sync_playwright, expect


def author(page, url):
    page.goto(url + "/bids/new")
    page.fill("#bid_name", "North water main · browser check")
    page.get_by_text("Create bid", exact=True).click()
    page.wait_for_selector("canvas")
    editor = page.get_by_role("dialog", name="Edit", exact=True)

    def add(name, fields):
        page.keyboard.press("Alt+i")
        editor.get_by_role("button", name=name, exact=True).click()
        for field, value in fields.items():
            control = editor.locator(f"[name={field}]")
            if control.evaluate("el => el.tagName") == "SELECT":
                control.select_option(value)
            else:
                control.fill(value)
        editor.locator("button[type=submit]").click()
        expect(editor).not_to_be_visible(timeout=10000)
        expect(page.locator("footer [role=status]")).to_contain_text("Saved")

    add("New bid item", dict(owner_item_no="W1", description="Water main", qty="100", unit="LF"))
    add("New activity", dict(description="Install pipe", production_rate="20"))
    add("New resource", dict(resource_class="equipment", resource_code="Excavator", rate="80"))
    expect(page.locator(".totals")).to_contain_text("$400.00")
    page.reload()
    page.wait_for_selector("canvas")
    page.locator(".tree button[title='Excavator (equipment)']").click(button="right")
    editor.get_by_text("Move up", exact=True).wait_for()
    page.keyboard.press("Escape")
    page.click('.tools button[title="Pricing"]')
    pricing = page.get_by_role("dialog", name="Pricing", exact=True)
    pricing.locator("[name=profit_pct]").fill("0.05")
    pricing.locator("[name=bond_mode]").select_option("flat")
    pricing.locator("button[type=submit]").click()
    expect(page.locator(".totals")).to_contain_text("$460.00")


if __name__ == "__main__":
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM"))
        page = browser.new_page(viewport={"width": 1366, "height": 768})
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        url = "http://127.0.0.1:" + os.getenv("PORT", "3000")
        page.goto(url + "/session/new")
        page.fill("#email_address", "estimator@demo-civil.local")
        page.fill("#password", "DemoPass123!")
        page.click("[type=submit]")
        page.wait_for_selector(".global")
        author(page, url)
        assert not errors, errors
