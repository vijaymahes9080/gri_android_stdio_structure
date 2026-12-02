import os
from PIL import Image
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE

OUT_PPTX = r"d:\current project\gri\document\GRI_APP_Presentation.pptx"
SHOT_DIR = r"d:\current project\gri\document\screenshot_for_document"
DIAG_DIR = r"d:\current project\gri\document\diagrams"

# Light-theme Editorial Palette
WHITE = RGBColor(255, 255, 255)
PAPER = RGBColor(250, 250, 248)         # #FAFAF8 subtle warm paper
SURFACE_SOFT = RGBColor(244, 247, 245)  # #F4F7F5 soft sage tint
BEZEL_SILVER = RGBColor(226, 232, 240)  # #E2E8F0 light phone bezel
BEZEL_EDGE = RGBColor(148, 163, 184)    # #94A3B8

FOREST = RGBColor(27, 94, 32)           # #1B5E20
OCHRE = RGBColor(180, 83, 9)            # #B45309
CRIMSON = RGBColor(185, 28, 28)         # #B91C1C
INK_DARK = RGBColor(17, 24, 39)         # #111827
INK_BODY = RGBColor(55, 65, 81)         # #374151
INK_MUTED = RGBColor(107, 114, 128)     # #6B7280
RULE_GRAY = RGBColor(209, 213, 219)     # #D1D5DB

FONT = "Calibri"


def set_bg(slide, color=WHITE):
    bg = slide.background
    fill = bg.fill
    fill.solid()
    fill.fore_color.rgb = color


def rect(slide, x, y, w, h, fill=WHITE, border=None, bw=0.75, rounded=False, radius=0.05):
    shape_type = MSO_SHAPE.ROUNDED_RECTANGLE if rounded else MSO_SHAPE.RECTANGLE
    s = slide.shapes.add_shape(shape_type, Inches(x), Inches(y), Inches(w), Inches(h))
    if rounded:
        s.adjustments[0] = radius
    s.shadow.inherit = False
    if fill is not None:
        s.fill.solid()
        s.fill.fore_color.rgb = fill
    else:
        s.fill.background()
    if border is not None:
        s.line.color.rgb = border
        s.line.width = Pt(bw)
    else:
        s.line.fill.background()
    return s


def add_text(slide, x, y, w, h, text, size=12, bold=False, italic=False,
             color=INK_BODY, align=PP_ALIGN.LEFT, valign=MSO_ANCHOR.TOP, ls=1.18):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.vertical_anchor = valign
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.02)
    tf.margin_bottom = Inches(0.02)
    p = tf.paragraphs[0]
    p.alignment = align
    p.line_spacing = ls
    r = p.add_run()
    r.text = text
    r.font.name = FONT
    r.font.size = Pt(size)
    r.font.bold = bold
    r.font.italic = italic
    r.font.color.rgb = color
    return tb


def add_numbered_list(slide, x, y, w, items, gap=0.14, size=11.5):
    """Editorial numbered list (01, 02, 03...) with thin dividers — no heavy cards."""
    cur_y = y
    item_h = (5.0 - gap * (len(items) - 1)) / max(len(items), 1)
    item_h = min(item_h, 1.12)
    for idx, (num, title, desc) in enumerate(items):
        add_text(slide, x, cur_y, 0.55, 0.42, num, size=16, bold=True, color=FOREST)
        add_text(slide, x + 0.58, cur_y, w - 0.58, 0.28, title, size=size + 0.5, bold=True, color=INK_DARK)
        add_text(slide, x + 0.58, cur_y + 0.26, w - 0.58, item_h - 0.28, desc, size=size - 0.5, color=INK_BODY, ls=1.15)
        if idx < len(items) - 1:
            rect(slide, x, cur_y + item_h + gap * 0.35, w, 0.01, fill=RULE_GRAY)
        cur_y += item_h + gap


def add_pic_fit(slide, img_path, x, y, max_w, max_h):
    with Image.open(img_path) as im:
        iw, ih = im.size
    ratio = min(max_w / iw, max_h / ih)
    w = iw * ratio
    h = ih * ratio
    px = x + (max_w - w) / 2
    py = y + (max_h - h) / 2
    return slide.shapes.add_picture(img_path, Inches(px), Inches(py), width=Inches(w), height=Inches(h))


