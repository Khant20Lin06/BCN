# -*- coding: utf-8 -*-
import os, re, sys
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import cm
from reportlab.lib import colors
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle,
    HRFlowable, PageBreak, KeepTogether
)
from reportlab.lib.enums import TA_LEFT, TA_CENTER, TA_RIGHT

# ── Brand Colors ─────────────────────────────────────────
C_GREEN      = colors.HexColor('#1E6B2E')
C_GREEN_D    = colors.HexColor('#155224')
C_GREEN_L    = colors.HexColor('#E8F5E9')
C_GREEN_M    = colors.HexColor('#A5D6A7')
C_GOLD       = colors.HexColor('#B8860B')
C_ORANGE     = colors.HexColor('#E65100')
C_ORANGE_L   = colors.HexColor('#FFF3E0')
C_RED        = colors.HexColor('#C62828')
C_RED_L      = colors.HexColor('#FFEBEE')
C_BLUE       = colors.HexColor('#1565C0')
C_BLUE_L     = colors.HexColor('#E3F2FD')
C_HEADER_BG  = colors.HexColor('#1E6B2E')
C_HEADER_FG  = colors.white
C_ROW_A      = colors.white
C_ROW_B      = colors.HexColor('#F1F8F2')
C_BORDER     = colors.HexColor('#C8E6C9')
C_LGRAY      = colors.HexColor('#F5F5F5')
C_MGRAY      = colors.HexColor('#757575')
C_TEXT       = colors.HexColor('#212121')
C_CODE_BG    = colors.HexColor('#F0F4F0')
C_CODE_FG    = colors.HexColor('#1B5E20')
C_MUST       = colors.HexColor('#1B5E20')
C_SHOULD     = colors.HexColor('#E65100')
C_MED        = colors.HexColor('#1565C0')

PAGE_W, PAGE_H = A4
MARGIN = 1.8 * cm
USABLE = PAGE_W - 2 * MARGIN

OUTPUT  = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\BCN_EazyPOS_FRS.pdf'
MD_FILE = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\frs_spec.md'

# ── Document ─────────────────────────────────────────────
def make_doc():
    return SimpleDocTemplate(
        OUTPUT, pagesize=A4,
        leftMargin=MARGIN, rightMargin=MARGIN,
        topMargin=2.8*cm, bottomMargin=2.2*cm,
        title='BCN Eazy POS — Feature Requirements Specification',
        author='BCN Technical Team',
        subject='FRS, UAT Checklist and Test Cases v0.4.1',
    )

