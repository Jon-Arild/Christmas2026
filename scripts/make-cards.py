"""Lager boardingkort med QR-kode (ett per familie + testfamilien) som én PDF for utskrift.
Bruk: python3 scripts/make-cards.py https://julegave2026-ludvigsen.vercel.app ut.pdf
"""
import sys
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib.colors import HexColor, white
from reportlab.pdfgen import canvas
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.graphics.barcode.qr import QrCodeWidget
from reportlab.graphics.shapes import Drawing
from reportlab.graphics import renderPDF

BASE = sys.argv[1].rstrip('/') if len(sys.argv) > 1 else 'https://julegave2026-ludvigsen.vercel.app'
OUT = sys.argv[2] if len(sys.argv) > 2 else 'boardingkort.pdf'

F = '/usr/share/fonts/truetype/'
pdfmetrics.registerFont(TTFont('Serif', F + 'google-fonts/ofl/crimsontext/CrimsonText-Bold.ttf'))
pdfmetrics.registerFont(TTFont('SerifI', F + 'google-fonts/ofl/crimsontext/CrimsonText-Italic.ttf'))
pdfmetrics.registerFont(TTFont('Sans', F + 'dejavu/DejaVuSans.ttf'))
pdfmetrics.registerFont(TTFont('SansB', F + 'dejavu/DejaVuSans-Bold.ttf'))
pdfmetrics.registerFont(TTFont('Mono', F + 'dejavu/DejaVuSansMono.ttf'))

NIGHT = HexColor('#0b1530')
NIGHT2 = HexColor('#1a2b5c')
GOLD = HexColor('#e8c26a')
GOLD2 = HexColor('#f6dc9a')
CREAM = HexColor('#fbf7ee')
MUTED = HexColor('#aab3cc')
INK = HexColor('#1d2440')
RED = HexColor('#c8423c')

# Må stemme med supabase/seed.sql
FAMILIES = [
    ('Christopher, Trine, Hedda og Theo', 'grnefpc884yj', 'CT', False),
    ('Madelen, Chris, Leah, Ada, Eliah og Noah', 'apgp8waqwcdv', 'MC', False),
    ('Emilie, Tommy, Sanna, Linnea og Lavrans', 'gcfe3qn2qj5r', 'ET', False),
    ('Jonathan og Nelly', '2e2cej68d8j3', 'JN', False),
    ('Sarah', 'ybmk7bw5x7dv', 'SA', False),
    ('Testfamilien', 'pb9d6ni6pk7a', 'TEST', True),
]

W, H = A4
CARD_W, CARD_H = 186 * mm, 86 * mm
STUB_W = 58 * mm
LEFT = (W - CARD_W) / 2
TOPS = [H - 10 * mm - CARD_H, H - 10 * mm - 2 * CARD_H - 7 * mm, H - 10 * mm - 3 * CARD_H - 14 * mm]


def fit(c, text, font, size, max_w, min_size=8):
    while size > min_size and pdfmetrics.stringWidth(text, font, size) > max_w:
        size -= 0.5
    return size


def snow(c, x, y, w, h, seed):
    import random
    r = random.Random(seed)
    for _ in range(30):
        c.setFillColor(white)
        c.setFillAlpha(r.uniform(0.06, 0.22))
        c.circle(x + r.uniform(0, w), y + r.uniform(0, h), r.uniform(0.25, 0.9) * mm, stroke=0, fill=1)
    c.setFillAlpha(1)


def label(c, x, y, text):
    c.setFont('SansB', 6.2)
    c.setFillColor(GOLD)
    c.drawString(x, y, text.upper())


