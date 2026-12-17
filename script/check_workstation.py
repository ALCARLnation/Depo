"""Optional Playwright smoke test. Requires an isolated local demo:seed database."""
import os
from playwright.sync_api import sync_playwright

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM"))
    page = browser.new_page(viewport={"width": 1366, "height": 768})
    errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.goto("http://127.0.0.1:" + os.getenv("PORT", "3000") + "/session/new")
    page.fill("#email_address", "estimator@demo-civil.local")
    page.fill("#password", "DemoPass123!")
    page.click("[type=submit]")
    page.locator('a[href*="/bid_revisions/"]').first.click()
    page.wait_for_selector("canvas")
    page.click('[title="Layout"]')
    page.get_by_text("Swap panel sides").click()
    page.get_by_text("Vertical toolbar").click()
    page.fill("[name=layoutName]", "Test view")
    page.get_by_text("Save layout").click()
    page.keyboard.press("Escape")
    page.reload()
    page.wait_for_selector(".vertical .east .tree")
    handle = page.locator(".east .handle").bounding_box()
    width = page.locator(".east").bounding_box()["width"]
    page.mouse.move(handle["x"] + 3, handle["y"] + 10)
    page.mouse.down()
    page.mouse.move(handle["x"] - 37, handle["y"] + 10, steps=6)
    page.mouse.up()
    assert page.locator(".east").bounding_box()["width"] > width
    page.keyboard.press("Control+k")
    page.wait_for_selector(".results")
    page.keyboard.press("Escape")
    page.click('[title="Layout"]')
    page.get_by_text("Factory defaults").click()
    tools = page.locator(".tools button")
    tools.first.drag_to(tools.nth(3))
    assert tools.nth(3).inner_text() == "Assembly"
    page.click('.tabs button:has-text("Resources")')
    page.click('.modes a:has-text("Summary")')
    page.wait_for_selector("h1")
    page.click('.modes a:has-text("Estimate")')
    page.wait_for_selector('.tabs button[aria-pressed=true]:has-text("Resources")')
    page.click('.tools button[title="Focus"]')
    page.wait_for_selector("aside", state="detached")
    page.keyboard.press("Escape")
    page.wait_for_selector("aside")
    assert not errors, errors
