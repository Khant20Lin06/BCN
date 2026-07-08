from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import cm
from reportlab.lib import colors
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle,
    HRFlowable, PageBreak, ListFlowable, ListItem, KeepTogether
)
from reportlab.lib.enums import TA_LEFT, TA_CENTER, TA_RIGHT, TA_JUSTIFY
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
import os, re

# ─── Colors ───────────────────────────────────────────────
BCN_GREEN      = colors.HexColor('#1E6B2E')
BCN_GREEN_DARK = colors.HexColor('#155224')
BCN_GREEN_LIGHT= colors.HexColor('#E8F5E9')
BCN_GOLD       = colors.HexColor('#B8860B')
BCN_ORANGE     = colors.HexColor('#E65100')
HEADER_BG      = colors.HexColor('#1E6B2E')
HEADER_FG      = colors.white
ROW_ALT        = colors.HexColor('#F1F8F2')
ROW_NORMAL     = colors.white
BORDER_COLOR   = colors.HexColor('#C8E6C9')
LIGHT_GRAY     = colors.HexColor('#F5F5F5')
MID_GRAY       = colors.HexColor('#9E9E9E')
TEXT_DARK      = colors.HexColor('#212121')
CODE_BG        = colors.HexColor('#F0F4F0')
CODE_FG        = colors.HexColor('#1E3A1E')
SECTION_LINE   = colors.HexColor('#A5D6A7')

OUTPUT = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\BCN_Mobile_POS_Documentation.pdf'
MD_FILE = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\BCN_Mobile_POS_Release_Documentation.md'

# ─── Page template with header/footer ────────────────────
PAGE_W, PAGE_H = A4
MARGIN = 2*cm

def make_doc():
    doc = SimpleDocTemplate(
        OUTPUT,
        pagesize=A4,
        leftMargin=MARGIN, rightMargin=MARGIN,
        topMargin=2.8*cm, bottomMargin=2.2*cm,
        title='BCN Eazy POS — Release 0.4.1 Documentation',
        author='BCN Technical Team',
        subject='UAT & Technical Documentation',
    )
    return doc

def on_page(canvas, doc):
    canvas.saveState()
    w, h = A4
    # ── top bar ──
    canvas.setFillColor(BCN_GREEN)
    canvas.rect(0, h - 1.6*cm, w, 1.6*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica-Bold', 9)
    canvas.drawString(MARGIN, h - 1.1*cm, 'BCN Eazy POS — Mobile Application')
    canvas.setFont('Helvetica', 8)
    canvas.drawRightString(w - MARGIN, h - 1.1*cm, 'Release 0.4.1 Beta / UAT Documentation')
    # ── bottom bar ──
    canvas.setFillColor(BCN_GREEN)
    canvas.rect(0, 0, w, 0.9*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica', 7.5)
    canvas.drawString(MARGIN, 0.3*cm, f'Prepared for BCN Release 0.4.1 — Updated 2026-06-01')
    canvas.drawRightString(w - MARGIN, 0.3*cm, f'Page {doc.page}')
    canvas.restoreState()

# ─── Styles ───────────────────────────────────────────────
ss = getSampleStyleSheet()

def S(name, **kw):
    base = ss['Normal']
    return ParagraphStyle(name, parent=base, **kw)

sTitle      = S('sTitle',   fontSize=26, textColor=BCN_GREEN,      fontName='Helvetica-Bold',
                spaceAfter=4, spaceBefore=0, alignment=TA_CENTER)
sSubtitle   = S('sSub',     fontSize=15, textColor=BCN_GOLD,       fontName='Helvetica-Bold',
                spaceAfter=4, alignment=TA_CENTER)
sCaption    = S('sCap',     fontSize=9,  textColor=MID_GRAY,        fontName='Helvetica',
                spaceAfter=8, alignment=TA_CENTER)
sH1         = S('sH1',      fontSize=14, textColor=colors.white,    fontName='Helvetica-Bold',
                spaceAfter=0, spaceBefore=14, leading=18)
sH2         = S('sH2',      fontSize=11, textColor=BCN_GREEN_DARK,  fontName='Helvetica-Bold',
                spaceAfter=4, spaceBefore=10, leading=14)
sH3         = S('sH3',      fontSize=10, textColor=BCN_GREEN,       fontName='Helvetica-Bold',
                spaceAfter=3, spaceBefore=7,  leading=13)
sBody       = S('sBody',    fontSize=9,  textColor=TEXT_DARK,       fontName='Helvetica',
                spaceAfter=3, leading=13)
sBullet     = S('sBullet',  fontSize=9,  textColor=TEXT_DARK,       fontName='Helvetica',
                spaceAfter=2, leading=13, leftIndent=12, firstLineIndent=-8)
sCode       = S('sCode',    fontSize=8,  textColor=CODE_FG,         fontName='Courier',
                spaceAfter=2, leading=11, backColor=CODE_BG,
                leftIndent=8, rightIndent=8, spaceBefore=2)
sTH         = S('sTH',      fontSize=8,  textColor=HEADER_FG,       fontName='Helvetica-Bold',
                alignment=TA_CENTER, leading=10)
sTD         = S('sTD',      fontSize=8,  textColor=TEXT_DARK,       fontName='Helvetica',
                alignment=TA_LEFT, leading=10)
sTDc        = S('sTDc',     fontSize=8,  textColor=TEXT_DARK,       fontName='Helvetica',
                alignment=TA_CENTER, leading=10)
sTDcode     = S('sTDcode',  fontSize=7.5,textColor=CODE_FG,         fontName='Courier',
                alignment=TA_LEFT, leading=10)
sNumList    = S('sNum',     fontSize=9,  textColor=TEXT_DARK,       fontName='Helvetica',
                spaceAfter=2, leading=13, leftIndent=14, firstLineIndent=-10)

def h1_block(text):
    """Green banner for H1."""
    p = Paragraph(text, sH1)
    t = Table([[p]], colWidths=[PAGE_W - 2*MARGIN])
    t.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,-1), BCN_GREEN),
        ('TOPPADDING',  (0,0), (-1,-1), 6),
        ('BOTTOMPADDING',(0,0),(-1,-1), 6),
        ('LEFTPADDING', (0,0), (-1,-1), 10),
        ('ROUNDEDCORNERS', [4]),
    ]))
    return t