def card(c, x, y, name, token, code, is_test):
    url = f'{BASE}/?k={token}'
    main_w = CARD_W - STUB_W

    # Skjærelinje
    c.setStrokeColor(HexColor('#c9c9c9'))
    c.setLineWidth(0.3)
    c.setDash(2, 2)
    c.rect(x - 1.5 * mm, y - 1.5 * mm, CARD_W + 3 * mm, CARD_H + 3 * mm, stroke=1, fill=0)
    c.setDash()

    # Hoveddel (bakgrunn, glød og snø klippes til kortet)
    c.saveState()
    clip = c.beginPath()
    clip.rect(x, y, main_w, CARD_H)
    c.clipPath(clip, stroke=0, fill=0)
    c.setFillColor(NIGHT)
    c.rect(x, y, main_w, CARD_H, stroke=0, fill=1)
    c.setFillColor(NIGHT2)
    c.setFillAlpha(0.55)
    c.circle(x + main_w * 0.15, y + CARD_H * 1.05, 55 * mm, stroke=0, fill=1)
    c.setFillAlpha(1)
    snow(c, x, y, main_w, CARD_H, token)
    c.restoreState()

    # Stubb
    c.setFillColor(CREAM)
    c.rect(x + main_w, y, STUB_W, CARD_H, stroke=0, fill=1)

    # Perforering med hakk
    px = x + main_w
    c.setStrokeColor(MUTED)
    c.setLineWidth(0.6)
    c.setDash(1.2, 2.2)
    c.line(px, y + 4 * mm, px, y + CARD_H - 4 * mm)
    c.setDash()
    c.setFillColor(white)
    c.circle(px, y, 3.2 * mm, stroke=0, fill=1)
    c.circle(px, y + CARD_H, 3.2 * mm, stroke=0, fill=1)

    pad = 9 * mm
    tx = x + pad

    # Toppstripe
    c.setFont('SansB', 7)
    c.setFillColor(GOLD)
    c.drawString(tx, y + CARD_H - 10 * mm, 'BOARDINGKORT  ·  FAMILIETUR 2027')
    c.setFont('Mono', 7)
    c.setFillColor(MUTED)
    c.drawRightString(x + main_w - pad, y + CARD_H - 10 * mm, f'FLY JUL-{code}')
    c.setStrokeColor(GOLD)
    c.setLineWidth(0.5)
    c.line(tx, y + CARD_H - 12.5 * mm, x + main_w - pad, y + CARD_H - 12.5 * mm)

    # Fra -> Til
    row_y = y + CARD_H - 33 * mm
    label(c, tx, row_y + 13.5 * mm, 'Fra')
    c.setFont('Serif', 25)
    c.setFillColor(white)
    c.drawString(tx, row_y + 3 * mm, 'Hjemme')
    c.setFont('Sans', 6.5)
    c.setFillColor(MUTED)
    c.drawString(tx, row_y - 1 * mm, 'hos dere')

    # Fly-ikon (stilisert pil)
    ax = tx + 40 * mm
    c.setStrokeColor(GOLD)
    c.setLineWidth(0.8)
    c.setDash(1.5, 1.8)
    c.line(ax, row_y + 7 * mm, ax + 22 * mm, row_y + 7 * mm)
    c.setDash()
    c.setFillColor(GOLD)
    p = c.beginPath()
    p.moveTo(ax + 25 * mm, row_y + 7 * mm)
    p.lineTo(ax + 21.5 * mm, row_y + 9 * mm)
    p.lineTo(ax + 21.5 * mm, row_y + 5 * mm)
    p.close()
    c.drawPath(p, stroke=0, fill=1)

    dx = tx + 72 * mm
    label(c, dx, row_y + 13.5 * mm, 'Til')
    c.setFont('Serif', 25)
    c.setFillColor(GOLD2)
    c.drawString(dx, row_y + 3 * mm, '? ? ?')
    c.setFont('Sans', 6.5)
    c.setFillColor(MUTED)
    c.drawString(dx, row_y - 1 * mm, 'hemmelig')

    # Passasjerer
    py = y + CARD_H - 47 * mm
    label(c, tx, py + 4.5 * mm, 'Passasjerer')
    size = fit(c, name, 'Serif', 15, main_w - 2 * pad)
    c.setFont('Serif', size)
    c.setFillColor(white)
    c.drawString(tx, py - 1 * mm, name)

    # Detaljer
    dy = y + 15.5 * mm
    cols = [('Åpnes', 'Julaften 21:00'), ('Sete', 'Ved siden av alle'), ('Betalt av', 'Mamma og pappa')]
    col_w = (main_w - 2 * pad) / 3
    for i, (k, v) in enumerate(cols):
        cx = tx + i * col_w
        label(c, cx, dy + 4.5 * mm, k)
        c.setFont('SansB', 8.6)
        c.setFillColor(white)
        c.drawString(cx, dy - 0.5 * mm, v)

    c.setFont('SerifI', 9.5)
    c.setFillColor(GOLD2)
    c.drawString(tx, y + 6.5 * mm, 'Skann koden, løs gåtene sammen – og hold ut til julaften kl. 21:00.')

    # Stubb-innhold
    sx = x + main_w
    c.setFont('SansB', 7)
    c.setFillColor(INK)
    c.drawCentredString(sx + STUB_W / 2, y + CARD_H - 10 * mm, 'SKANN MEG')

    qr_size = 40 * mm
    w = QrCodeWidget(url, barLevel='M')
    b = w.getBounds()
    bw, bh = b[2] - b[0], b[3] - b[1]
    d = Drawing(qr_size, qr_size, transform=[qr_size / bw, 0, 0, qr_size / bh, 0, 0])
    w.barFillColor = INK
    d.add(w)
    qx = sx + (STUB_W - qr_size) / 2
    qy = y + CARD_H - 14 * mm - qr_size
    renderPDF.draw(d, c, qx, qy)

    host = BASE.split('://', 1)[-1]
    c.setFont('Mono', 5.2)
    c.setFillColor(HexColor('#5b6380'))
    s1 = fit(c, host, 'Mono', 5.2, STUB_W - 6 * mm, 4)
    c.setFont('Mono', s1)
    c.drawCentredString(sx + STUB_W / 2, qy - 3.2 * mm, host)
    c.setFont('Mono', 5.2)
    c.drawCentredString(sx + STUB_W / 2, qy - 6 * mm, f'/?k={token}')

    c.setFont('Mono', 9)
    c.setFillColor(INK)
    c.drawCentredString(sx + STUB_W / 2, y + 6.5 * mm, f'JUL-{code}')

    if is_test:
        c.saveState()
        c.translate(x + main_w * 0.70, y + CARD_H * 0.36)
        c.rotate(8)
        c.setStrokeColor(RED)
        c.setFillColor(RED)
        c.setLineWidth(1.4)
        c.roundRect(-30 * mm, -6 * mm, 60 * mm, 12 * mm, 2 * mm, stroke=1, fill=0)
        c.setFont('SansB', 11)
        c.drawCentredString(0, -2 * mm, 'TEST – IKKE GI BORT')
        c.restoreState()


def main():
    c = canvas.Canvas(OUT, pagesize=A4)
    c.setTitle('Boardingkort – Familietur 2027')
    c.setAuthor('Mamma og pappa')
    for i, (name, token, code, is_test) in enumerate(FAMILIES):
        slot = i % 3
        if i and slot == 0:
            c.showPage()
        card(c, LEFT, TOPS[slot], name, token, code, is_test)
        if slot == 2 or i == len(FAMILIES) - 1:
            c.setFont('Sans', 6.5)
            c.setFillColor(HexColor('#9a9a9a'))
            c.drawCentredString(W / 2, 8 * mm, 'Klipp langs den stiplede linjen. Skriv ut i 100 % størrelse (ikke «tilpass til side»).')
    c.save()
    print('Lagret', OUT)


if __name__ == '__main__':
    main()
