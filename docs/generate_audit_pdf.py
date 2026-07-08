# -*- coding: utf-8 -*-
import os, re
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import cm
from reportlab.lib import colors
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle,
    HRFlowable, PageBreak, KeepTogether
)
from reportlab.lib.enums import TA_LEFT, TA_CENTER, TA_RIGHT

# ── Colors ────────────────────────────────────────────────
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
C_PURPLE     = colors.HexColor('#6A1B9A')
C_PURPLE_L   = colors.HexColor('#F3E5F5')
C_TEAL       = colors.HexColor('#00695C')
C_TEAL_L     = colors.HexColor('#E0F2F1')
C_HEADER_BG  = colors.HexColor('#1E6B2E')
C_HEADER_FG  = colors.white
C_ROW_A      = colors.white
C_ROW_B      = colors.HexColor('#F1F8F2')
C_BORDER     = colors.HexColor('#C8E6C9')
C_LGRAY      = colors.HexColor('#F5F5F5')
C_MGRAY      = colors.HexColor('#757575')
C_DGRAY      = colors.HexColor('#424242')
C_TEXT       = colors.HexColor('#212121')
C_CODE_BG    = colors.HexColor('#F0F4F0')
C_CODE_FG    = colors.HexColor('#1B5E20')

PAGE_W, PAGE_H = A4
MARGIN = 1.8 * cm
USABLE = PAGE_W - 2 * MARGIN

OUTPUT  = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\BCN_EazyPOS_Audit_Report.pdf'
MD_FILE = r'c:\Users\Admin\OneDrive\Desktop\Project\mobile pos\docs\audit_report.md'

# ── Doc setup ─────────────────────────────────────────────
def make_doc():
    return SimpleDocTemplate(
        OUTPUT, pagesize=A4,
        leftMargin=MARGIN, rightMargin=MARGIN,
        topMargin=2.8*cm, bottomMargin=2.2*cm,
        title='BCN Eazy POS — Code Audit Report',
        author='BCN Technical Team',
        subject='Code Quality, Security, Performance, Architecture, Test Coverage',
    )

