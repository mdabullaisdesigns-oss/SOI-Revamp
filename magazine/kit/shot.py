import sys
from playwright.sync_api import sync_playwright
src, out, wmm, hmm, dpi = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5])
W = round(wmm / 25.4 * 96); H = round(hmm / 25.4 * 96)
with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page(viewport={'width': W, 'height': H}, device_scale_factor=dpi / 96)
    pg.goto('file://' + src); pg.wait_for_load_state('networkidle'); pg.evaluate('document.fonts.ready'); pg.wait_for_timeout(300)
    pg.screenshot(path=out, type='jpeg', quality=95, clip={'x': 0, 'y': 0, 'width': W, 'height': H})
    b.close()
