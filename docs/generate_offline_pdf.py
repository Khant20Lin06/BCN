from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import cm
from reportlab.lib import colors
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle,
    HRFlowable, PageBreak, KeepTogether
)
from reportlab.lib.enums import TA_LEFT, TA_CENTER, TA_RIGHT
import re, os

# ── Colors ────────────────────────────────────────────────
BCN_GREEN       = colors.HexColor('#1E6B2E')
BCN_GREEN_DARK  = colors.HexColor('#155224')
BCN_GREEN_LIGHT = colors.HexColor('#E8F5E9')
BCN_GOLD        = colors.HexColor('#B8860B')
BCN_ORANGE      = colors.HexColor('#E65100')
BCN_ORANGE_LITE = colors.HexColor('#FFF3E0')
BCN_RED         = colors.HexColor('#C62828')
BCN_RED_LITE    = colors.HexColor('#FFEBEE')
BCN_BLUE        = colors.HexColor('#1565C0')
BCN_BLUE_LITE   = colors.HexColor('#E3F2FD')
HEADER_BG       = colors.HexColor('#1E6B2E')
HEADER_FG       = colors.white
ROW_ALT         = colors.HexColor('#F1F8F2')
ROW_NORMAL      = colors.white
BORDER          = colors.HexColor('#C8E6C9')
LIGHT_GRAY      = colors.HexColor('#F5F5F5')
MID_GRAY        = colors.HexColor('#757575')
DARK_GRAY       = colors.HexColor('#212121')
CODE_BG         = colors.HexColor('#F0F4F0')
CODE_FG         = colors.HexColor('#1B5E20')
SECTION_LINE    = colors.HexColor('#A5D6A7')
MUST_HAVE_COLOR = colors.HexColor('#1B5E20')
SHOULD_HAVE_COL = colors.HexColor('#E65100')
CRITICAL_BG     = colors.HexColor('#FFEBEE')

PAGE_W, PAGE_H  = A4
MARGIN          = 1.8 * cm
USABLE          = PAGE_W - 2 * MARGIN

OUTPUT  = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\BCN_Offline_Feature_Spec.pdf'
MD_FILE = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\offline_spec.md'

# ── Doc ───────────────────────────────────────────────────
def make_doc():
    return SimpleDocTemplate(
        OUTPUT, pagesize=A4,
        leftMargin=MARGIN, rightMargin=MARGIN,
        topMargin=2.9*cm, bottomMargin=2.2*cm,
        title='BCN Eazy POS — Offline Feature Specification',
        author='BCN Technical Team',
        subject='Offline Requirements, UAT Checklist & Test Cases',
    )