def add_phone_mockup(slide, img_path, x, y, w, h):
    """Minimalist light-silver smartphone frame with camera pill and home bar."""
    # Outer bezel
    rect(slide, x, y, w, h, fill=BEZEL_SILVER, border=BEZEL_EDGE, bw=1.0, rounded=True, radius=0.08)
    # Inner screen
    pad_x = w * 0.045
    pad_top = h * 0.045
    pad_bot = h * 0.04
    sx, sy = x + pad_x, y + pad_top
    sw, sh = w - 2 * pad_x, h - pad_top - pad_bot
    rect(slide, sx, sy, sw, sh, fill=WHITE, border=RULE_GRAY, bw=0.5, rounded=True, radius=0.04)
    # Top speaker/camera pill
    pw = w * 0.24
    rect(slide, x + (w - pw) / 2, y + pad_top * 0.38, pw, 0.055, fill=BEZEL_EDGE, rounded=True, radius=0.5)
    # Screenshot
    add_pic_fit(slide, img_path, sx + 0.03, sy + 0.03, sw - 0.06, sh - 0.06)
    # Bottom home indicator
    hw = w * 0.32
    rect(slide, x + (w - hw) / 2, y + h - pad_bot * 0.55, hw, 0.04, fill=BEZEL_EDGE, rounded=True, radius=0.5)


def add_header_footer(slide, eyebrow, title, subtitle, slide_num, total=15):
    set_bg(slide, WHITE)
    # Thin top edge accent
    rect(slide, 0, 0, 13.333, 0.05, fill=FOREST)
    # Left vertical accent bar beside title
    rect(slide, 0.65, 0.42, 0.06, 0.72, fill=FOREST)
    add_text(slide, 0.85, 0.40, 11.5, 0.44, title, size=24, bold=True, color=INK_DARK)
    add_text(slide, 0.85, 0.86, 11.5, 0.28, subtitle, size=11.5, color=INK_MUTED)
    rect(slide, 0.65, 1.28, 12.03, 0.012, fill=RULE_GRAY)

    # Minimal slide number only (no footer text or divider)
    add_text(slide, 11.4, 7.12, 1.28, 0.25, f"{slide_num:02d} / {total}",
             size=9.5, bold=True, color=FOREST, align=PP_ALIGN.RIGHT)


def add_clean_table(slide, x, y, w, h, headers, rows, col_widths, font_size=9.8):
    shape = slide.shapes.add_table(1 + len(rows), len(headers), Inches(x), Inches(y), Inches(w), Inches(h))
    tbl = shape.table
    for j, cw in enumerate(col_widths):
        tbl.columns[j].width = Inches(cw)
    for j, h_txt in enumerate(headers):
        cell = tbl.cell(0, j)
        cell.fill.solid()
        cell.fill.fore_color.rgb = SURFACE_SOFT
        cell.vertical_anchor = MSO_ANCHOR.MIDDLE
        p = cell.text_frame.paragraphs[0]
        r = p.add_run()
        r.text = h_txt
        r.font.name = FONT
        r.font.size = Pt(font_size)
        r.font.bold = True
        r.font.color.rgb = FOREST
    for i, r_data in enumerate(rows):
        bg = PAPER if i % 2 == 1 else WHITE
        for j, val in enumerate(r_data):
            cell = tbl.cell(i + 1, j)
            cell.fill.solid()
            cell.fill.fore_color.rgb = bg
            cell.vertical_anchor = MSO_ANCHOR.MIDDLE
            p = cell.text_frame.paragraphs[0]
            r = p.add_run()
            r.text = val
            r.font.name = FONT
            r.font.size = Pt(font_size)
            r.font.bold = (j == 0)
            r.font.color.rgb = INK_DARK if j == 0 else INK_BODY
    return shape