def h2_block(text):
    return Paragraph(text, sH2)

def h3_block(text):
    return Paragraph(f'<font color="#1E6B2E">▶</font>  {text}', sH3)

def hr():
    return HRFlowable(width='100%', thickness=0.5, color=SECTION_LINE, spaceAfter=4, spaceBefore=2)

# ─── Table builder ────────────────────────────────────────
def build_table(header_row, data_rows, col_widths=None):
    usable = PAGE_W - 2*MARGIN
    n = len(header_row)
    if col_widths is None:
        col_widths = [usable/n]*n

    th = [Paragraph(c, sTH) for c in header_row]
    rows = [th]
    for i, dr in enumerate(data_rows):
        bg = ROW_ALT if i % 2 == 1 else ROW_NORMAL
        row = []
        for cell in dr:
            txt = str(cell)
            # detect code-like cells
            if txt.startswith('/') or txt.startswith('`') or ('^' in txt and '.' in txt):
                txt = txt.replace('`','')
                row.append(Paragraph(txt, sTDcode))
            else:
                row.append(Paragraph(txt, sTD))
        rows.append(row)

    t = Table(rows, colWidths=col_widths, repeatRows=1)
    style = [
        ('BACKGROUND',    (0,0), (-1,0),  HEADER_BG),
        ('TEXTCOLOR',     (0,0), (-1,0),  HEADER_FG),
        ('FONTNAME',      (0,0), (-1,0),  'Helvetica-Bold'),
        ('FONTSIZE',      (0,0), (-1,0),  8),
        ('ALIGN',         (0,0), (-1,0),  'CENTER'),
        ('VALIGN',        (0,0), (-1,-1), 'MIDDLE'),
        ('GRID',          (0,0), (-1,-1), 0.4, BORDER_COLOR),
        ('ROWBACKGROUNDS',(0,1), (-1,-1), [ROW_NORMAL, ROW_ALT]),
        ('TOPPADDING',    (0,0), (-1,-1), 4),
        ('BOTTOMPADDING', (0,0), (-1,-1), 4),
        ('LEFTPADDING',   (0,0), (-1,-1), 5),
        ('RIGHTPADDING',  (0,0), (-1,-1), 5),
    ]
    t.setStyle(TableStyle(style))
    return t