# ── Page header/footer ────────────────────────────────────
def on_page(canvas, doc):
    canvas.saveState()
    w, h = A4
    # top bar
    canvas.setFillColor(C_GREEN_D)
    canvas.rect(0, h-1.7*cm, w, 1.7*cm, fill=1, stroke=0)
    # accent stripe
    canvas.setFillColor(C_GOLD)
    canvas.rect(0, h-1.75*cm, w, 0.08*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica-Bold', 9)
    canvas.drawString(MARGIN, h-1.05*cm, 'BCN Eazy POS v0.4.1 — Code Audit Report')
    canvas.setFont('Helvetica', 8)
    canvas.drawRightString(w-MARGIN, h-1.05*cm, 'Code Quality | Security | Performance | Architecture | Tests')
    # bottom bar
    canvas.setFillColor(C_GREEN_D)
    canvas.rect(0, 0, w, 0.9*cm, fill=1, stroke=0)
    canvas.setFillColor(colors.white)
    canvas.setFont('Helvetica', 7.5)
    canvas.drawString(MARGIN, 0.32*cm, 'BCN Technical Audit  |  2026-06-04  |  CONFIDENTIAL')
    canvas.drawRightString(w-MARGIN, 0.32*cm, f'Page {doc.page}')
    canvas.restoreState()

# ── Styles ────────────────────────────────────────────────
def S(name, **kw):
    b = getSampleStyleSheet()['Normal']
    return ParagraphStyle(name, parent=b, **kw)

sH1   = S('H1', fontSize=13, textColor=colors.white,
           fontName='Helvetica-Bold', leading=17)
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

# ── Inline formatting ─────────────────────────────────────
def inl(txt):
    txt = txt.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
    txt = re.sub(r'\*\*\*(.+?)\*\*\*', r'<b><i>\1</i></b>', txt)
    txt = re.sub(r'\*\*(.+?)\*\*',     r'<b>\1</b>', txt)
    txt = re.sub(r'\*(.+?)\*',         r'<i>\1</i>', txt)
    txt = re.sub(r'`([^`]+)`',
        r'<font name="Courier" color="#1B5E20" backColor="#F0F4F0"> \1 </font>', txt)
    return txt

# ── Severity badge ────────────────────────────────────────
def sev_badge(txt):
    t = txt.strip()
    if 'Critical' in t:
        bg, fg = C_RED,    colors.white
    elif 'High' in t:
        bg, fg = C_ORANGE, colors.white
    elif 'Medium' in t:
        bg, fg = C_BLUE,   colors.white
    elif 'Low' in t:
        bg, fg = C_MGRAY,  colors.white
    elif 'Good' in t or 'Excellent' in t:
        bg, fg = C_GREEN,  colors.white
    else:
        bg, fg = C_LGRAY, C_TEXT
    sty = S('sv', fontSize=7, textColor=fg,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=9)
    cell = Table([[Paragraph(t, sty)]], colWidths=[2.0*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1),bg),
        ('TOPPADDING',(0,0),(-1,-1),2),('BOTTOMPADDING',(0,0),(-1,-1),2),
        ('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

def score_badge(txt):
    t = txt.strip()
    try:
        val = float(re.search(r'(\d+\.?\d*)', t).group(1))
    except:
        val = 5.0
    bg = C_GREEN if val >= 7.5 else C_ORANGE if val >= 5.5 else C_RED
    sty = S('sc', fontSize=8, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
    cell = Table([[Paragraph(t, sty)]], colWidths=[2.0*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1),bg),
        ('TOPPADDING',(0,0),(-1,-1),3),('BOTTOMPADDING',(0,0),(-1,-1),3),
        ('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

def grade_badge(txt):
    t = txt.strip()
    bg = C_GREEN if t in ('A','A-','A+','B+') else \
         C_ORANGE if t in ('B','B-','C+') else C_RED
    sty = S('gr', fontSize=9, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=11)
    cell = Table([[Paragraph(t, sty)]], colWidths=[1.5*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1),bg),
        ('TOPPADDING',(0,0),(-1,-1),3),('BOTTOMPADDING',(0,0),(-1,-1),3),
        ('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

def priority_badge(txt):
    t = txt.strip()
    if t == '1' or t == '2' or t == '3' or t == '4' or t == '5':
        n = int(t)
        bg = C_RED if n <= 2 else C_ORANGE if n <= 5 else C_BLUE
    else:
        bg = C_MGRAY
    sty = S('pr', fontSize=8, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
    cell = Table([[Paragraph(t, sty)]], colWidths=[1.2*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1),bg),
        ('TOPPADDING',(0,0),(-1,-1),2),('BOTTOMPADDING',(0,0),(-1,-1),2),
        ('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

def bool_badge(txt):
    t = txt.strip()
    if t in ('Yes','yes','TRUE','True','true'):
        bg, label = C_GREEN, 'Yes'
    elif t in ('No','no','FALSE','False','false'):
        bg, label = C_RED, 'No'
    elif t.startswith('--'):
        bg, label = C_MGRAY, 'N/A'
    else:
        return Paragraph(inl(t), sTD)
    sty = S('bl', fontSize=7, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=9)
    cell = Table([[Paragraph(label, sty)]], colWidths=[1.5*cm])
    cell.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1),bg),
        ('TOPPADDING',(0,0),(-1,-1),2),('BOTTOMPADDING',(0,0),(-1,-1),2),
        ('LEFTPADDING',(0,0),(-1,-1),3),('RIGHTPADDING',(0,0),(-1,-1),3),
    ]))
    return cell

# ── H1 banner ─────────────────────────────────────────────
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
    return HRFlowable(width='100%', thickness=t, color=c, spaceAfter=4, spaceBefore=2)

# ── Smart column widths ────────────────────────────────────
def auto_cw(headers):
    n = len(headers)
    hn = [h.lower() for h in headers]
    has_sev   = any(x in h for h in hn for x in ['severity','sev','grade','score'])
    has_pri   = any('priority' in h for h in hn)
    has_file  = any('file' in h for h in hn)
    has_imp   = any('impact' in h for h in hn)
    has_step  = any(h.strip() in ('step','#','id') for h in hn)
    has_impl  = any('impl' in h for h in hn)

    if n == 2:
        if has_sev:
            return [USABLE*0.3, USABLE*0.7]
        return [USABLE*0.28, USABLE*0.72]
    if n == 3:
        if has_sev or has_pri:
            return [USABLE*0.38, USABLE*0.38, USABLE*0.24]
        if has_file:
            return [USABLE*0.35, USABLE*0.35, USABLE*0.30]
        return [USABLE*0.22, USABLE*0.44, USABLE*0.34]
    if n == 4:
        if has_sev and has_file:
            return [USABLE*0.12, USABLE*0.40, USABLE*0.24, USABLE*0.24]
        if has_pri:
            return [USABLE*0.10, USABLE*0.38, USABLE*0.28, USABLE*0.24]
        if has_impl:
            return [USABLE*0.08, USABLE*0.30, USABLE*0.22, USABLE*0.40]
        return [USABLE*0.18, USABLE*0.27, USABLE*0.27, USABLE*0.28]
    if n == 5:
        if has_sev:
            return [USABLE*0.10, USABLE*0.28, USABLE*0.22, USABLE*0.22, USABLE*0.18]
        return [USABLE*0.10, USABLE*0.22, USABLE*0.28, USABLE*0.22, USABLE*0.18]
    if n == 6:
        return [USABLE*0.08, USABLE*0.18, USABLE*0.22, USABLE*0.18, USABLE*0.18, USABLE*0.16]
    if n == 7:
        return [USABLE*0.14] + [USABLE*0.86/6]*6
    return [USABLE/n]*n

# ── Detect cell type ──────────────────────────────────────
def smart_cell(header, val, col_idx):
    h = header.lower()
    v = val.strip()

    if any(x in h for x in ['severity','sev']):
        return sev_badge(v)
    if 'grade' in h:
        return grade_badge(v)
    if 'score' in h:
        return score_badge(v)
    if h.strip() in ('priority','#') and re.match(r'^\d+$', v):
        return priority_badge(v)
    if 'implemented' in h or h in ('yes/no','status') and v in ('Yes','No','--'):
        return bool_badge(v)
    if h.strip() in ('id','step','#') and col_idx == 0:
        return Paragraph(f'<b>{inl(v)}</b>', sTDc)
    if v.startswith('/') or (v.startswith('`') and v.endswith('`')):
        return Paragraph(v.strip('`'), sTDk)
    return Paragraph(inl(v), sTD)

# ── Table builder ─────────────────────────────────────────
def build_table(headers, rows, col_widths=None):
    n = len(headers)
    if col_widths is None:
        col_widths = auto_cw(headers)

    thr = [Paragraph(h, sTH) for h in headers]
    trows = [thr]
    for row in rows:
        cells = [smart_cell(headers[ci], str(cell), ci)
                 for ci, cell in enumerate(row)]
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
            story.append(Spacer(1,3))
            story.append(build_table(hdr, data))
            story.append(Spacer(1,5))
        tbl_rows.clear()
        in_tbl = False

    while i < len(lines):
        raw      = lines[i].rstrip('\n')
        stripped = raw.strip()

        # code fence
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

        # table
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

        if stripped.startswith('#### '):
            story.append(KeepTogether([Spacer(1,2),
                Paragraph(inl(stripped[5:]), sH4)])); i+=1; continue
        if stripped.startswith('### '):
            story.append(KeepTogether([Spacer(1,3),
                Paragraph(inl(stripped[4:]), sH3)])); i+=1; continue
        if stripped.startswith('## '):
            story.append(KeepTogether([Spacer(1,6),
                Paragraph(inl(stripped[3:]), sH2), hr()])); i+=1; continue
        if stripped.startswith('# '):
            story.append(Spacer(1,8))
            story.append(h1_block(stripped[2:]))
            story.append(Spacer(1,6)); i+=1; continue

        m = re.match(r'^(\d+)\.\s+(.*)', stripped)
        if m:
            story.append(Paragraph(f'<b>{m.group(1)}.</b>  {inl(m.group(2))}', sNum))
            i+=1; continue

        if re.match(r'^-\s+\[.?\]', stripped):
            ch  = '&#x2713;' if '[x]' in stripped.lower() else '&#x2610;'
            txt = re.sub(r'^-\s+\[.?\]\s*','', stripped)
            story.append(Paragraph(f'{ch}  {inl(txt)}', sCB)); i+=1; continue

        if stripped.startswith('- ') or stripped.startswith('* '):
            story.append(Paragraph(f'&#x2022;  {inl(stripped[2:])}', sBul))
            i+=1; continue

        txt = inl(stripped)
        if txt:
            story.append(Paragraph(txt, sBody))
        i += 1

    if in_tbl: flush_tbl()
    return story

# ── Gauge widget ──────────────────────────────────────────
def score_gauge(label, score, max_score=10):
    pct = score / max_score
    fg  = C_GREEN if pct >= 0.75 else C_ORANGE if pct >= 0.55 else C_RED
    grade = 'A' if pct>=0.9 else 'B+' if pct>=0.8 else 'B' if pct>=0.75 else \
            'B-' if pct>=0.7 else 'C+' if pct>=0.65 else 'C' if pct>=0.55 else 'D'

    lbl_s = S('gl', fontSize=8, textColor=C_TEXT,
               fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)
    sc_s  = S('gs', fontSize=14, textColor=fg,
               fontName='Helvetica-Bold', alignment=TA_CENTER, leading=16)
    gr_s  = S('gg', fontSize=8, textColor=fg,
               fontName='Helvetica-Bold', alignment=TA_CENTER, leading=10)

    bar_w = USABLE / 8 * 0.85
    fill_w = bar_w * pct

    bar_outer = Table([['']], colWidths=[bar_w], rowHeights=[0.35*cm])
    bar_outer.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), C_LGRAY),
        ('BOX',(0,0),(-1,-1),0.5,C_BORDER),
        ('TOPPADDING',(0,0),(-1,-1),0),('BOTTOMPADDING',(0,0),(-1,-1),0),
        ('LEFTPADDING',(0,0),(-1,-1),0),('RIGHTPADDING',(0,0),(-1,-1),0),
    ]))

    bar_fill = Table([['']], colWidths=[fill_w], rowHeights=[0.35*cm])
    bar_fill.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), fg),
        ('TOPPADDING',(0,0),(-1,-1),0),('BOTTOMPADDING',(0,0),(-1,-1),0),
        ('LEFTPADDING',(0,0),(-1,-1),0),('RIGHTPADDING',(0,0),(-1,-1),0),
    ]))

    # Use background overlay trick
    bar_tbl = Table(
        [[Paragraph('', S('e',fontSize=1)),
          Paragraph('', S('e',fontSize=1))]],
        colWidths=[fill_w, bar_w - fill_w],
        rowHeights=[0.3*cm]
    )
    bar_tbl.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(0,0), fg),
        ('BACKGROUND',(1,0),(1,0), C_LGRAY),
        ('BOX',(0,0),(-1,-1),0.4, C_BORDER),
        ('TOPPADDING',(0,0),(-1,-1),0),('BOTTOMPADDING',(0,0),(-1,-1),0),
        ('LEFTPADDING',(0,0),(-1,-1),0),('RIGHTPADDING',(0,0),(-1,-1),0),
    ]))

    cell = Table([
        [Paragraph(label, lbl_s)],
        [Paragraph(f'{score}/10', sc_s)],
        [bar_tbl],
        [Paragraph(grade, gr_s)],
    ], colWidths=[USABLE/8 * 0.9])
    cell.setStyle(TableStyle([
        ('ALIGN',(0,0),(-1,-1),'CENTER'),
        ('VALIGN',(0,0),(-1,-1),'MIDDLE'),
        ('TOPPADDING',(0,0),(-1,-1),3),
        ('BOTTOMPADDING',(0,0),(-1,-1),3),
        ('BOX',(0,0),(-1,-1),0.5, C_BORDER),
        ('BACKGROUND',(0,0),(-1,-1), C_GREEN_L),
    ]))
    return cell