# ── Header / Footer ───────────────────────────────────────
def on_page(canvas, doc):
    canvas.saveState()
    w, h = A4

    # Top bar
    canvas.setFillColor(BCN_GREEN)
    canvas.rect(0, h-1.7*cm, w, 1.7*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica-Bold', 9)
    canvas.drawString(MARGIN, h-1.05*cm, 'BCN Eazy POS — Offline Feature')
    canvas.setFont('Helvetica', 8)
    canvas.drawRightString(w-MARGIN, h-1.05*cm, 'Requirements Spec | UAT Checklist | Test Cases')

    # Bottom bar
    canvas.setFillColor(BCN_GREEN)
    canvas.rect(0, 0, w, 0.95*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica', 7.5)
    canvas.drawString(MARGIN, 0.33*cm, 'BCN Release — Offline Mode  |  Updated 2026-06-04  |  CONFIDENTIAL')
    canvas.drawRightString(w-MARGIN, 0.33*cm, f'Page {doc.page}')
    canvas.restoreState()

# ── Style factory ─────────────────────────────────────────
def S(name, **kw):
    base = getSampleStyleSheet()['Normal']
    return ParagraphStyle(name, parent=base, **kw)

sTitle   = S('T',  fontSize=28, textColor=colors.white, fontName='Helvetica-Bold', alignment=TA_CENTER, leading=34)
sSub     = S('Su', fontSize=14, textColor=colors.white, fontName='Helvetica',      alignment=TA_CENTER, leading=18)
sCapt    = S('Ca', fontSize=9,  textColor=MID_GRAY,     fontName='Helvetica',      alignment=TA_CENTER)
sH1      = S('H1', fontSize=13, textColor=colors.white, fontName='Helvetica-Bold', leading=16, spaceAfter=0, spaceBefore=0)
sH2      = S('H2', fontSize=11, textColor=BCN_GREEN_DARK,fontName='Helvetica-Bold',leading=14, spaceAfter=3, spaceBefore=10)
sH3      = S('H3', fontSize=10, textColor=BCN_GREEN,    fontName='Helvetica-Bold', leading=13, spaceAfter=3, spaceBefore=7)
sBody    = S('Bo', fontSize=8.5,textColor=DARK_GRAY,    fontName='Helvetica',      leading=13, spaceAfter=2)
sBullet  = S('Bu', fontSize=8.5,textColor=DARK_GRAY,    fontName='Helvetica',      leading=13, spaceAfter=2, leftIndent=12, firstLineIndent=-8)
sCode    = S('Co', fontSize=7.5,textColor=CODE_FG,      fontName='Courier',        leading=11, spaceAfter=1, spaceBefore=1,
             backColor=CODE_BG, leftIndent=8, rightIndent=8)
sTH      = S('TH', fontSize=8,  textColor=HEADER_FG,    fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
sTD      = S('TD', fontSize=8,  textColor=DARK_GRAY,    fontName='Helvetica',      alignment=TA_LEFT,   leading=10)
sTDc     = S('TC', fontSize=8,  textColor=DARK_GRAY,    fontName='Helvetica',      alignment=TA_CENTER, leading=10)
sTDcode  = S('TK', fontSize=7.5,textColor=CODE_FG,      fontName='Courier',        alignment=TA_LEFT,   leading=10)
sTDmust  = S('TM', fontSize=7.5,textColor=colors.white, fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
sNum     = S('Nu', fontSize=8.5,textColor=DARK_GRAY,    fontName='Helvetica',      leading=13, spaceAfter=2, leftIndent=14, firstLineIndent=-10)
sCB      = S('CB', fontSize=8.5,textColor=DARK_GRAY,    fontName='Helvetica',      leading=13, spaceAfter=2, leftIndent=12, firstLineIndent=-12)

def inline(txt):
    txt = txt.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
    txt = re.sub(r'\*\*\*(.+?)\*\*\*', r'<b><i>\1</i></b>', txt)
    txt = re.sub(r'\*\*(.+?)\*\*',     r'<b>\1</b>',         txt)
    txt = re.sub(r'\*(.+?)\*',         r'<i>\1</i>',          txt)
    txt = re.sub(r'`([^`]+)`',
        r'<font name="Courier" color="#1B5E20" backColor="#F0F4F0"> \1 </font>', txt)
    return txt

# ── Widgets ───────────────────────────────────────────────
def h1_block(text):
    p = Paragraph(inline(text), sH1)
    t = Table([[p]], colWidths=[USABLE])
    t.setStyle(TableStyle([
        ('BACKGROUND', (0,0),(-1,-1), BCN_GREEN),
        ('TOPPADDING', (0,0),(-1,-1), 7),
        ('BOTTOMPADDING',(0,0),(-1,-1),7),
        ('LEFTPADDING',(0,0),(-1,-1), 10),
    ]))
    return t

def hr(color=SECTION_LINE, thick=0.5):
    return HRFlowable(width='100%', thickness=thick, color=color, spaceAfter=4, spaceBefore=2)

def priority_badge(txt):
    """Colored badge for Must Have / Should Have / Critical / High / Medium"""
    t = txt.strip()
    if 'Must Have' in t or 'Critical' in t:
        bg, fg = MUST_HAVE_COLOR, colors.white
    elif 'Should Have' in t or 'High' in t:
        bg, fg = BCN_ORANGE, colors.white
    elif 'Medium' in t:
        bg, fg = BCN_BLUE, colors.white
    else:
        bg, fg = LIGHT_GRAY, DARK_GRAY
    style = S('PB', fontSize=7, textColor=fg, fontName='Helvetica-Bold',
              alignment=TA_CENTER, leading=9)
    cell = Table([[Paragraph(t, style)]], colWidths=[2.2*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), bg),
        ('TOPPADDING',(0,0),(-1,-1), 3),
        ('BOTTOMPADDING',(0,0),(-1,-1),3),
        ('LEFTPADDING',(0,0),(-1,-1), 3),
        ('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

def status_badge(txt):
    t = txt.strip()
    if 'Pending' in t:
        bg, fg = BCN_ORANGE_LITE, BCN_ORANGE
    elif 'Pass' in t:
        bg, fg = BCN_GREEN_LIGHT, BCN_GREEN_DARK
    elif 'Fail' in t:
        bg, fg = BCN_RED_LITE, BCN_RED
    else:
        bg, fg = LIGHT_GRAY, MID_GRAY
    style = S('SB', fontSize=7, textColor=fg, fontName='Helvetica-Bold',
              alignment=TA_CENTER, leading=9)
    cell = Table([[Paragraph(t, style)]], colWidths=[1.8*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), bg),
        ('TOPPADDING',(0,0),(-1,-1), 2),
        ('BOTTOMPADDING',(0,0),(-1,-1),2),
        ('LEFTPADDING',(0,0),(-1,-1), 3),
        ('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

# ── Smart table builder ───────────────────────────────────
def build_table(headers, rows, col_widths=None):
    n = len(headers)
    if col_widths is None:
        col_widths = [USABLE/n]*n

    # Detect special column indices
    priority_cols = [i for i,h in enumerate(headers) if 'Priority' in h]
    status_cols   = [i for i,h in enumerate(headers) if 'Status' in h]
    id_cols       = [i for i,h in enumerate(headers) if h in ('ID','#','Step')]
    center_cols   = set(priority_cols + status_cols + id_cols)

    th_row = [Paragraph(h, sTH) for h in headers]
    table_rows = [th_row]

    for ri, row in enumerate(rows):
        bg = ROW_ALT if ri % 2 == 1 else ROW_NORMAL
        cells = []
        for ci, cell in enumerate(row):
            txt = str(cell)
            if ci in priority_cols:
                cells.append(priority_badge(txt))
            elif ci in status_cols:
                cells.append(status_badge(txt))
            elif ci in id_cols:
                cells.append(Paragraph(f'<b>{txt}</b>', sTDc))
            elif txt.startswith('/') or (txt.startswith('`') and txt.endswith('`')):
                cells.append(Paragraph(txt.strip('`'), sTDcode))
            else:
                cells.append(Paragraph(inline(txt), sTD))
        table_rows.append(cells)

    t = Table(table_rows, colWidths=col_widths, repeatRows=1)
    t.setStyle(TableStyle([
        ('BACKGROUND',    (0,0), (-1,0),  HEADER_BG),
        ('TEXTCOLOR',     (0,0), (-1,0),  HEADER_FG),
        ('VALIGN',        (0,0), (-1,-1), 'MIDDLE'),
        ('GRID',          (0,0), (-1,-1), 0.4, BORDER),
        ('ROWBACKGROUNDS',(0,1), (-1,-1), [ROW_NORMAL, ROW_ALT]),
        ('TOPPADDING',    (0,0), (-1,-1), 4),
        ('BOTTOMPADDING', (0,0), (-1,-1), 4),
        ('LEFTPADDING',   (0,0), (-1,-1), 5),
        ('RIGHTPADDING',  (0,0), (-1,-1), 5),
    ]))
    return t

# ── Markdown parser ───────────────────────────────────────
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
            in_table = False; return
        real = [r for r in table_rows
                if not all(c.strip().replace('-','').replace(':','') == '' for c in r)]
        if len(real) >= 1:
            headers = real[0]
            data    = real[1:]
            n = len(headers)

            # auto widths per column count and header names
            if n == 2:
                cw = [USABLE*0.28, USABLE*0.72]
            elif n == 3:
                if any('Req' in h or 'Rule' in h for h in headers):
                    cw = [USABLE*0.13, USABLE*0.55, USABLE*0.32]
                elif any('Column' in h or 'Added' in h for h in headers):
                    cw = [USABLE*0.22, USABLE*0.18, USABLE*0.60]
                else:
                    cw = [USABLE*0.20, USABLE*0.45, USABLE*0.35]
            elif n == 4:
                if any('Priority' in h for h in headers):
                    cw = [USABLE*0.10, USABLE*0.42, USABLE*0.25, USABLE*0.23]
                elif any('Status' in h for h in headers):
                    cw = [USABLE*0.11, USABLE*0.20, USABLE*0.38, USABLE*0.20, USABLE*0.11][:n]
                    if len(cw) < n: cw = [USABLE/n]*n
                else:
                    cw = [USABLE*0.20, USABLE*0.20, USABLE*0.35, USABLE*0.25]
            elif n == 5:
                if any('Status' in h for h in headers):
                    cw = [USABLE*0.10, USABLE*0.20, USABLE*0.30, USABLE*0.27, USABLE*0.13]
                else:
                    cw = [USABLE/5]*5
            else:
                cw = [USABLE/n]*n

            story.append(Spacer(1, 3))
            story.append(build_table(headers, data, cw))
            story.append(Spacer(1, 6))
        table_rows.clear()
        in_table = False

    while i < len(lines):
        raw = lines[i].rstrip('\n')
        stripped = raw.strip()

        # code block
        if stripped.startswith('```'):
            if not in_code:
                in_code = True; code_buf = []
            else:
                in_code = False
                if code_buf:
                    story.append(Spacer(1,3))
                    for cl in code_buf:
                        esc = cl.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
                        story.append(Paragraph(esc or '&nbsp;', sCode))
                    story.append(Spacer(1,3))
            i += 1; continue

        if in_code:
            code_buf.append(raw); i += 1; continue

        # table
        if stripped.startswith('|'):
            cols = [c.strip() for c in stripped.strip('|').split('|')]
            table_rows.append(cols)
            in_table = True; i += 1; continue
        else:
            if in_table: flush_table()

        # blank / hr
        if stripped == '':
            story.append(Spacer(1, 4)); i += 1; continue
        if stripped == '---':
            story.append(hr()); i += 1; continue

        # headings
        if stripped.startswith('#### '):
            story.append(KeepTogether([Spacer(1,2), Paragraph(inline(stripped[5:]), sH3)]))
            i += 1; continue
        if stripped.startswith('### '):
            story.append(KeepTogether([Spacer(1,3), Paragraph(inline(stripped[4:]), sH3)]))
            i += 1; continue
        if stripped.startswith('## '):
            story.append(KeepTogether([Spacer(1,6), Paragraph(inline(stripped[3:]), sH2), hr()]))
            i += 1; continue
        if stripped.startswith('# '):
            story.append(Spacer(1,8))
            story.append(h1_block(stripped[2:]))
            story.append(Spacer(1,6))
            i += 1; continue

        # numbered list
        m = re.match(r'^(\d+)\.\s+(.*)', stripped)
        if m:
            story.append(Paragraph(f'<b>{m.group(1)}.</b>  {inline(m.group(2))}', sNum))
            i += 1; continue

        # checkbox
        if re.match(r'^-\s+\[.?\]', stripped):
            checked = '✓' if '[x]' in stripped.lower() else '☐'
            txt = re.sub(r'^-\s+\[.?\]\s*', '', stripped)
            story.append(Paragraph(f'{checked}  {inline(txt)}', sCB))
            i += 1; continue

        # bullet
        if stripped.startswith('- ') or stripped.startswith('* '):
            story.append(Paragraph(f'•  {inline(stripped[2:])}', sBullet))
            i += 1; continue

        # normal
        txt = inline(stripped)
        if txt:
            story.append(Paragraph(txt, sBody))
        i += 1

    if in_table: flush_table()
    return story

# ── Cover page ────────────────────────────────────────────
def cover_page():
    story = []
    story.append(Spacer(1, 2.2*cm))

    # Title banner
    title_t = Table(
        [[Paragraph('BCN Eazy POS', sTitle)],
         [Paragraph('Offline Feature', sSub)],
         [Paragraph('Requirements Specification  |  UAT Checklist  |  Test Cases', S('cs',
             fontSize=9, textColor=colors.HexColor('#A5D6A7'), fontName='Helvetica',
             alignment=TA_CENTER, leading=12))]],
        colWidths=[USABLE]
    )
    title_t.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), BCN_GREEN_DARK),
        ('TOPPADDING',(0,0),(-1,-1), 14),
        ('BOTTOMPADDING',(0,0),(-1,-1), 14),
    ]))
    story.append(title_t)
    story.append(Spacer(1, 0.5*cm))

    story.append(Paragraph('Draft 1.0  —  Updated 2026-06-04', sCapt))
    story.append(Spacer(1, 0.3*cm))
    story.append(HRFlowable(width='50%', thickness=1.5, color=BCN_GOLD, hAlign='CENTER'))
    story.append(Spacer(1, 0.5*cm))

    # Info table
    info = [
        ['Project',  'BCN Eazy POS Mobile Application'],
        ['Feature',  'Offline Mode — Full Offline Transaction & Sync'],
        ['Version',  'Draft 1.0'],
        ['Status',   'In Review'],
        ['Date',     '2026-06-04'],
        ['Scope',    'Connectivity, Catalog, Cart, Queue, Sync, Conflict Resolution'],
    ]
    kw = S('ik', fontSize=9, fontName='Helvetica-Bold', textColor=BCN_GREEN_DARK)
    vw = S('iv', fontSize=9, fontName='Helvetica', textColor=DARK_GRAY)
    info_t = Table(
        [[Paragraph(r[0], kw), Paragraph(r[1], vw)] for r in info],
        colWidths=[USABLE*0.22, USABLE*0.78]
    )
    info_t.setStyle(TableStyle([
        ('GRID',          (0,0),(-1,-1), 0.5, BORDER),
        ('BACKGROUND',    (0,0),(0,-1),  BCN_GREEN_LIGHT),
        ('ROWBACKGROUNDS',(0,0),(-1,-1), [colors.white, ROW_ALT]),
        ('TOPPADDING',    (0,0),(-1,-1), 6),
        ('BOTTOMPADDING', (0,0),(-1,-1), 6),
        ('LEFTPADDING',   (0,0),(-1,-1), 8),
    ]))
    story.append(info_t)
    story.append(Spacer(1, 0.7*cm))

    # Section badges
    sections = [
        ('1', 'Executive\nSummary',    BCN_GREEN_DARK),
        ('2', 'Current\nState (As-Is)',BCN_GREEN),
        ('3', 'Feature\nRequirements', BCN_GREEN),
        ('4', 'DB Schema\nChanges',    BCN_GOLD),
        ('5', 'Technical\nArchitecture',BCN_GOLD),
        ('6', 'UAT\nChecklist',        BCN_ORANGE),
        ('7', 'Test Cases\n(Detailed)',BCN_ORANGE),
        ('8', 'Out of\nScope',         MID_GRAY),
        ('9', 'Sign-Off',              BCN_GREEN_DARK),
    ]
    badge_style = S('bg', fontSize=8, textColor=colors.white,
                    fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
    num_style   = S('bn', fontSize=14, textColor=colors.white,
                    fontName='Helvetica-Bold', alignment=TA_CENTER, leading=16)
    badge_rows = []
    row_cells = []
    for idx, (num, lbl, col) in enumerate(sections):
        cell = Table(
            [[Paragraph(num, num_style)], [Paragraph(lbl, badge_style)]],
            colWidths=[USABLE/3]
        )
        cell.setStyle(TableStyle([
            ('BACKGROUND',(0,0),(-1,-1), col),
            ('TOPPADDING',(0,0),(-1,-1), 10),
            ('BOTTOMPADDING',(0,0),(-1,-1),10),
            ('ALIGN',    (0,0),(-1,-1), 'CENTER'),
            ('VALIGN',   (0,0),(-1,-1), 'MIDDLE'),
        ]))
        row_cells.append(cell)
        if len(row_cells) == 3 or idx == len(sections)-1:
            while len(row_cells) < 3:
                row_cells.append(Spacer(1,1))
            badge_rows.append(row_cells[:])
            row_cells.clear()

    bt = Table(badge_rows, colWidths=[USABLE/3]*3, rowHeights=None)
    bt.setStyle(TableStyle([
        ('GRID',(0,0),(-1,-1), 1, colors.white),
        ('TOPPADDING',(0,0),(-1,-1), 0),
        ('BOTTOMPADDING',(0,0),(-1,-1), 0),
        ('LEFTPADDING',(0,0),(-1,-1), 0),
        ('RIGHTPADDING',(0,0),(-1,-1), 0),
    ]))
    story.append(bt)

    # Legend
    story.append(Spacer(1, 0.5*cm))
    leg_data = [
        [priority_badge('Must Have'), Paragraph('Core requirement — must be delivered in this release', sBody),
         priority_badge('Should Have'), Paragraph('Important but can slip to next patch', sBody)],
        [priority_badge('Critical'),   Paragraph('Blocking bug or safety issue', sBody),
         status_badge('Pending'),      Paragraph('UAT not yet executed', sBody)],
    ]
    leg_t = Table(leg_data, colWidths=[2.3*cm, USABLE/2-2.3*cm, 2.3*cm, USABLE/2-2.3*cm])
    leg_t.setStyle(TableStyle([
        ('VALIGN',(0,0),(-1,-1),'MIDDLE'),
        ('TOPPADDING',(0,0),(-1,-1),3),
        ('BOTTOMPADDING',(0,0),(-1,-1),3),
        ('LEFTPADDING',(0,0),(-1,-1),4),
    ]))
    story.append(leg_t)
    story.append(PageBreak())
    return story

# ── Main ──────────────────────────────────────────────────
def main():
    print('Building PDF...')
    doc  = make_doc()
    body = cover_page() + parse_md(MD_FILE)
    doc.build(body, onFirstPage=on_page, onLaterPages=on_page)
    size = os.path.getsize(OUTPUT) / 1024
    print(f'Done: {OUTPUT}  ({size:.1f} KB)')

if __name__ == '__main__':
    main()