# ── Header / Footer ───────────────────────────────────────
def on_page(canvas, doc):
    canvas.saveState()
    w, h = A4
    canvas.setFillColor(C_GREEN)
    canvas.rect(0, h-1.7*cm, w, 1.7*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica-Bold', 9)
    canvas.drawString(MARGIN, h-1.05*cm, 'BCN Eazy POS — Mobile Application v0.4.1')
    canvas.setFont('Helvetica', 8)
    canvas.drawRightString(w-MARGIN, h-1.05*cm, 'Feature Requirements Specification | UAT | Test Cases')
    canvas.setFillColor(C_GREEN)
    canvas.rect(0, 0, w, 0.9*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica', 7.5)
    canvas.drawString(MARGIN, 0.32*cm, 'BCN Release 0.4.1  |  Updated 2026-06-04  |  CONFIDENTIAL')
    canvas.drawRightString(w-MARGIN, 0.32*cm, f'Page {doc.page}')
    canvas.restoreState()

# ── Style helpers ─────────────────────────────────────────
def S(name, **kw):
    base = getSampleStyleSheet()['Normal']
    return ParagraphStyle(name, parent=base, **kw)

sH1   = S('H1', fontSize=13, textColor=colors.white,
           fontName='Helvetica-Bold', leading=17, spaceAfter=0, spaceBefore=0)
sH2   = S('H2', fontSize=11, textColor=C_GREEN_D,
           fontName='Helvetica-Bold', leading=14, spaceAfter=3, spaceBefore=10)
sH3   = S('H3', fontSize=10, textColor=C_GREEN,
           fontName='Helvetica-Bold', leading=13, spaceAfter=3, spaceBefore=7)
sH4   = S('H4', fontSize=9,  textColor=C_GREEN_D,
           fontName='Helvetica-Bold', leading=12, spaceAfter=2, spaceBefore=5)
sBody = S('Bo', fontSize=8.5, textColor=C_TEXT,
           fontName='Helvetica', leading=13, spaceAfter=2)
sBul  = S('Bu', fontSize=8.5, textColor=C_TEXT,
           fontName='Helvetica', leading=13, spaceAfter=2,
           leftIndent=12, firstLineIndent=-8)
sNum  = S('Nu', fontSize=8.5, textColor=C_TEXT,
           fontName='Helvetica', leading=13, spaceAfter=2,
           leftIndent=14, firstLineIndent=-10)
sCB   = S('CB', fontSize=8.5, textColor=C_TEXT,
           fontName='Helvetica', leading=13, spaceAfter=2,
           leftIndent=12, firstLineIndent=-12)
sCode = S('Co', fontSize=7.5, textColor=C_CODE_FG,
           fontName='Courier', leading=11, spaceAfter=1, spaceBefore=1,
           backColor=C_CODE_BG, leftIndent=8, rightIndent=8)
sTH   = S('TH', fontSize=7.8, textColor=C_HEADER_FG,
           fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
sTD   = S('TD', fontSize=7.8, textColor=C_TEXT,
           fontName='Helvetica', alignment=TA_LEFT, leading=10)
sTDc  = S('TC', fontSize=7.8, textColor=C_TEXT,
           fontName='Helvetica', alignment=TA_CENTER, leading=10)
sTDk  = S('TK', fontSize=7.5, textColor=C_CODE_FG,
           fontName='Courier', alignment=TA_LEFT, leading=10)

# ── Inline markdown ───────────────────────────────────────
def inl(txt):
    txt = txt.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
    txt = re.sub(r'\*\*\*(.+?)\*\*\*', r'<b><i>\1</i></b>', txt)
    txt = re.sub(r'\*\*(.+?)\*\*',     r'<b>\1</b>', txt)
    txt = re.sub(r'\*(.+?)\*',         r'<i>\1</i>', txt)
    txt = re.sub(r'`([^`]+)`',
        r'<font name="Courier" color="#1B5E20" backColor="#F0F4F0"> \1 </font>', txt)
    return txt

# ── Widget builders ───────────────────────────────────────
def h1_block(text):
    p = Paragraph(inl(text), sH1)
    t = Table([[p]], colWidths=[USABLE])
    t.setStyle(TableStyle([
        ('BACKGROUND', (0,0),(-1,-1), C_GREEN),
        ('TOPPADDING', (0,0),(-1,-1), 7),
        ('BOTTOMPADDING',(0,0),(-1,-1),7),
        ('LEFTPADDING',(0,0),(-1,-1),10),
    ]))
    return t

def hr(c=C_GREEN_M, t=0.5):
    return HRFlowable(width='100%', thickness=t, color=c,
                      spaceAfter=4, spaceBefore=2)

def req_badge(txt):
    t = txt.strip()
    bg = C_MUST if 'Must' in t or 'Critical' in t else \
         C_SHOULD if 'Should' in t or 'High' in t else \
         C_MED if 'Medium' in t else C_MGRAY
    sty = S('rb', fontSize=7, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=9)
    cell = Table([[Paragraph(t, sty)]], colWidths=[2.1*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), bg),
        ('TOPPADDING',(0,0),(-1,-1),2),('BOTTOMPADDING',(0,0),(-1,-1),2),
        ('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

def status_badge(txt):
    t = txt.strip()
    bg = C_ORANGE if 'Pending' in t else \
         C_GREEN  if 'Pass' in t else \
         C_RED    if 'Fail' in t else C_MGRAY
    sty = S('sb', fontSize=7, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=9)
    cell = Table([[Paragraph(t, sty)]], colWidths=[1.7*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), bg),
        ('TOPPADDING',(0,0),(-1,-1),2),('BOTTOMPADDING',(0,0),(-1,-1),2),
        ('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

# ── Table builder ─────────────────────────────────────────
def build_table(headers, rows, col_widths=None):
    n = len(headers)
    if col_widths is None:
        col_widths = [USABLE/n]*n

    pri_cols    = [i for i,h in enumerate(headers) if 'Priority' in h]
    stat_cols   = [i for i,h in enumerate(headers) if 'Status' in h]
    id_cols     = [i for i,h in enumerate(headers) if h.strip() in ('ID','#','Step','Action')]
    center_cols = set(pri_cols + stat_cols + id_cols)

    thr = [Paragraph(h, sTH) for h in headers]
    trows = [thr]
    for ri, row in enumerate(rows):
        cells = []
        for ci, cell in enumerate(row):
            v = str(cell)
            if ci in pri_cols:
                cells.append(req_badge(v))
            elif ci in stat_cols:
                cells.append(status_badge(v))
            elif ci in id_cols:
                cells.append(Paragraph(f'<b>{inl(v)}</b>', sTDc))
            elif v.startswith('/') or (v.startswith('`') and v.endswith('`')):
                cells.append(Paragraph(v.strip('`'), sTDk))
            else:
                cells.append(Paragraph(inl(v), sTD))
        trows.append(cells)

    t = Table(trows, colWidths=col_widths, repeatRows=1)
    t.setStyle(TableStyle([
        ('BACKGROUND',    (0,0),(-1,0),  C_HEADER_BG),
        ('VALIGN',        (0,0),(-1,-1), 'MIDDLE'),
        ('GRID',          (0,0),(-1,-1), 0.35, C_BORDER),
        ('ROWBACKGROUNDS',(0,1),(-1,-1), [C_ROW_A, C_ROW_B]),
        ('TOPPADDING',    (0,0),(-1,-1), 3),
        ('BOTTOMPADDING', (0,0),(-1,-1), 3),
        ('LEFTPADDING',   (0,0),(-1,-1), 4),
        ('RIGHTPADDING',  (0,0),(-1,-1), 4),
    ]))
    return t

# ── Auto column widths ────────────────────────────────────
def auto_widths(headers):
    n = len(headers)
    hn = [h.lower() for h in headers]
    has_pri  = any('priority' in h for h in hn)
    has_stat = any('status'   in h for h in hn)
    has_id   = any(h.strip() in ('id','#','step') for h in hn)
    if n == 2:
        return [USABLE*0.28, USABLE*0.72]
    if n == 3:
        if has_pri:
            return [USABLE*0.12, USABLE*0.62, USABLE*0.26]
        return [USABLE*0.22, USABLE*0.44, USABLE*0.34]
    if n == 4:
        if has_pri:
            return [USABLE*0.10, USABLE*0.48, USABLE*0.16, USABLE*0.26]
        if has_stat:
            return [USABLE*0.10, USABLE*0.25, USABLE*0.37, USABLE*0.28]
        return [USABLE/4]*4
    if n == 5:
        if has_stat:
            return [USABLE*0.09, USABLE*0.19, USABLE*0.35, USABLE*0.26, USABLE*0.11]
        return [USABLE/5]*5
    if n == 7:
        return [USABLE*0.15] + [USABLE*0.85/6]*6
    if n == 8:
        return [USABLE/8]*8
    return [USABLE/n]*n

# ── Markdown parser ───────────────────────────────────────
def parse_md(path):
    with open(path, encoding='utf-8') as f:
        lines = f.readlines()

    story = []
    i = 0
    in_code  = False
    code_buf = []
    in_tbl   = False
    tbl_rows = []

    def flush_tbl():
        nonlocal tbl_rows, in_tbl
        if not tbl_rows:
            in_tbl = False; return
        real = [r for r in tbl_rows
                if not all(c.strip().replace('-','').replace(':','') == '' for c in r)]
        if real:
            hdr  = real[0]
            data = real[1:]
            cw   = auto_widths(hdr)
            story.append(Spacer(1,3))
            story.append(build_table(hdr, data, cw))
            story.append(Spacer(1,5))
        tbl_rows.clear()
        in_tbl = False

    while i < len(lines):
        raw     = lines[i].rstrip('\n')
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
                        e = cl.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
                        story.append(Paragraph(e or '&nbsp;', sCode))
                    story.append(Spacer(1,3))
            i += 1; continue

        if in_code:
            code_buf.append(raw); i += 1; continue

        # table row
        if stripped.startswith('|'):
            cols = [c.strip() for c in stripped.strip('|').split('|')]
            tbl_rows.append(cols)
            in_tbl = True; i += 1; continue
        else:
            if in_tbl: flush_tbl()

        if stripped == '':
            story.append(Spacer(1,4)); i += 1; continue

        if stripped == '---':
            story.append(hr()); i += 1; continue

        # headings
        if stripped.startswith('#### '):
            story.append(KeepTogether([Spacer(1,2),
                Paragraph(inl(stripped[5:]), sH4)]))
            i += 1; continue
        if stripped.startswith('### '):
            story.append(KeepTogether([Spacer(1,3),
                Paragraph(inl(stripped[4:]), sH3)]))
            i += 1; continue
        if stripped.startswith('## '):
            story.append(KeepTogether([Spacer(1,6),
                Paragraph(inl(stripped[3:]), sH2), hr()]))
            i += 1; continue
        if stripped.startswith('# '):
            story.append(Spacer(1,8))
            story.append(h1_block(stripped[2:]))
            story.append(Spacer(1,6))
            i += 1; continue

        # numbered
        m = re.match(r'^(\d+)\.\s+(.*)', stripped)
        if m:
            story.append(Paragraph(
                f'<b>{m.group(1)}.</b>  {inl(m.group(2))}', sNum))
            i += 1; continue

        # checkbox
        if re.match(r'^-\s+\[.?\]', stripped):
            ch  = '&#x2713;' if '[x]' in stripped.lower() else '&#x2610;'
            txt = re.sub(r'^-\s+\[.?\]\s*','', stripped)
            story.append(Paragraph(f'{ch}  {inl(txt)}', sCB))
            i += 1; continue

        # bullet
        if stripped.startswith('- ') or stripped.startswith('* '):
            story.append(Paragraph(f'&#x2022;  {inl(stripped[2:])}', sBul))
            i += 1; continue

        txt = inl(stripped)
        if txt:
            story.append(Paragraph(txt, sBody))
        i += 1

    if in_tbl: flush_tbl()
    return story

# ── Cover page ────────────────────────────────────────────
def cover():
    story = []
    story.append(Spacer(1, 1.8*cm))

    # Title banner
    cover_tbl = Table([
        [Paragraph('BCN Eazy POS', S('ct', fontSize=30, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=36))],
        [Paragraph('Mobile Application', S('cs', fontSize=16, textColor=colors.white,
            fontName='Helvetica', alignment=TA_CENTER, leading=20))],
        [Paragraph('Feature Requirements Specification', S('cf', fontSize=11,
            textColor=colors.HexColor('#A5D6A7'), fontName='Helvetica-Bold',
            alignment=TA_CENTER, leading=14))],
        [Paragraph('UAT Checklist  |  Test Cases  |  Version 0.4.1', S('cg',
            fontSize=9, textColor=colors.HexColor('#C8E6C9'),
            fontName='Helvetica', alignment=TA_CENTER, leading=12))],
    ], colWidths=[USABLE])
    cover_tbl.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), C_GREEN_D),
        ('TOPPADDING',(0,0),(-1,-1), 12),
        ('BOTTOMPADDING',(0,0),(-1,-1),12),
    ]))
    story.append(cover_tbl)
    story.append(Spacer(1, 0.5*cm))

    story.append(Paragraph('Prepared 2026-06-04  |  Draft 1.0  |  Ready for Review',
        S('dt', fontSize=9, textColor=C_MGRAY, fontName='Helvetica', alignment=TA_CENTER)))
    story.append(Spacer(1, 0.3*cm))
    story.append(HRFlowable(width='50%', thickness=1.5, color=C_GOLD, hAlign='CENTER'))
    story.append(Spacer(1, 0.5*cm))

    # Info table
    info = [
        ['Project',     'BCN Eazy POS Mobile Application'],
        ['Package',     'frappe_mobile_item_app'],
        ['App Version', '0.4.1'],
        ['Platform',    'Android (Primary) / iOS (Supported)'],
        ['Backend',     'Frappe / ERPNext (Frappe Cloud)'],
        ['Language',    'English + Myanmar'],
        ['Modules',     '25 Modules, 8 Role Types, 7 Reports'],
        ['Status',      'Ready for UAT Review'],
    ]
    kw = S('ik', fontSize=9, fontName='Helvetica-Bold', textColor=C_GREEN_D)
    vw = S('iv', fontSize=9, fontName='Helvetica',      textColor=C_TEXT)
    info_t = Table(
        [[Paragraph(r[0],kw), Paragraph(r[1],vw)] for r in info],
        colWidths=[USABLE*0.22, USABLE*0.78]
    )
    info_t.setStyle(TableStyle([
        ('GRID',          (0,0),(-1,-1), 0.4, C_BORDER),
        ('BACKGROUND',    (0,0),(0,-1),  C_GREEN_L),
        ('ROWBACKGROUNDS',(0,0),(-1,-1), [colors.white, C_ROW_B]),
        ('TOPPADDING',    (0,0),(-1,-1), 5),
        ('BOTTOMPADDING', (0,0),(-1,-1), 5),
        ('LEFTPADDING',   (0,0),(-1,-1), 7),
    ]))
    story.append(info_t)
    story.append(Spacer(1, 0.6*cm))

    # Section badges (3 per row)
    sects = [
        ('1',  'Executive\nSummary',       C_GREEN_D),
        ('2',  'User Roles &\nPermissions', C_GREEN),
        ('3',  'Navigation\nStructure',     C_GREEN),
        ('4',  'Functional\nRequirements',  C_GREEN),
        ('5',  'Technical\nRequirements',   C_GOLD),
        ('6',  'UAT Entry\nCriteria',       C_GOLD),
        ('7',  'UAT Test\nCases',           C_ORANGE),
        ('8',  'UAT Exit\nCriteria',        C_ORANGE),
        ('9',  'Backlog &\nCommands',       C_MGRAY),
        ('10', 'Troubleshooting\n& Sign-Off',C_GREEN_D),
    ]
    ns = S('bn', fontSize=13, textColor=colors.white,
           fontName='Helvetica-Bold', alignment=TA_CENTER, leading=15)
    ls = S('bl', fontSize=7.5, textColor=colors.white,
           fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
    rows = []
    row  = []
    for idx,(num,lbl,col) in enumerate(sects):
        cell = Table([[Paragraph(num,ns)],[Paragraph(lbl,ls)]],
                     colWidths=[USABLE/3])
        cell.setStyle(TableStyle([
            ('BACKGROUND',(0,0),(-1,-1), col),
            ('TOPPADDING',(0,0),(-1,-1),8),
            ('BOTTOMPADDING',(0,0),(-1,-1),8),
            ('ALIGN',(0,0),(-1,-1),'CENTER'),
            ('VALIGN',(0,0),(-1,-1),'MIDDLE'),
        ]))
        row.append(cell)
        if len(row)==3 or idx==len(sects)-1:
            while len(row)<3: row.append(Spacer(1,1))
            rows.append(row[:])
            row.clear()

    bt = Table(rows, colWidths=[USABLE/3]*3)
    bt.setStyle(TableStyle([
        ('GRID',(0,0),(-1,-1),1,colors.white),
        ('TOPPADDING',(0,0),(-1,-1),0),
        ('BOTTOMPADDING',(0,0),(-1,-1),0),
        ('LEFTPADDING',(0,0),(-1,-1),0),
        ('RIGHTPADDING',(0,0),(-1,-1),0),
    ]))
    story.append(bt)
    story.append(Spacer(1, 0.5*cm))

    # Legend
    items = [
        (req_badge('Must Have'),   'Core — must be in this release'),
        (req_badge('Should Have'), 'Important — can slip to patch'),
        (status_badge('Pending'),  'UAT not yet executed'),
        (status_badge('Pass'),     'UAT passed'),
    ]
    lrow1 = [items[0][0], Paragraph(items[0][1], sBody),
              items[1][0], Paragraph(items[1][1], sBody)]
    lrow2 = [items[2][0], Paragraph(items[2][1], sBody),
              items[3][0], Paragraph(items[3][1], sBody)]
    leg = Table([lrow1, lrow2],
        colWidths=[2.2*cm, USABLE/2-2.2*cm, 2.2*cm, USABLE/2-2.2*cm])
    leg.setStyle(TableStyle([
        ('VALIGN',(0,0),(-1,-1),'MIDDLE'),
        ('TOPPADDING',(0,0),(-1,-1),3),
        ('BOTTOMPADDING',(0,0),(-1,-1),3),
        ('LEFTPADDING',(0,0),(-1,-1),4),
    ]))
    story.append(leg)
    story.append(PageBreak())
    return story

# ── Main ──────────────────────────────────────────────────
def main():
    print('Building FRS PDF...')
    doc  = make_doc()
    body = cover() + parse_md(MD_FILE)
    doc.build(body, onFirstPage=on_page, onLaterPages=on_page)
    size = os.path.getsize(OUTPUT)/1024
    print(f'Done: {OUTPUT}  ({size:.1f} KB)')

if __name__ == '__main__':
    main()