# ── Cover page ────────────────────────────────────────────
def cover():
    story = []
    story.append(Spacer(1, 1.6*cm))

    # Title banner
    title_t = Table([
        [Paragraph('BCN Eazy POS', S('ct', fontSize=30, textColor=colors.white,
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=36))],
        [Paragraph('Code Audit Report', S('cs', fontSize=16,
            textColor=colors.HexColor('#A5D6A7'),
            fontName='Helvetica-Bold', alignment=TA_CENTER, leading=20))],
        [Paragraph('Code Quality  |  Security  |  Performance  |  Architecture  |  Test Coverage',
            S('ct2', fontSize=9, textColor=colors.HexColor('#C8E6C9'),
            fontName='Helvetica', alignment=TA_CENTER, leading=12))],
    ], colWidths=[USABLE])
    title_t.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), C_GREEN_D),
        ('TOPPADDING',(0,0),(-1,-1),12),
        ('BOTTOMPADDING',(0,0),(-1,-1),12),
    ]))
    story.append(title_t)
    story.append(Spacer(1,0.4*cm))

    story.append(Paragraph('Audit Date: 2026-06-04  |  App Version: 0.4.1  |  Status: Ready for Review',
        S('dt', fontSize=9, textColor=C_MGRAY, fontName='Helvetica', alignment=TA_CENTER)))
    story.append(Spacer(1,0.25*cm))
    story.append(HRFlowable(width='50%', thickness=1.5, color=C_GOLD, hAlign='CENTER'))
    story.append(Spacer(1,0.4*cm))

    # Score gauges row
    gauges_data = [
        ('Code\nQuality',   6.5),
        ('Architecture', 7.5),
        ('Security',     5.5),
        ('Performance',  6.0),
        ('Tests',        5.0),
        ('Structure',    8.0),
        ('Docs',         8.5),
        ('CI/CD',        7.0),
    ]
    gauge_cells = [score_gauge(l, s) for l, s in gauges_data]
    gauges_tbl = Table([gauge_cells], colWidths=[USABLE/8]*8)
    gauges_tbl.setStyle(TableStyle([
        ('ALIGN',(0,0),(-1,-1),'CENTER'),
        ('VALIGN',(0,0),(-1,-1),'MIDDLE'),
        ('LEFTPADDING',(0,0),(-1,-1),2),
        ('RIGHTPADDING',(0,0),(-1,-1),2),
    ]))
    story.append(gauges_tbl)
    story.append(Spacer(1,0.4*cm))

    # Overall score highlight
    ov_s = S('ov', fontSize=13, textColor=colors.white,
              fontName='Helvetica-Bold', alignment=TA_CENTER, leading=16)
    ov_t = Table([[Paragraph('Overall Score:  6.8 / 10  —  Grade: B-  |  Production-ready with known gaps', ov_s)]],
                 colWidths=[USABLE])
    ov_t.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), C_ORANGE),
        ('TOPPADDING',(0,0),(-1,-1),8),
        ('BOTTOMPADDING',(0,0),(-1,-1),8),
    ]))
    story.append(ov_t)
    story.append(Spacer(1,0.4*cm))

    # Info table
    info = [
        ['Project',       'BCN Eazy POS Mobile Application'],
        ['Version',       '0.4.1'],
        ['Total Files',   '341 Dart files  (~123,923 lines)'],
        ['Features',      '25 modules, 8 role types, 7 reports'],
        ['Test Files',    '71 test files (20.8% test-to-source ratio)'],
        ['Dependencies',  '32 production + 10 dev (18 outdated)'],
        ['Audit Scope',   'Code Quality, Security, Performance, Architecture, Tests, CI/CD'],
    ]
    kw = S('ik', fontSize=9, fontName='Helvetica-Bold', textColor=C_GREEN_D)
    vw = S('iv', fontSize=9, fontName='Helvetica',      textColor=C_TEXT)
    info_t = Table(
        [[Paragraph(r[0],kw), Paragraph(r[1],vw)] for r in info],
        colWidths=[USABLE*0.22, USABLE*0.78]
    )
    info_t.setStyle(TableStyle([
        ('GRID',          (0,0),(-1,-1),0.4,C_BORDER),
        ('BACKGROUND',    (0,0),(0,-1), C_GREEN_L),
        ('ROWBACKGROUNDS',(0,0),(-1,-1),[colors.white, C_ROW_B]),
        ('TOPPADDING',    (0,0),(-1,-1),5),
        ('BOTTOMPADDING', (0,0),(-1,-1),5),
        ('LEFTPADDING',   (0,0),(-1,-1),7),
    ]))
    story.append(info_t)
    story.append(Spacer(1,0.4*cm))

    # Section badges
    sects = [
        ('1',  'Project\nStatistics',      C_GREEN_D),
        ('2',  'Folder\nStructure',        C_GREEN),
        ('3',  'Code\nQuality',            C_GREEN),
        ('4',  'Security\nAudit',          C_RED),
        ('5',  'Performance\nAudit',       C_ORANGE),
        ('6',  'Architecture\nAudit',      C_BLUE),
        ('7',  'Test\nCoverage',           C_PURPLE),
        ('8',  'CI/CD\nPipeline',          C_TEAL),
        ('9',  'Documentation',            C_GREEN_D),
        ('10', 'Priority\nFix Roadmap',    C_RED),
        ('11', 'Final\nScorecard',         C_GOLD),
        ('12', 'Sign-Off',                 C_MGRAY),
    ]
    ns = S('bn', fontSize=12, textColor=colors.white,
           fontName='Helvetica-Bold', alignment=TA_CENTER, leading=14)
    ls = S('bl', fontSize=7,  textColor=colors.white,
           fontName='Helvetica-Bold', alignment=TA_CENTER, leading=9)
    badge_rows = []
    row = []
    for idx,(num,lbl,col) in enumerate(sects):
        cell = Table([[Paragraph(num,ns)],[Paragraph(lbl,ls)]],
                     colWidths=[USABLE/4])
        cell.setStyle(TableStyle([
            ('BACKGROUND',(0,0),(-1,-1),col),
            ('TOPPADDING',(0,0),(-1,-1),6),
            ('BOTTOMPADDING',(0,0),(-1,-1),6),
            ('ALIGN',(0,0),(-1,-1),'CENTER'),
            ('VALIGN',(0,0),(-1,-1),'MIDDLE'),
        ]))
        row.append(cell)
        if len(row)==4 or idx==len(sects)-1:
            while len(row)<4: row.append(Spacer(1,1))
            badge_rows.append(row[:])
            row.clear()
    bt = Table(badge_rows, colWidths=[USABLE/4]*4)
    bt.setStyle(TableStyle([
        ('GRID',(0,0),(-1,-1),1,colors.white),
        ('TOPPADDING',(0,0),(-1,-1),0),
        ('BOTTOMPADDING',(0,0),(-1,-1),0),
        ('LEFTPADDING',(0,0),(-1,-1),0),
        ('RIGHTPADDING',(0,0),(-1,-1),0),
    ]))
    story.append(bt)

    # Severity legend
    story.append(Spacer(1,0.4*cm))
    leg_items = [
        (sev_badge('Critical'), 'Immediate fix required — data loss / security breach'),
        (sev_badge('High'),     'Fix within 1 week — significant impact'),
        (sev_badge('Medium'),   'Fix within 1 month — moderate impact'),
        (sev_badge('Low'),      'Fix when time allows — minor impact'),
    ]
    leg_row1 = [leg_items[0][0], Paragraph(leg_items[0][1], sBody),
                leg_items[1][0], Paragraph(leg_items[1][1], sBody)]
    leg_row2 = [leg_items[2][0], Paragraph(leg_items[2][1], sBody),
                leg_items[3][0], Paragraph(leg_items[3][1], sBody)]
    leg = Table([leg_row1, leg_row2],
        colWidths=[2.1*cm, USABLE/2-2.1*cm, 2.1*cm, USABLE/2-2.1*cm])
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
    print('Building Audit PDF...')
    doc  = make_doc()
    body = cover() + parse_md(MD_FILE)
    doc.build(body, onFirstPage=on_page, onLaterPages=on_page)
    size = os.path.getsize(OUTPUT)/1024
    print(f'Done: {OUTPUT}  ({size:.1f} KB)')

if __name__ == '__main__':
    main()