def main():
    prs = Presentation()
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)
    blank = prs.slide_layouts[6]

    # =========================================================
    # SLIDE 1: FRONT PAGE (Editorial Split + Hero Phone Mockup)
    # =========================================================
    s1 = prs.slides.add_slide(blank)
    set_bg(s1, WHITE)
    rect(s1, 0, 0, 13.333, 0.08, fill=FOREST)
    rect(s1, 8.75, 0.08, 4.583, 7.42, fill=SURFACE_SOFT)

    # Left editorial block
    add_pic_fit(s1, os.path.join(SHOT_DIR, "00_app_logo.png"), 0.75, 0.55, 0.95, 0.95)
    add_text(s1, 1.85, 0.65, 6.5, 0.28, "MINI PROJECT PRESENTATION  •  DECEMBER 2026",
             size=10.5, bold=True, color=OCHRE)
    add_text(s1, 1.85, 0.93, 6.5, 0.50, "THE GANDHIGRAM RURAL INSTITUTE\n(Deemed to be University)  •  NAAC 'A++' Accredited",
             size=11, bold=True, color=INK_MUTED, ls=1.15)

    add_text(s1, 0.75, 1.95, 7.6, 1.55,
             "GRI Official Mobile\nApplication Portal",
             size=38, bold=True, color=INK_DARK, ls=1.08)
    add_text(s1, 0.75, 3.60, 7.5, 0.65,
             "An Offline-First, Role-Aware Android Campus Ecosystem built with Flutter, Supabase PostgreSQL 16, On-Device AI & Telegram Integration",
             size=13.5, color=FOREST, ls=1.22)

    rect(s1, 0.75, 4.45, 7.4, 0.015, fill=FOREST)

    add_text(s1, 0.75, 4.70, 3.6, 1.35,
             "PRESENTED BY\nVijay Pradhap S\nReg. No: 25322020\nMaster of Computer Applications (M.C.A.)",
             size=11.5, color=INK_DARK, ls=1.25)
    add_text(s1, 4.55, 4.70, 3.8, 1.35,
             "PROJECT GUIDANCE\nGuide: Dr. P. Kalavathi, Professor\nHOD: Dr. M. Mary Shanthi Rani, Professor\nDept. of Computer Science & Applications",
             size=11.5, color=INK_DARK, ls=1.25)

    # Right layered dual-phone hero mockup (SlideTeam style)
    add_phone_mockup(s1, os.path.join(SHOT_DIR, "02_hall_ticket_qr.png"), 10.35, 1.05, 2.50, 4.95)
    add_phone_mockup(s1, os.path.join(SHOT_DIR, "01_home_dashboard.png"), 9.05, 0.72, 2.85, 5.65)

    # =========================================================
    # SLIDE 2: INTRODUCTION
    # =========================================================
    s2 = prs.slides.add_slide(blank)
    add_header_footer(s2, "", "Introduction",
                      "Bridging rural connectivity gaps across 8 Schools and 30+ academic departments", 2)

    # Left narrative column on subtle paper zone
    rect(s2, 0.65, 1.65, 5.45, 5.10, fill=PAPER)
    rect(s2, 0.65, 1.65, 5.45, 0.04, fill=OCHRE)
    add_text(s2, 0.90, 1.90, 4.95, 0.35, "Background & Problem Statement", size=15, bold=True, color=INK_DARK)
    add_text(s2, 0.90, 2.35, 4.95, 1.45,
             "Founded in 1956 on Mahatma Gandhi's Nai Talim philosophy, The Gandhigram Rural Institute serves students commuting from interior hamlets across Dindigul, Madurai, and Karur districts.",
             size=11.5, color=INK_BODY, ls=1.28)
    add_text(s2, 0.90, 3.78, 4.95, 1.45,
             "While 95%+ of students use Android phones, legacy desktop PHP pages fail on mobile viewports, 2G/3G drops cut off schedules, and manual CoE/grievance queues waste lecture hours.",
             size=11.5, color=INK_BODY, ls=1.28)
    add_text(s2, 0.90, 5.30, 4.95, 1.15,
             "Scope: Native Android client (46 screens), bilingual English/Tamil UI, offline local vault, Supabase RLS backend, e-SANAD QR & Telegram bot.",
             size=11, bold=True, color=FOREST, ls=1.25)

    # Right numbered objectives
    add_numbered_list(s2, 6.45, 1.72, 6.20, [
        ("01", "Role-Aware Mobile Cockpit", "Tailored workspaces for Students, Scholars, Faculty, CoE Staff, Admins, and Guests."),
        ("02", "Offline-First Continuity", "Bundled JSON catalogs + SharedPreferences keep syllabi, timetables & circulars accessible offline."),
        ("03", "Automated Exam Eligibility", "Enforce the statutory >=75% attendance gate before rendering ISO/IEC 18004 e-SANAD QR hall tickets."),
        ("04", "Digital Redressal & AI Guidance", "UGC 2023 grievance tracking (GRI-Care), on-device GRI-Sahayak AI, and Telegram alerts."),
    ], gap=0.18, size=11.5)

    # =========================================================
    # SLIDE 3: PROJECT DESCRIPTION
    # =========================================================
    s3 = prs.slides.add_slide(blank)
    add_header_footer(s3, "", "Project Description",
                      "Decoupled 5-tier Flutter architecture powering 16 institutional modules", 3)

    # Clean top typographic stats strip (no boxes!)
    stats = [("46", "Native Screens"), ("10", "User Roles"), ("32", "PostgreSQL Tables"), ("595+", "Cataloged PDFs")]
    for i, (num, lbl) in enumerate(stats):
        sx = 0.65 + i * 3.1
        add_text(s3, sx, 1.55, 1.1, 0.55, num, size=26, bold=True, color=FOREST)
        add_text(s3, sx + 1.05, 1.66, 1.9, 0.40, lbl, size=11, bold=True, color=INK_MUTED)
    rect(s3, 0.65, 2.20, 12.03, 0.012, fill=RULE_GRAY)

    # Left: 5-Tier Stack
    add_text(s3, 0.65, 2.40, 5.6, 0.35, "5-Tier Software Architecture", size=14.5, bold=True, color=INK_DARK)
    tiers = [
        ("Tier 1 • Presentation", "46 screens + 8 shared primitives, Gandhian palette, Tamil/English."),
        ("Tier 2 • State Layer", "GriProvider (ChangeNotifier) governing roles, tabs & preferences."),
        ("Tier 3 • Services", "13 services: Sahayak RAG, e-SANAD Cert, WebSync, ActivityLog, Bot."),
        ("Tier 4 • Dual Storage", "LocalDataStoreService (offline) + Supabase PostgreSQL 16 (RLS)."),
        ("Tier 5 • Gateways", "ruraluniv.ac.in sync, Samarth ERP, DigiLocker APAAR & Telegram."),
    ]
    cy = 2.88
    for t_name, t_desc in tiers:
        rect(s3, 0.65, cy + 0.04, 0.05, 0.56, fill=FOREST)
        add_text(s3, 0.82, cy, 5.4, 0.26, t_name, size=11.5, bold=True, color=FOREST)
        add_text(s3, 0.82, cy + 0.25, 5.4, 0.38, t_desc, size=10.5, color=INK_BODY)
        cy += 0.78

    # Vertical divider
    rect(s3, 6.50, 2.40, 0.012, 4.35, fill=RULE_GRAY)

    # Right: Functional Modules
    add_text(s3, 6.80, 2.40, 5.8, 0.35, "16 Implemented Functional Modules", size=14.5, bold=True, color=INK_DARK)
    mod_groups = [
        ("Academics & Attendance", "8 Schools/30+ Depts, CBCS credits, timetable, faculty roll-call & >=75% gate."),
        ("Examinations & Results", "CoE schedules, GPA/CGPA summary & vector e-SANAD QR hall tickets."),
        ("Student Welfare & Campus", "GRI-Care (UGC 2023), digital bus pass, hostels, fees & campus map."),
        ("Admin & Governance", "4-step registration wizard, tri-state dossier approvals & audit logs."),
        ("AI & Messaging", "On-device GRI-Sahayak RAG + @Gandhigram_rural_institutebot sync."),
    ]
    cy = 2.88
    for m_name, m_desc in mod_groups:
        rect(s3, 6.80, cy + 0.04, 0.05, 0.56, fill=OCHRE)
        add_text(s3, 6.97, cy, 5.6, 0.26, m_name, size=11.5, bold=True, color=INK_DARK)
        add_text(s3, 6.97, cy + 0.25, 5.6, 0.38, m_desc, size=10.5, color=INK_BODY)
        cy += 0.78

    # =========================================================
    # SLIDE 4: EXISTING SYSTEM
    # =========================================================
    s4 = prs.slides.add_slide(blank)
    add_header_footer(s4, "", "Existing System",
                      "Empirical findings from ruraluniv.ac.in and manual campus administration", 4)

    add_clean_table(s4, 0.65, 1.65, 5.85, 5.10,
                    ["ID", "Area", "Observed Limitation & Operational Impact"],
                    [
                        ["P-01", "Mobile Layout", "Fixed 1000px+ PHP tables cause horizontal overflow on phones."],
                        ["P-02", "Connectivity", "Zero offline caching; rural 2G/3G drops cut off all access."],
                        ["P-03", "Exam Desk", "Manual attendance checks & paper hall tickets create queues."],
                        ["P-04", "Grievances", "Paper petition slips lack digital tracking IDs or status updates."],
                        ["P-05", "Documents", "~600 PDFs across nested paths without unified search."],
                        ["P-06", "Alerts", "Passive web posting with no push or role-targeted notices."],
                    ],
                    [0.65, 1.15, 4.05], font_size=10.0)

    add_text(s4, 6.80, 1.62, 5.88, 0.30, "Existing Institutional Digital & Administrative Architecture",
             size=11.5, bold=True, color=CRIMSON, align=PP_ALIGN.CENTER)
    add_pic_fit(s4, os.path.join(DIAG_DIR, "3_1_existing_system_architecture.png"), 6.75, 1.98, 5.95, 4.80)

    # =========================================================
    # SLIDE 5: PROPOSED SYSTEM
    # =========================================================
    s5 = prs.slides.add_slide(blank)
    add_header_footer(s5, "", "Proposed System",
                      "Replacing fragmented desktop workflows with an offline-first Android & cloud platform", 5)

    add_text(s5, 0.65, 1.62, 6.0, 0.30, "Proposed 5-Tier System Architecture",
             size=11.5, bold=True, color=FOREST, align=PP_ALIGN.CENTER)
    add_pic_fit(s5, os.path.join(DIAG_DIR, "3_3_proposed_system_architecture.png"), 0.65, 1.98, 6.0, 4.80)

    add_numbered_list(s5, 6.95, 1.68, 5.73, [
        ("01", "Responsive Bilingual UI", "Material 3 Android screens with English/Tamil toggle & WCAG 2.2 contrast."),
        ("02", "Dual-Tier Offline Persistence", "SeedDataService + SharedPreferences ensure zero data loss in rural zones."),
        ("03", "Supabase PostgreSQL 16 + RLS", "32 tables and 15+ Row-Level Security policies isolate user records."),
        ("04", "e-SANAD QR & GRI-Care", "Automated >=75% hall ticket gate and UGC 2023 grievance tracking."),
        ("05", "On-Device AI & Telegram Bot", "Grounded GRI-Sahayak Q&A and @Gandhigram_rural_institutebot sync."),
    ], gap=0.12, size=11.0)

    # =========================================================
    # SLIDE 6: SYSTEM REQUIREMENTS
    # =========================================================
    s6 = prs.slides.add_slide(blank)
    add_header_footer(s6, "", "System Requirements",
                      "Toolchain and package versions verified against pubspec.yaml and Gradle configuration", 6)

    # Top clean two-column hardware/build summary
    rect(s6, 0.65, 1.60, 5.85, 1.45, fill=PAPER)
    add_text(s6, 0.85, 1.72, 5.4, 0.28, "Hardware & Target Device Specifications", size=12.5, bold=True, color=FOREST)
    add_text(s6, 0.85, 2.05, 5.4, 0.90,
             "• Development: Intel Core i5+, 16 GB RAM, Windows 11 (64-bit), 20 GB SSD\n"
             "• Target Android: Android 8.0+ (API 26+), minimum 2 GB RAM\n"
             "• Verified Physical Device: Samsung Galaxy A15 (SM A156E), Android 17 (API 37)",
             size=10.5, color=INK_BODY, ls=1.22)

    rect(s6, 6.83, 1.60, 5.85, 1.45, fill=PAPER)
    add_text(s6, 7.03, 1.72, 5.4, 0.28, "Build, Cloud & Release Output", size=12.5, bold=True, color=OCHRE)
    add_text(s6, 7.03, 2.05, 5.4, 0.90,
             "• Build Toolchain: Android Studio, AGP 8.11.1, Kotlin 2.2.20, JDK 17, ADB\n"
             "• Cloud Backend: Supabase Managed PostgreSQL 16 (6 SQL migrations)\n"
             "• Production Binary: Signed app-release.apk (130.9 MB, 98.4% icon tree-shaking)",
             size=10.5, color=INK_BODY, ls=1.22)

    add_clean_table(s6, 0.65, 3.25, 12.03, 3.55,
                    ["SDK / Package", "Version", "Category", "Verified Role in GRI APP"],
                    [
                        ["Flutter + Impeller", "3.x (Material 3)", "UI Framework", "Hardware-accelerated 60fps native ARM64 rendering"],
                        ["Dart SDK", "^3.5.0", "Language", "Sound null-safe business logic and async data streams"],
                        ["provider", "^6.1.2", "State Management", "Reactive ChangeNotifier orchestration via GriProvider"],
                        ["supabase_flutter", "^2.8.0", "Cloud Backend", "PostgreSQL 16 Auth, PostgREST API & RLS enforcement"],
                        ["shared_preferences", "^2.3.2", "Local Storage", "Restart-safe offline vault for attendance, notices & logs"],
                        ["qr_flutter", "^4.1.0", "Verification", "ISO/IEC 18004 vector QR rendering for hall tickets"],
                        ["flutter_local_notifications / http / url_launcher", "17.2.3 / ^1.2.2 / ^6.3.0", "System & Web", "Local alerts, ruraluniv.ac.in web sync & portal deep links"],
                    ],
                    [2.8, 1.75, 1.75, 5.73], font_size=9.8)

    # =========================================================
    # SLIDE 7: TESTING (Sequential Chevrons + Table + STLC)
    # =========================================================
    s7 = prs.slides.add_slide(blank)
    add_header_footer(s7, "", "Testing",
                      "Automated suite (112/112 PASS), static analysis (0 issues), and Samsung Galaxy A15 validation", 7)

    # Top 4-step sequential chevron pipeline
    chevrons = [
        ("1. Unit Testing", "Models, Redaction & Tokens", FOREST, WHITE),
        ("2. Integration", "Restart-Safe & 75% Gate", SURFACE_SOFT, INK_DARK),
        ("3. UI & Design", "10px Floor & Top Bar Fix", SURFACE_SOFT, INK_DARK),
        ("4. Device APK", "Galaxy A15 (API 37) Live", OCHRE, WHITE),
    ]
    for ci, (ctitle, csub, cfill, ctext) in enumerate(chevrons):
        cx = 0.65 + ci * 3.02
        ch = s7.shapes.add_shape(MSO_SHAPE.CHEVRON, Inches(cx), Inches(1.54), Inches(2.96), Inches(0.68))
        ch.shadow.inherit = False
        ch.fill.solid()
        ch.fill.fore_color.rgb = cfill
        ch.line.color.rgb = FOREST if cfill != OCHRE else OCHRE
        ch.line.width = Pt(0.8)
        add_text(s7, cx + 0.25, 1.58, 2.40, 0.28, ctitle, size=11, bold=True, color=ctext, align=PP_ALIGN.CENTER)
        add_text(s7, cx + 0.25, 1.86, 2.40, 0.26, csub, size=9.2, color=ctext, align=PP_ALIGN.CENTER)

    add_clean_table(s7, 0.65, 2.40, 6.80, 4.35,
                    ["ID", "Testing Layer", "Executed Evidence", "Status"],
                    [
                        ["TC-01", "Static Analysis", "flutter analyze across lib/ & test/ (0 issues)", "PASS"],
                        ["TC-02", "Unit Testing", "JSON serialization, password redaction & link tokens", "PASS"],
                        ["TC-03", "Integration Testing", "Restart-safe state, 75% gate & e-SANAD refusal", "PASS"],
                        ["TC-04", "UI & Design System", "10px floor, light/dark parity & top bar fix", "PASS"],
                        ["TC-05", "Full Test Suite", "112 / 112 automated tests passed (9 files)", "PASS"],
                        ["TC-06", "Galaxy A15 Device", "130.9 MB release APK launched, 0 logcat crashes", "PASS"],
                        ["TC-07", "Cloud Load Test", "4,500-user live Supabase stress simulation", "NOT EXECUTED"],
                    ],
                    [0.65, 1.65, 3.35, 1.15], font_size=9.2)

    add_text(s7, 7.70, 2.38, 4.98, 0.28, "Software Testing Life Cycle (STLC)",
             size=11.5, bold=True, color=INK_DARK, align=PP_ALIGN.CENTER)
    add_pic_fit(s7, os.path.join(DIAG_DIR, "7_1_stlc.png"), 7.68, 2.72, 5.02, 4.05)

    # =========================================================
    # SLIDES 8 - 13: SCREENSHOTS (ALL 6 SLIDES FOLLOW SAME DESIGN)
    # =========================================================
    shot_slides = [
        ("Screenshots (1/6)", "Home Dashboard & Bilingual University Drawer", 8,
         ("01_home_dashboard.png", "01 / Home Dashboard", "Personalized student header, live circular ticker, and 8-module quick-services dock."),
         ("09_university_drawer_menu.png", "02 / Navigation Drawer", "Structured access to 8 Schools, 30+ departments, statutory disclosures & settings.")),
        ("Screenshots (2/6)", "Academic Hub & 75% Attendance-Gated Hall Ticket", 9,
         ("03_academics_hub.png", "03 / Academics Hub", "CBCS course list, credit weights, faculty assignments & real-time attendance %."),
         ("02_hall_ticket_qr.png", "04 / e-SANAD Hall Ticket", "Automated >=75% eligibility gate rendering an ISO/IEC 18004 vector QR admit card.")),
        ("Screenshots (3/6)", "GRI-Care Grievance Redressal & Campus Facilities", 10,
         ("05_student_services_grievances.png", "05 / GRI-Care Grievances", "UGC 2023-compliant petition filing with GRV-2026-XXXX tracking identifiers."),
         ("04_campus_facilities.png", "06 / Campus & Bus Pass", "Hostel services, library/campus amenities & digital transit pass with route schedules.")),
        ("Screenshots (4/6)", "GRI-Sahayak On-Device AI & Statutory Document Vault", 11,
         ("06_gri_sahayak_ai.png", "07 / GRI-Sahayak AI", "Offline grounded RAG assistant with prompt-injection guard & source citation chips."),
         ("07_official_document_vault.png", "08 / Document Vault", "Searchable repository of 595+ official circulars, prospectuses & certificate checks.")),
        ("Screenshots (5/6)", "Campus Directory & Telegram Role-Based Access", 12,
         ("08_campus_directory.png", "09 / Campus Directory", "Departmental contacts, health centre helplines & interactive campus locations."),
         ("11_telegram_bot_faculty_auth_and_session.png", "10 / Telegram Role Auth", "Authenticated @Gandhigram_rural_institutebot session with role-based gating.")),
        ("Screenshots (6/6)", "Telegram Circulars & Official Institutional Identity", 13,
         ("10_telegram_bot_circulars_and_logout.png", "11 / Circulars & /logout", "Live circular retrieval on Telegram and instant credential session termination."),
         ("00_app_logo.png", "12 / Institutional Identity", "Official GRI crest, Gandhian Forest Green & Khadi Ochre palette, NAAC A++.")),
    ]

    for title, sub, snum, left_s, right_s in shot_slides:
        sl = prs.slides.add_slide(blank)
        add_header_footer(sl, "", title, sub, snum)
        # Subtle editorial horizontal band behind staggered dual-phone showcase
        rect(sl, 0.65, 2.55, 12.03, 2.70, fill=SURFACE_SOFT)

        # Left phone (raised) + editorial description
        add_phone_mockup(sl, os.path.join(SHOT_DIR, left_s[0]), 0.95, 1.50, 2.55, 5.10)
        rect(sl, 3.72, 2.78, 2.40, 0.03, fill=FOREST)
        add_text(sl, 3.72, 2.92, 2.45, 0.38, left_s[1], size=14, bold=True, color=INK_DARK)
        add_text(sl, 3.72, 3.35, 2.45, 1.65, left_s[2], size=11.2, color=INK_BODY, ls=1.25)

        # Right phone (staggered lower) + editorial description
        add_phone_mockup(sl, os.path.join(SHOT_DIR, right_s[0]), 6.85, 1.82, 2.55, 5.10)
        rect(sl, 9.62, 3.05, 2.40, 0.03, fill=OCHRE)
        add_text(sl, 9.62, 3.20, 2.45, 0.38, right_s[1], size=14, bold=True, color=INK_DARK)
        add_text(sl, 9.62, 3.63, 2.45, 1.65, right_s[2], size=11.2, color=INK_BODY, ls=1.25)

    # =========================================================
    # SLIDE 14: BIBLIOGRAPHY
    # =========================================================
    s14 = prs.slides.add_slide(blank)
    add_header_footer(s14, "", "Bibliography",
                      "Textbooks (Book Name, Edition, Author, Year, Publisher) and Official Online Sources", 14)

    # Left: Books
    rect(s14, 0.65, 1.62, 5.85, 0.04, fill=FOREST)
    add_text(s14, 0.65, 1.75, 5.85, 0.35, "1. Textbooks", size=14.5, bold=True, color=FOREST)
    books = [
        "1. Software Engineering, 10th Edition, Ian Sommerville, 2016, Pearson Education.",
        "2. Software Engineering: A Practitioner's Approach, 9th Edition, Roger S. Pressman and Bruce R. Maxim, 2020, McGraw-Hill Education.",
        "3. Fundamentals of Software Engineering, 5th Edition, Rajib Mall, 2018, PHI Learning.",
        "4. Database System Concepts, 7th Edition, Abraham Silberschatz, Henry F. Korth, and S. Sudarshan, 2019, McGraw-Hill Education.",
        "5. Fundamentals of Database Systems, 7th Edition, Ramez Elmasri and Shamkant B. Navathe, 2016, Pearson Education.",
        "6. The Art of Software Testing, 3rd Edition, Glenford J. Myers, Corey Sandler, and Tom Badgett, 2011, John Wiley & Sons.",
    ]
    cy = 2.22
    for b in books:
        add_text(s14, 0.65, cy, 5.85, 0.72, b, size=10.8, color=INK_BODY, ls=1.2)
        cy += 0.75

    rect(s14, 6.72, 1.62, 0.012, 5.15, fill=RULE_GRAY)

    # Right: Websites & Online Links
    rect(s14, 6.95, 1.62, 5.73, 0.04, fill=OCHRE)
    add_text(s14, 6.95, 1.75, 5.73, 0.35, "2. Websites & Online Links", size=14.5, bold=True, color=OCHRE)
    links = [
        ("GRI Official Portal", "https://www.ruraluniv.ac.in/"),
        ("GitHub Repository", "github.com/vijaymahes9080/gri_android_stdio_structure"),
        ("Flutter & Impeller", "https://docs.flutter.dev/"),
        ("Dart 3.5 Guides", "https://dart.dev/guides"),
        ("Supabase & RLS", "https://supabase.com/docs"),
        ("PostgreSQL 16", "https://www.postgresql.org/docs/16/"),
        ("UGC 2023 & e-SANAD", "https://www.ugc.gov.in/  |  https://esanad.nic.in/"),
        ("W3C WCAG 2.2", "https://www.w3.org/TR/WCAG22/"),
    ]
    cy = 2.22
    for label, url in links:
        add_text(s14, 6.95, cy, 2.05, 0.42, label, size=10.5, bold=True, color=INK_DARK)
        add_text(s14, 9.00, cy, 3.68, 0.42, url, size=10.2, color=FOREST)
        cy += 0.56

    # =========================================================
    # SLIDE 15: THANK YOU
    # =========================================================
    s15 = prs.slides.add_slide(blank)
    set_bg(s15, WHITE)
    rect(s15, 0, 0, 13.333, 0.08, fill=FOREST)
    rect(s15, 0, 7.42, 13.333, 0.08, fill=OCHRE)

    add_pic_fit(s15, os.path.join(SHOT_DIR, "00_app_logo.png"), 6.06, 1.85, 1.2, 1.2)
    add_text(s15, 1.5, 3.28, 10.33, 0.85, "Thank You", size=44, bold=True, color=INK_DARK, align=PP_ALIGN.CENTER)
    add_text(s15, 1.5, 4.15, 10.33, 0.45, "Questions & Live Mobile Demonstration",
             size=18, italic=True, color=FOREST, align=PP_ALIGN.CENTER)

    rect(s15, 4.16, 4.85, 5.0, 0.02, fill=OCHRE)

    prs.save(OUT_PPTX)
    print(f"Saved human-made {len(prs.slides)}-slide presentation to: {OUT_PPTX}")


if __name__ == "__main__":
    main()