# ─── Parse markdown ───────────────────────────────────────
def parse_md(path):
    with open(path, encoding='utf-8') as f:
        lines = f.readlines()

    story = []
    i = 0
    in_code = False
    code_buf = []
    in_table = False
    table_rows = []

    def flush_table():
        nonlocal table_rows, in_table
        if not table_rows:
            in_table = False
            return
        # separator row (---|---) filtering
        real = [r for r in table_rows if not all(c.strip().replace('-','').replace(':','') == '' for c in r)]
        if len(real) >= 1:
            header = real[0]
            data   = real[1:]
            n = len(header)
            usable = PAGE_W - 2*MARGIN
            # smart widths
            if n == 2:
                cw = [usable*0.3, usable*0.7]
            elif n == 3:
                cw = [usable*0.22, usable*0.45, usable*0.33]
            elif n == 4:
                cw = [usable*0.13, usable*0.28, usable*0.37, usable*0.22]
            elif n == 5:
                cw = [usable*0.1, usable*0.22, usable*0.28, usable*0.28, usable*0.12]
            else:
                cw = [usable/n]*n
            story.append(Spacer(1, 3))
            story.append(build_table(header, data, cw))
            story.append(Spacer(1, 5))
        table_rows = []
        in_table = False

    while i < len(lines):
        raw = lines[i].rstrip('\n')
        stripped = raw.strip()

        # ── code block ──
        if stripped.startswith('```'):
            if not in_code:
                in_code = True
                code_buf = []
            else:
                in_code = False
                if code_buf:
                    # render as grey box
                    story.append(Spacer(1,3))
                    for cl in code_buf:
                        esc = cl.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
                        story.append(Paragraph(esc or '&nbsp;', sCode))
                    story.append(Spacer(1,3))
            i += 1
            continue

        if in_code:
            code_buf.append(raw)
            i += 1
            continue

        # ── table row ──
        if stripped.startswith('|'):
            cols = [c.strip() for c in stripped.strip('|').split('|')]
            table_rows.append(cols)
            in_table = True
            i += 1
            continue
        else:
            if in_table:
                flush_table()

        # ── blank line ──
        if stripped == '' or stripped == '---':
            if stripped == '---':
                story.append(hr())
            else:
                story.append(Spacer(1, 4))
            i += 1
            continue

        # ── headings ──
        if stripped.startswith('#### '):
            story.append(h3_block(stripped[5:]))
            i += 1; continue
        if stripped.startswith('### '):
            story.append(h3_block(stripped[4:]))
            i += 1; continue
        if stripped.startswith('## '):
            story.append(h2_block(stripped[3:]))
            story.append(hr())
            i += 1; continue
        if stripped.startswith('# '):
            txt = stripped[2:]
            story.append(Spacer(1,6))
            story.append(h1_block(txt))
            story.append(Spacer(1,6))
            i += 1; continue

        # ── numbered list ──
        m = re.match(r'^(\d+)\.\s+(.*)', stripped)
        if m:
            num, txt = m.group(1), m.group(2)
            txt = inline_fmt(txt)
            story.append(Paragraph(f'{num}.  {txt}', sNumList))
            i += 1; continue

        # ── bullet list ──
        if stripped.startswith('- ') or stripped.startswith('* '):
            txt = inline_fmt(stripped[2:])
            story.append(Paragraph(f'•  {txt}', sBullet))
            i += 1; continue

        # ── checkbox list ──
        if stripped.startswith('- [ ]') or stripped.startswith('- [x]'):
            checked = '✓' if '[x]' in stripped else '☐'
            txt = inline_fmt(stripped[6:])
            story.append(Paragraph(f'{checked}  {txt}', sBullet))
            i += 1; continue

        # ── normal paragraph ──
        txt = inline_fmt(stripped)
        if txt:
            story.append(Paragraph(txt, sBody))
        i += 1

    if in_table:
        flush_table()

    return story

def inline_fmt(txt):
    """Convert basic markdown inline to ReportLab XML."""
    txt = txt.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')
    # bold+italic ***
    txt = re.sub(r'\*\*\*(.+?)\*\*\*', r'<b><i>\1</i></b>', txt)
    # bold **
    txt = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', txt)
    # italic *
    txt = re.sub(r'\*(.+?)\*', r'<i>\1</i>', txt)
    # code `
    txt = re.sub(r'`([^`]+)`',
                 r'<font name="Courier" color="#1E3A1E" backColor="#F0F4F0"> \1 </font>', txt)
    return txt

# ─── Cover page ───────────────────────────────────────────
def cover_page():
    story = []
    story.append(Spacer(1, 2.5*cm))

    # big green title bar
    title_p = Paragraph('BCN Eazy POS', ParagraphStyle(
        'CoverTitle', fontSize=32, textColor=colors.white,
        fontName='Helvetica-Bold', alignment=TA_CENTER, leading=38))
    title_sub = Paragraph('Mobile Application', ParagraphStyle(
        'CoverSub', fontSize=18, textColor=colors.white,
        fontName='Helvetica', alignment=TA_CENTER, leading=22))

    cover_t = Table([[title_p], [title_sub]],
                    colWidths=[PAGE_W - 2*MARGIN])
    cover_t.setStyle(TableStyle([
        ('BACKGROUND',    (0,0),(-1,-1), BCN_GREEN),
        ('TOPPADDING',    (0,0),(-1,-1), 16),
        ('BOTTOMPADDING', (0,0),(-1,-1), 16),
        ('ROUNDEDCORNERS',[8]),
    ]))
    story.append(cover_t)
    story.append(Spacer(1, 0.6*cm))

    story.append(Paragraph('Release 0.4.1 Beta / UAT Documentation', ParagraphStyle(
        'CovRel', fontSize=15, textColor=BCN_GOLD, fontName='Helvetica-Bold',
        alignment=TA_CENTER, spaceAfter=6)))
    story.append(Paragraph('Technical Documentation  |  Functional Documentation  |  UAT Checklist', ParagraphStyle(
        'CovTag', fontSize=10, textColor=MID_GRAY, fontName='Helvetica',
        alignment=TA_CENTER, spaceAfter=4)))
    story.append(Paragraph('Prepared for BCN Release 0.4.1 — Updated 2026-06-01', ParagraphStyle(
        'CovDate', fontSize=9, textColor=MID_GRAY, fontName='Helvetica',
        alignment=TA_CENTER)))
    story.append(Spacer(1, 0.8*cm))
    story.append(HRFlowable(width='60%', thickness=1, color=BCN_GOLD, hAlign='CENTER'))
    story.append(Spacer(1, 0.6*cm))

    # info table
    info_data = [
        ['Document', 'BCN Eazy POS Mobile Application'],
        ['Version',  'Beta 0.4.1'],
        ['Scope',    'POS, Invoices, Inventory, Reports, Printing'],
        ['Status',   'Ready for UAT Review'],
        ['Date',     '2026-06-01'],
    ]
    usable = PAGE_W - 2*MARGIN
    info_t = Table(
        [[Paragraph(r[0], S('k', fontSize=9, fontName='Helvetica-Bold', textColor=BCN_GREEN_DARK)),
          Paragraph(r[1], S('v', fontSize=9, fontName='Helvetica', textColor=TEXT_DARK))]
         for r in info_data],
        colWidths=[usable*0.28, usable*0.72]
    )
    info_t.setStyle(TableStyle([
        ('GRID',          (0,0),(-1,-1), 0.5, BORDER_COLOR),
        ('BACKGROUND',    (0,0),(0,-1),  BCN_GREEN_LIGHT),
        ('ROWBACKGROUNDS',(0,0),(-1,-1), [colors.white, ROW_ALT]),
        ('TOPPADDING',    (0,0),(-1,-1), 6),
        ('BOTTOMPADDING', (0,0),(-1,-1), 6),
        ('LEFTPADDING',   (0,0),(-1,-1), 8),
    ]))
    story.append(info_t)
    story.append(Spacer(1, 1*cm))

    # section overview badges
    badges = [
        ('1', 'Executive Summary',      BCN_GREEN),
        ('2', 'Release Scope',          BCN_GREEN),
        ('3', 'Functional Docs',        BCN_GREEN),
        ('4', 'Technical Docs',         BCN_GOLD),
        ('5', 'UAT Documentation',      BCN_ORANGE),
        ('6', 'Release 2 Backlog',      MID_GRAY),
        ('7', 'Common Commands',        MID_GRAY),
        ('8', 'Troubleshooting',        MID_GRAY),
        ('9', 'Sign-Off',               BCN_GREEN_DARK),
    ]
    badge_rows = []
    row = []
    for idx, (num, lbl, col) in enumerate(badges):
        cell_p = Paragraph(
            f'<font color="white"><b>{num}</b></font><br/>'
            f'<font color="white" size="7">{lbl}</font>',
            ParagraphStyle('badge', fontSize=9, fontName='Helvetica',
                           alignment=TA_CENTER, leading=12))
        row.append(cell_p)
        if len(row) == 3 or idx == len(badges)-1:
            while len(row) < 3:
                row.append(Paragraph('', sBody))
            badge_rows.append(row)
            row = []

    badge_colors = [c for (_, _, c) in badges]
    usable = PAGE_W - 2*MARGIN
    bt = Table(badge_rows, colWidths=[usable/3]*3)
    style_cmds = [
        ('TOPPADDING',    (0,0),(-1,-1), 8),
        ('BOTTOMPADDING', (0,0),(-1,-1), 8),
        ('ROUNDEDCORNERS',[4]),
        ('ALIGN',         (0,0),(-1,-1), 'CENTER'),
    ]
    for bi, (_, _, col) in enumerate(badges):
        r, c = bi//3, bi%3
        style_cmds.append(('BACKGROUND', (c,r),(c,r), col))
    bt.setStyle(TableStyle(style_cmds))
    story.append(bt)
    story.append(PageBreak())
    return story

# ─── Build ───────────────────────────────────────────────
def main():
    doc = make_doc()
    story = []
    story += cover_page()
    story += parse_md(MD_FILE)
    doc.build(story, onFirstPage=on_page, onLaterPages=on_page)
    print(f'PDF created: {OUTPUT}')

if __name__ == '__main__':
    main()
