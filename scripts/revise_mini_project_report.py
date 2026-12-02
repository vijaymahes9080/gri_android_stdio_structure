import os
import docx
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

DOCX_PATH = r"d:\current project\gri\document\mini project gri.docx"
DIAG_DIR = r"d:\current project\gri\document\diagrams"


def set_cell_shading(cell, fill_hex):
    shading = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    cell._tc.get_or_add_tcPr().append(shading)


def set_cell_margins(cell, top=80, bottom=80, left=120, right=120):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('top', top), ('bottom', bottom), ('left', left), ('right', right)]:
        node = OxmlElement(f'w:{m}')
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)


def style_run(run, size=11.5, bold=False, italic=False, color=None):
    run.font.name = "Times New Roman"
    run.font.size = Pt(size)
    run.bold = bold
    run.italic = italic
    if color:
        run.font.color.rgb = RGBColor(*color)


def add_p(doc, text="", align=WD_ALIGN_PARAGRAPH.JUSTIFY, size=11.5, bold=False,
          italic=False, space_before=0, space_after=6, line_spacing=1.5, color=None,
          page_break_before=False, first_line_indent=Inches(0.5)):
    p = doc.add_paragraph()
    p.alignment = align
    pf = p.paragraph_format
    pf.space_before = Pt(space_before)
    pf.space_after = Pt(space_after)
    pf.line_spacing = line_spacing
    pf.page_break_before = page_break_before
    if first_line_indent is not None and align == WD_ALIGN_PARAGRAPH.JUSTIFY and text and not bold and not italic:
        pf.first_line_indent = first_line_indent
    if text:
        r = p.add_run(text)
        style_run(r, size=size, bold=bold, italic=italic, color=color)
    return p


def add_chapter_header(doc, ch_num, title, page_break=True):
    p1 = add_p(doc, f"CHAPTER {ch_num}", align=WD_ALIGN_PARAGRAPH.CENTER,
               size=16, bold=True, space_before=6 if page_break else 24,
               space_after=4, line_spacing=1.5, page_break_before=page_break)
    p2 = add_p(doc, title, align=WD_ALIGN_PARAGRAPH.CENTER,
               size=16, bold=True, space_before=0, space_after=14, line_spacing=1.5)
    return [p1, p2]


def add_h2(doc, text):
    p = add_p(doc, text, align=WD_ALIGN_PARAGRAPH.JUSTIFY,
              size=14, bold=True, space_before=10, space_after=6, line_spacing=1.5)
    p.paragraph_format.keep_with_next = True
    return p


def add_h3(doc, text):
    p = add_p(doc, text, align=WD_ALIGN_PARAGRAPH.JUSTIFY,
              size=12, bold=True, space_before=8, space_after=4, line_spacing=1.5)
    p.paragraph_format.keep_with_next = True
    return p


def add_bullet(doc, lead, body, size=11.5):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    pf = p.paragraph_format
    pf.left_indent = Inches(0.28)
    pf.first_line_indent = Inches(-0.14)
    pf.space_before = Pt(0)
    pf.space_after = Pt(4)
    pf.line_spacing = 1.4
    r_dot = p.add_run("• ")
    style_run(r_dot, size=size, bold=True)
    if lead:
        r_lead = p.add_run(lead + ": ")
        style_run(r_lead, size=size, bold=True)
    r_body = p.add_run(body)
    style_run(r_body, size=size, bold=False)
    return p


def add_figure(doc, img_filename, caption, width_in=5.8):
    path = os.path.join(DIAG_DIR, img_filename)
    p_img = doc.add_paragraph()
    p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_img.paragraph_format.space_before = Pt(8)
    p_img.paragraph_format.space_after = Pt(3)
    p_img.paragraph_format.keep_with_next = True
    r = p_img.add_run()
    r.add_picture(path, width=Inches(width_in))

    p_cap = add_p(doc, caption, align=WD_ALIGN_PARAGRAPH.CENTER,
                  size=10, bold=True, italic=True, space_before=0, space_after=10, line_spacing=1.2)
    return [p_img, p_cap]


def add_styled_table(doc, headers, rows, col_widths=None, font_size=9.5):
    tbl = doc.add_table(rows=1 + len(rows), cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.style = 'Table Grid'

    # Header row
    hdr_cells = tbl.rows[0].cells
    for j, h in enumerate(headers):
        hdr_cells[j].text = ""
        set_cell_shading(hdr_cells[j], "1B5E20")
        set_cell_margins(hdr_cells[j], 90, 90, 100, 100)
        p = hdr_cells[j].paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.15
        r = p.add_run(h)
        style_run(r, size=font_size, bold=True, color=(255, 255, 255))
        if col_widths:
            hdr_cells[j].width = Inches(col_widths[j])

    # Data rows
    for i, row_data in enumerate(rows):
        row_cells = tbl.rows[i + 1].cells
        bg = "F8FAFC" if i % 2 == 1 else "FFFFFF"
        for j, val in enumerate(row_data):
            row_cells[j].text = ""
            set_cell_shading(row_cells[j], bg)
            set_cell_margins(row_cells[j], 70, 70, 100, 100)
            p = row_cells[j].paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.15
            is_bold = (j == 0)
            r = p.add_run(val)
            style_run(r, size=font_size, bold=is_bold)
            if col_widths:
                row_cells[j].width = Inches(col_widths[j])

    sp = add_p(doc, "", space_before=0, space_after=4, line_spacing=1.0)
    return [tbl, sp]


def build_chapter_1(doc):
    elems = []
    # Chapter 1 starts right after the section break on P079, so no extra page break needed
    elems.extend(add_chapter_header(doc, 1, "INTRODUCTION", page_break=False))

    elems.append(add_h2(doc, "1.1 Introduction"))
    elems.append(add_p(doc,
        "Higher education institutions in India are shifting from paper registers and static websites toward mobile-first digital governance. "
        "The Gandhigram Rural Institute (Deemed to be University), located in Dindigul District, Tamil Nadu, serves students, research scholars, "
        "and faculty across eight academic Schools and more than thirty departments. While nearly every member of the campus community carries "
        "an Android smartphone, day-to-day academic lookups—circulars, attendance percentages, examination timetables, hall tickets, and "
        "grievance tracking—still depend heavily on desktop web pages and physical office desks."))
    elems.append(add_p(doc,
        "The GRI Official Mobile Application Portal (GRI APP) addresses this gap through a unified, bilingual (English and Tamil) Android application "
        "built with Flutter, Dart 3.5, and a Supabase PostgreSQL backend. Instead of wrapping the university website in a fragile browser frame, "
        "the application provides role-aware screens, offline-first data caching, automated 75% attendance gating for hall tickets, e-SANAD QR "
        "verification, UGC-compliant grievance redressal, on-device AI guidance, and authenticated Telegram bot integration."))

    elems.append(add_h2(doc, "1.2 Background of the Project"))
    elems.append(add_p(doc,
        "Founded in 1956 by Dr. T. S. Soundram and Dr. G. Ramachandran on Mahatma Gandhi's Nai Talim philosophy, The Gandhigram Rural Institute "
        "received Deemed-to-be-University status in 1976 under Section 3 of the UGC Act, 1956, and holds NAAC 'A++' accreditation. A large "
        "portion of the student body commutes from rural hamlets across Dindigul, Madurai, and Karur districts, where cellular reception often "
        "drops to 2G or disconnects completely. Although the official portal (ruraluniv.ac.in) hosts hundreds of statutory PDFs and notices, its "
        "fixed-width desktop tables and unindexed document paths make routine mobile access slow and unreliable."))

    elems.append(add_h2(doc, "1.3 Problem Statement"))
    elems.append(add_p(doc,
        "Students, faculty, and administrators face four recurring operational bottlenecks under the legacy workflow: "
        "(1) severe congestion at the Controller of Examinations (CoE) and departmental desks during attendance verification and hall ticket "
        "distribution; (2) unindexed PDF repositories and desktop-only layouts that fail on mobile screens; (3) complete loss of academic "
        "access whenever campus servers or rural mobile networks falter; and (4) manual paper grievance routing without transparent tracking "
        "identifiers or automated circular alerts."))

    elems.append(add_h2(doc, "1.4 Objectives"))
    elems.append(add_bullet(doc, "Unified Role-Aware Mobile Portal",
        "Deliver dedicated workspaces for Students, Scholars, Faculty, CoE Staff, Administrators, and Guests from a single Android client."))
    elems.append(add_bullet(doc, "Offline-First Academic Continuity",
        "Cache departmental directories, CBCS syllabi, timetables, and statutory circulars on-device so core academic records remain accessible without connectivity."))
    elems.append(add_bullet(doc, "Automated Examination Gating & Verification",
        "Compute course-wise attendance percentages, enforce the statutory 75% hall ticket threshold, and render ISO/IEC 18004 e-SANAD QR tokens."))
    elems.append(add_bullet(doc, "Digital Campus Services & Guidance",
        "Provide UGC 2023-compliant grievance tracking (GRI-Care), digital bus passes, on-device GRI-Sahayak AI assistance, and Telegram bot self-service."))

    elems.append(add_h2(doc, "1.5 Scope of the Project"))
    elems.append(add_p(doc,
        "The project covers the native Android client (gri_app, package com.aistudio.grist.kxmpzq), its local persistence vault, and its "
        "Supabase PostgreSQL schema with Row-Level Security (RLS). It supports 46 native screens spanning academic catalogs, attendance roll-call, "
        "examination services, fee payment gateways, digital student IDs, document certification, grievance filing, and institutional messaging. "
        "Deep links connect users to national platforms such as Samarth ERP, DigiLocker APAAR, and MEA e-SANAD without storing external passwords."))

    elems.append(add_h2(doc, "1.6 Purpose and Significance"))
    elems.append(add_p(doc,
        "For students, the application eliminates unnecessary rural travel and administrative queues by placing attendance, hall tickets, "
        "circulars, and bus passes in their pocket. For faculty, it streamlines roll-call submission and leave requests. For administrators, "
        "it establishes an auditable approval pipeline for user dossiers and statutory notices, directly supporting NAAC digital governance "
        "benchmarks while honoring bilingual Tamil and English accessibility."))

    elems.append(add_h2(doc, "1.7 Organization of the Report"))
    elems.append(add_p(doc,
        "Chapter 2 presents the detailed project description, architecture, technology stack, and 15 functional modules. "
        "Chapter 3 provides deep research into the existing system, proposed system, and five-dimensional feasibility study. "
        "Chapters 4, 5, and 6 detail hardware/software requirements, UML/ER system design, and module development. "
        "Chapter 7 documents system testing, workflows, defect lifecycle, and verified test results. "
        "Chapters 8 through 11 contain code/screenshots, conclusions, future enhancements, and the formatted bibliography."))
    return elems


def build_chapter_2(doc):
    elems = []
    elems.extend(add_chapter_header(doc, 2, "PROJECT DESCRIPTION", page_break=True))

    elems.append(add_h2(doc, "2.1 Project Overview"))
    elems.append(add_p(doc,
        "The GRI Official Mobile Application Portal (gri_app, version 1.0.0+1) is a native Android software system engineered to centralize "
        "academic, administrative, and campus-life workflows for The Gandhigram Rural Institute (Deemed to be University). Developed in Flutter "
        "with Dart 3.5 sound null-safety, the application replaces fragmented web pages and manual paper forms with a structured mobile cockpit. "
        "It pairs bundled institutional catalogs (eight Schools, 30+ departments, statutory documents, and media assets) with a live Supabase "
        "PostgreSQL cloud backend and a persistent on-device preference vault."))

    elems.append(add_h2(doc, "2.2 System Objectives"))
    elems.append(add_p(doc,
        "The system is designed around five concrete engineering objectives verified in the repository: "
        "(1) enforce role-based access control across 10 institutional user roles and 20 granular permissions; "
        "(2) preserve offline operational availability through local JSON seed catalogs and SharedPreferences state persistence; "
        "(3) automate statutory academic rules such as the 75% minimum attendance gate for examination hall tickets; "
        "(4) ensure cryptographic trust for issued documents via SHA-256 checksums and vector-rendered QR codes; and "
        "(5) extend campus notifications and self-service queries to Telegram via an authenticated bot gateway."))

    elems.append(add_h2(doc, "2.3 System Architecture"))
    elems.append(add_p(doc,
        "The codebase follows a clean five-tier architecture inside lib/: "
        "Tier 1 (Presentation) houses 46 screens in lib/screens/ and 8 shared components in lib/widgets/, styled by GriColors, GriTypography, "
        "and GriMotion in lib/utils/. Tier 2 (State Orchestration) centers on GriProvider (lib/providers/gri_provider.dart), a ChangeNotifier "
        "managing active user profiles, navigation tabs, theme mode, text scaling, language toggles, and modal overlays. "
        "Tier 3 (Domain Services) comprises 13 specialized services in lib/services/ handling AI retrieval, document certification, web sync, "
        "notifications, activity logging, and Telegram integration. Tier 4 (Dual-Tier Storage) combines LocalDataStoreService and SeedDataService "
        "on-device with SupabaseService in the cloud. Tier 5 (External Gateways) connects to ruraluniv.ac.in, Telegram Bot API, Samarth ERP, "
        "DigiLocker APAAR, and e-SANAD."))
    elems.append(add_p(doc,
        "Visual presentation adheres to a dedicated Gandhian Design System defined in lib/utils/gri_colors.dart, gri_typography.dart, and "
        "gri_metrics.dart. Light mode pairs Khadi Ivory surfaces with Forest Green (#1B5E20) primary accents and Khadi Ochre (#B8860B) highlights, "
        "while dark mode re-inks every semantic status token for WCAG AA contrast parity. All interactive controls enforce minimum 48dp touch "
        "targets, a 10px typographic legibility floor, and reduced-motion support across animated transitions."))
    elems.extend(add_styled_table(
        doc,
        ["Service File (lib/services/)", "Primary Class", "Core Functional Responsibility"],
        [
            ["seed_data_service.dart", "SeedDataService", "Hydrates baseline courses, circulars, bus routes, and campus catalogs offline"],
            ["local_data_store_service.dart", "LocalDataStoreService", "Persists attendance marks, read-states, grievances, and user profile in SharedPreferences"],
            ["supabase_service.dart", "SupabaseService", "Manages PostgreSQL 16 REST/Auth queries, dossier approvals, and cloud mirroring"],
            ["official_catalog_service.dart", "OfficialCatalogService", "Loads canonical 8 Schools, 30+ departments, programmes, and 595+ PDFs"],
            ["official_web_sync_service.dart", "OfficialWebSyncService", "Fetches live notices from ruraluniv.ac.in and validates asset integrity"],
            ["sahayak_knowledge_engine.dart", "SahayakKnowledgeEngine", "Provides grounded on-device Q&A with prompt-injection refusal and confidence scores"],
            ["document_certification_service.dart", "DocumentCertificationService", "Generates and verifies cryptographic document/certificate digests"],
            ["telegram_bot_service.dart", "TelegramBotService", "Generates deep-link tokens and manages @Gandhigram_rural_institutebot state"],
            ["activity_logging_service.dart", "ActivityLoggingService", "Redacts credentials, queues telemetry offline, and drains logs to Supabase"],
            ["notification_service.dart", "NotificationService", "Schedules and displays local Android notifications for urgent circulars"],
        ],
        col_widths=[2.0, 1.75, 2.55], font_size=8.5
    ))

    elems.append(add_h2(doc, "2.4 Technology Stack"))
    elems.append(add_p(doc,
        "Every library and framework version documented below is verified directly from pubspec.yaml and the android/ Gradle configuration:"))
    elems.extend(add_styled_table(
        doc,
        ["Layer / Component", "Technology / Package", "Version / Spec", "Role in GRI APP"],
        [
            ["UI Framework", "Flutter SDK (Impeller Engine)", "3.x (Material 3)", "Hardware-accelerated native Android UI rendering"],
            ["Language", "Dart SDK", "^3.5.0", "Sound null-safe business logic and async streams"],
            ["State Management", "provider", "^6.1.2", "Reactive ChangeNotifier orchestration via GriProvider"],
            ["Cloud Backend", "supabase_flutter (PostgreSQL 16)", "^2.8.0", "Auth, PostgreSQL tables, RLS policies, and sync"],
            ["Local Persistence", "shared_preferences", "^2.3.2", "Offline vault for profile, attendance, circulars, and logs"],
            ["QR Generation", "qr_flutter", "^4.1.0", "ISO/IEC 18004 vector QR rendering for hall tickets & IDs"],
            ["Notifications", "flutter_local_notifications", "17.2.3", "On-device alert banners for circulars and updates"],
            ["Networking & Links", "http / url_launcher / intl", "^1.2.2 / ^6.3.0 / ^0.19.0", "Web sync, external portal deep links, date formatting"],
        ],
        col_widths=[1.35, 1.85, 1.1, 2.0], font_size=9.0
    ))

    elems.append(add_h2(doc, "2.5 User Roles and Responsibilities"))
    elems.append(add_p(doc,
        "Defined in lib/models/user_model.dart, the system enforces 10 UserRole values governed by an AccountStatus state machine "
        "(PENDING_APPROVAL, UNDER_REVIEW, APPROVED, REJECTED, SUSPENDED, DISABLED) and 20 InstitutionalPermission flags:"))
    elems.extend(add_styled_table(
        doc,
        ["Role", "Primary Workspace & Access", "Key Responsibilities"],
        [
            ["STUDENT / SCHOLAR", "Home, Academics, Campus, Services, More", "View courses, track attendance, download hall ticket (>=75%), file grievances, use bus pass"],
            ["FACULTY / STAFF", "Home, Academics, Faculty Portal, Services", "Submit student roll-call attendance, file duty/casual leaves, view class rosters"],
            ["COE_STAFF", "Exams, Approvals, Directory, Notifications", "Manage exam schedules, verify hall ticket eligibility, inspect academic records"],
            ["ADMIN / SUPER_ADMIN", "Approvals, Directory, Notifications, Logs", "Review registration dossiers (Approve/Reject/Clarify), broadcast circulars, audit logs"],
            ["GUEST / ALUMNI / PUBLIC", "Home, Campus, Admissions, GRI-Sahayak", "Browse public catalog, prospectuses, heritage, map, and AI assistant without login"],
        ],
        col_widths=[1.4, 2.0, 2.9], font_size=9.0
    ))

    elems.append(add_h2(doc, "2.6 Functional Modules"))
    elems.append(add_p(doc,
        "Inspection of lib/screens/ and lib/widgets/ confirms the following implemented functional modules:"))
    modules = [
        ("1. Student Dashboard (home_dashboard_screen.dart)",
         "Displays the personalized greeting card, quick-services dock, live circular ticker, campus search entry, and sync status banner (GriSyncStatusBanner)."),
        ("2. Student Profile & Dossier (registration_wizard_modal.dart, application_status_screen.dart)",
         "Captures applicant identity, @ruraluniv.ac.in email validation, school/department, and roll number through a four-step wizard, routing unapproved users to status tracking."),
        ("3. Academic Management (academics_hub_screen.dart, schools_programmes_hub_screen.dart, department_detail_screen.dart)",
         "Indexes all 8 Schools and 30+ departments, displaying enrolled courses, CBCS credit weights, faculty assignments, and programme catalogs."),
        ("4. Attendance Management (academics_hub_screen.dart, faculty_staff_portal_screen.dart)",
         "Tracks attended versus total lecture hours per course, computes aggregate percentage, and supports faculty roll-call submission persisted to attendance_registers."),
        ("5. Timetable (academics_hub_screen.dart)",
         "Presents structured course schedules and academic calendar milestones within the Academics workspace."),
        ("6. Examination Management (examination_services_screen.dart)",
         "Provides CoE timetables, examination fee circulars, condonation rules, and portal links."),
        ("7. Hall Ticket (hall_ticket_modal.dart)",
         "Enforces the 75% attendance eligibility gate; eligible students receive a digital admit card embedding an ISO/IEC 18004 e-SANAD QR code, while ineligible students see an explicit block or condonation notice."),
        ("8. Results (examination_services_screen.dart, official_portals_gateway_screen.dart)",
         "Displays semester GPA/CGPA summaries on the student profile and provides direct gateway access to official CoE result portals."),
        ("9. Fee Management (institutional_fee_payment_screen.dart, admissions_prospectus_screen.dart)",
         "Lists programme fee structures, prospectus schedules, and official Samarth/university fee payment links."),
        ("10. Digital Student ID & Document Center (official_document_center_screen.dart, document_vault_screen.dart)",
         "Provides digital identity credentials, 595+ cataloged official documents, and cryptographic certificate verification using DocumentCertificationService."),
        ("11. Notifications and Circulars (notifications_center_screen.dart, events_notices_screen.dart)",
         "Aggregates live scraped notices from ruraluniv.ac.in alongside offline seed circulars, with unread badges in GriTopBar and local notification triggers."),
        ("12. Faculty and Administrative Services (faculty_staff_portal_screen.dart, admin_approval_center_screen.dart, admin_review_modal.dart)",
         "Equips faculty with roll-call and leave submission, and gives admins tri-state dossier review (Approve, Request Clarification, Reject with mandatory reason)."),
        ("13. GRI-Sahayak AI (ask_gri_ai_screen.dart, sahayak_knowledge_engine.dart, official_rag_service.dart)",
         "On-device conversational assistant with prompt-injection guards, grounded retrieval across institutional records, confidence scoring, and source citations."),
        ("14. GRI-Care & Campus Services (grievance_submission_screen.dart, student_services_hub_screen.dart, transport_info_screen.dart, hostel_services_screen.dart)",
         "Implements UGC 2023 grievance filing with tracking IDs (GRV-2026-XXXX), digital campus bus passes, hostel details, and campus map navigation."),
        ("15. Official Telegram Bot Integration (telegram_integration_screen.dart, telegram_bot_service.dart)",
         "Connects users to @Gandhigram_rural_institutebot via secure link tokens, role-gated commands, notification preferences, and activity log synchronization."),
    ]
    for title, desc in modules:
        elems.append(add_bullet(doc, title, desc, size=11.0))

    elems.append(add_h2(doc, "2.7 Database Architecture"))
    elems.append(add_p(doc,
        "The cloud schema in supabase/migrations/ defines 32 PostgreSQL tables across six migration scripts, including user_profiles, audit_logs, "
        "circulars_notices, grievances, faculty_leaves, notifications, student_courses, attendance_registers, document_certificates, "
        "registration_applications, schools, departments, programmes, telegram_connections, telegram_messages, and app_activity_logs. "
        "Row-Level Security (RLS) policies isolate student records by user ID while granting read/write authority to approved faculty and admins. "
        "Locally, LocalDataStoreService mirrors active state in SharedPreferences so restarts never lose attendance marks, read states, or grievances."))
    elems.extend(add_styled_table(
        doc,
        ["Database Domain", "Core PostgreSQL Tables", "Primary Purpose"],
        [
            ["Identity & Governance", "user_profiles, user_credentials, registration_applications, audit_logs", "Stores dossiers, role arrays, approval status, and immutable admin audit trails"],
            ["Academics & Exams", "schools, departments, programmes, student_courses, attendance_registers, examinations", "Maps 8 Schools, 30+ departments, CBCS courses, roll-call logs, and exam schedules"],
            ["Campus & Student Care", "grievances, faculty_leaves, circulars_notices, notifications, facilities", "Tracks UGC 2023 grievance tickets, leave requests, circulars, and campus amenities"],
            ["Verification & Vault", "document_certificates, documents_repository, official_sync_logs", "Stores SHA-256 certificate digests, 595+ cataloged PDFs, and web sync timestamps"],
            ["Telegram & Telemetry", "telegram_connections, telegram_link_tokens, telegram_messages, app_activity_logs, notification_preferences", "Manages bot linking, two-way message ledger, notification toggles, and redacted logs"],
        ],
        col_widths=[1.4, 2.5, 2.4], font_size=8.8
    ))

    elems.append(add_h2(doc, "2.8 Authentication and Authorization"))
    elems.append(add_p(doc,
        "Authentication combines institutional email validation (@ruraluniv.ac.in) with Supabase Auth session handling and an explicit role-gating "
        "workflow. Newly registered accounts enter PENDING_APPROVAL and cannot access protected tabs until an authorized administrator approves "
        "the dossier through AdminApprovalCenterScreen and AdminReviewModal. Each administrative decision (Approve, Request Clarification, or Reject "
        "with mandatory justification) writes a timestamped audit entry. Multi-role users switch active contexts via RoleSwitcherModal, dynamically "
        "re-indexing the bottom NavigationBar without requiring re-login."))
    elems.append(add_p(doc,
        "Role-based permission checks are enforced both in the Flutter UI (via GriProvider.hasPermission) and at the PostgreSQL layer via "
        "Row-Level Security policies in supabase/migrations/20261028010000_rls_hardening.sql. Unauthenticated visitors default to GUEST mode, "
        "which grants read-only access to public institutional catalogs, heritage pages, campus maps, and GRI-Sahayak while keeping student "
        "attendance, hall tickets, and administrative approval screens strictly protected."))

    elems.append(add_h2(doc, "2.9 AI Integration"))
    elems.append(add_p(doc,
        "GRI-Sahayak (lib/services/sahayak_knowledge_engine.dart and official_rag_service.dart) executes entirely on-device without external paid LLM "
        "APIs, ensuring zero token cost and full offline operation. Incoming queries pass through a prompt-injection filter that refuses adversarial "
        "override attempts, retrieve matching passages from verified university catalogs, compute a grounding confidence score, and display source "
        "chips in AskGriAiScreen so students can distinguish verified institutional answers from ungrounded prompts."))

    elems.append(add_h2(doc, "2.10 Telegram Bot Integration"))
    elems.append(add_p(doc,
        "The Telegram subsystem (lib/services/telegram_bot_service.dart and lib/screens/telegram_integration_screen.dart) links mobile accounts "
        "to the official university bot (@Gandhigram_rural_institutebot) using time-bound deep-link tokens stored in telegram_link_tokens. "
        "Authenticated sessions support /login, /logout, statutory circular retrieval, and role-gated campus queries. Simultaneously, "
        "ActivityLoggingService redacts sensitive credentials before queuing telemetry events offline and draining them to app_activity_logs."))

    elems.append(add_h2(doc, "2.11 Data Flow and Communication"))
    elems.append(add_p(doc,
        "On startup, GriProvider hydrates cached state from LocalDataStoreService and SeedDataService in milliseconds, then triggers "
        "OfficialWebSyncService and SupabaseService asynchronously. OfficialWebSyncService fetches live notices from ruraluniv.ac.in and "
        "verifies asset integrity. All state mutations—such as marking attendance, toggling circular read-status, or filing a grievance—write "
        "to local storage immediately and synchronize to Supabase when connectivity is available, ensuring zero data loss in rural network zones."))
    elems.append(add_p(doc,
        "Specifically, when a student opens the Hall Ticket modal, GriProvider aggregates attended and total hours across every enrolled course "
        "in student_courses, computes the exact percentage, and routes the request through three deterministic branches: >= 75.0% renders the "
        "admit card with an ISO/IEC 18004 QR code; 65.0% to 74.9% displays a medical condonation advisory; and < 65.0% blocks generation with a "
        "clear statutory reason. Similarly, when an administrator reviews a pending dossier in AdminReviewModal, the decision updates local "
        "state, persists to user_profiles/registration_applications in Supabase, and records an immutable audit_logs entry."))
    elems.append(add_p(doc,
        "For external campus communications, OfficialPortalsGatewayScreen dispatches verified HTTPS URLs to Samarth ERP, DigiLocker APAAR, "
        "MEA e-SANAD, and university webmail via url_launcher, while GlobalWebsiteSearchScreen indexes all 309 canonical routes and 595+ "
        "official PDFs locally so search queries return instant results without round-trip server latency."))

    elems.append(add_h2(doc, "2.12 Expected Outcomes"))
    elems.append(add_p(doc,
        "The completed system reduces physical queues at the CoE and departmental offices, guarantees offline access to academic schedules and "
        "syllabi, enforces transparent 75% hall ticket eligibility, provides auditable UGC-compliant grievance tracking, and delivers verified "
        "institutional circulars across both Android and Telegram channels. By unifying 46 native screens under a single role-aware shell, "
        "the portal establishes a sustainable digital foundation for university governance."))
    elems.extend(add_styled_table(
        doc,
        ["Core Model File", "Key Classes", "Responsibility"],
        [
            ["lib/models/user_model.dart", "UserModel, UserRole, AccountStatus, InstitutionalPermission", "Defines 10 roles, 6 approval states, 20 permissions, and profile serialization"],
            ["lib/models/academic_models.dart", "CourseModel, ExamHallTicket, GrievanceModel, BusRouteModel, ChatMessage", "Models courses, attendance %, hall ticket QR payload, grievances, and AI chat"],
            ["lib/models/official_models.dart", "OfficialSchool, OfficialDepartment, OfficialDocument, OfficialNotice", "Represents canonical 8 Schools, 30+ departments, 595+ PDFs, and notices"],
            ["lib/models/telegram_models.dart", "TelegramConnection, TelegramMessage, NotificationPreference", "Stores bot link state, two-way messages, and channel preferences"],
            ["lib/models/activity_log_model.dart", "AppActivityLog", "Captures redacted user/system activity telemetry for offline queue & sync"],
        ],
        col_widths=[1.8, 2.2, 2.3], font_size=8.8
    ))
    return elems


def build_chapter_3(doc):
    elems = []
    elems.extend(add_chapter_header(doc, 3, "SYSTEM ANALYSIS", page_break=True))

    # 3.1 EXISTING SYSTEM
    elems.append(add_h2(doc, "3.1 EXISTING SYSTEM"))
    elems.append(add_p(doc,
        "An empirical audit of The Gandhigram Rural Institute's existing digital and administrative ecosystem was conducted by inspecting "
        "the official web portal (ruraluniv.ac.in), its document repositories, and campus student-service workflows."))

    elems.append(add_h3(doc, "3.1.1 Institutional Digital Environment & Access"))
    elems.append(add_p(doc,
        "The university's public web presence (ruraluniv.ac.in) serves over 300 URL routes and nearly 600 statutory PDF documents covering "
        "admissions, CBCS regulations, examination timetables, tenders, and departmental profiles. However, the portal relies on monolithic "
        "server-side PHP query routing (for example, academics?content=CBCSsystem and administration?content=coe) engineered for desktop monitors. "
        "Tables displaying fee structures and exam schedules use fixed widths exceeding 1,000 pixels, forcing smartphone users into awkward "
        "horizontal scrolling and pinch-zooming."))

    elems.append(add_h3(doc, "3.1.2 Student-Service, Communication & Administrative Workflows"))
    elems.append(add_p(doc,
        "Core student services remain fragmented across disconnected channels. Examination eligibility checks and hall ticket distribution "
        "require physical queues at the Controller of Examinations (CoE) office. Student grievances regarding hostels, transport, or academics "
        "are submitted on paper slips without tracking numbers. Urgent notices—such as weather holidays or scholarship deadlines—are posted "
        "passively on web pages without push notifications or mobile alerts. Meanwhile, faculty maintain manual or isolated attendance logs "
        "with no real-time student visibility."))

    elems.append(add_h3(doc, "3.1.3 Fragmentation, Sync, Accessibility & Security Limitations"))
    elems.append(add_bullet(doc, "Information Fragmentation & Sync",
        "Official PDFs reside in nested directory paths without unified search or metadata indexing; there is no offline caching, so rural 2G/3G drops cut off all access."))
    elems.append(add_bullet(doc, "Accessibility & Usability",
        "Fixed desktop layouts fail mobile WCAG touch-target guidelines, and bilingual Tamil support is absent across interactive student forms."))
    elems.append(add_bullet(doc, "Authentication & Security",
        "Public web pages lack unified role-based personalization (Student vs. Faculty vs. CoE vs. Admin), and paper hall tickets lack machine-verifiable QR digests."))
    elems.append(add_bullet(doc, "Prototype vs. Institutional Boundaries",
        "Research also distinguishes institutional website limitations (no mobile API, no push alerts, manual queues) from boundaries observed in the mobile app prototype itself: when Supabase environment credentials are omitted, the app runs in local demo/seed mode rather than live university ERP sync, and live Samarth/APAAR portals open via external browser deep links rather than private university APIs."))

    elems.extend(add_styled_table(
        doc,
        ["Problem ID", "Domain Area", "Observed Existing Limitation", "Operational Impact"],
        [
            ["P-01", "Mobile Usability", "Fixed 1000px+ desktop PHP tables on ruraluniv.ac.in", "Horizontal overflow and illegible text on phones"],
            ["P-02", "Connectivity", "Zero offline caching; single web server dependency", "Rural commuters lose timetable & circular access"],
            ["P-03", "Examinations", "Manual attendance checks and paper hall tickets", "Heavy CoE office queues and forgery risk"],
            ["P-04", "Grievances", "Paper petition slips with no tracking ID", "Delayed hostel/transit redressal and lost records"],
            ["P-05", "Document Search", "~600 unindexed PDFs across nested paths", "High search time for statutory forms and syllabi"],
            ["P-06", "Notifications", "Passive web posting without push or bot alerts", "Students miss urgent tatkal or exam deadlines"],
        ],
        col_widths=[0.8, 1.3, 2.2, 2.0], font_size=9.0
    ))

    # 3.2 PROPOSED SYSTEM
    elems.append(add_h2(doc, "3.2 PROPOSED SYSTEM"))
    elems.append(add_p(doc,
        "The proposed system—the GRI Official Mobile Application Portal (GRI APP)—consolidates institutional governance, academic records, "
        "and student services into a single offline-capable Android application backed by Supabase PostgreSQL 16 and an authenticated Telegram bot."))

    elems.append(add_h3(doc, "3.2.1 Unified Platform, Authentication & RBAC"))
    elems.append(add_p(doc,
        "Instead of one generic web view, GRI APP authenticates users via @ruraluniv.ac.in validation and routes them through an AccountStatus "
        "approval pipeline. Ten institutional roles (Student, Scholar, Faculty, Staff, CoE Staff, Admin, Super Admin, Guest, Alumni, Public) "
        "receive tailored bottom navigation tabs and permission-gated screens."))

    elems.append(add_h3(doc, "3.2.2 Academic, Faculty, AI, Telegram & Accessibility Services"))
    elems.append(add_p(doc,
        "Students gain instant offline access to 8 Schools, 30+ departments, course credits, real-time attendance percentages, and an automated "
        "75% attendance-gated hall ticket generator with ISO/IEC 18004 e-SANAD QR codes. Faculty submit digital roll-call and leave applications, "
        "while administrators review registration dossiers with immutable audit logging. GRI-Sahayak provides grounded on-device AI Q&A, "
        "notifications combine live web scraping with local alerts, and @Gandhigram_rural_institutebot extends circular and account queries to "
        "Telegram. The interface enforces WCAG 2.2 AA contrast, bilingual English/Tamil labels, text scaling, and reduced-motion preferences."))

    elems.extend(add_styled_table(
        doc,
        ["Evaluation Dimension", "Existing System (Legacy Web & Paper)", "Proposed System (GRI APP)"],
        [
            ["Platform & Layout", "Desktop-oriented PHP portal; horizontal scroll on phones", "Native Flutter Android UI with Material 3 responsiveness"],
            ["Offline Availability", "None; fails completely in rural 2G/3G blind spots", "Dual-tier cache (SeedDataService + SharedPreferences)"],
            ["Role Personalization", "Identical public view for all visitors", "10 institutional roles with 20 RBAC permissions"],
            ["Hall Ticket Issuance", "Manual CoE verification and paper admit cards", "Automated >=75% attendance gate + e-SANAD QR code"],
            ["Grievance Redressal", "Manual paper slips; no tracking ID", "UGC 2023-compliant GRI-Care with GRV-2026-XXXX IDs"],
            ["Notifications & AI", "Passive website notices; no assistant", "Live sync + local alerts + Telegram Bot + GRI-Sahayak AI"],
        ],
        col_widths=[1.4, 2.4, 2.5], font_size=9.0
    ))

    # 3.3 FEASIBILITY STUDY
    elems.append(add_h2(doc, "3.3 FEASIBILITY STUDY"))
    elems.append(add_p(doc,
        "A five-dimensional feasibility assessment was conducted to validate whether the GRI APP can be sustained technically, economically, "
        "operationally, on schedule, and within security/legal boundaries."))

    elems.append(add_h3(doc, "3.3.1 Technical Feasibility"))
    elems.append(add_p(doc,
        "The application is built on Flutter 3.x and Dart ^3.5.0 with the hardware-accelerated Impeller engine, compiling ahead-of-time to "
        "ARM64 native machine code. Supabase provides managed PostgreSQL 16, Auth, REST/RPC endpoints, and 15+ Row-Level Security (RLS) policies "
        "without custom server maintenance. Dual-tier local caching ensures budget Android devices (Android 8.0+ through Android 17 / API 37, "
        "verified on Samsung Galaxy A15) render lists smoothly at 60 FPS. Key technical risk: without live university ERP API credentials, "
        "cloud sync depends on Supabase configuration."))

    elems.append(add_h3(doc, "3.3.2 Economic Feasibility"))
    elems.append(add_p(doc,
        "All core tools—Flutter, Dart, Android Studio, PostgreSQL, Supabase client SDK, and qr_flutter—are open-source with zero licensing fees. "
        "Supabase's free tier supports initial pilot testing (500 MB database, 50,000 monthly active users, 2 GB bandwidth), though university-wide "
        "rollout across ~4,500 students and 350 faculty with heavy PDF storage would require upgrading to a paid Supabase Pro tier (~$25/month) or "
        "self-hosting PostgreSQL on campus servers. Compared to printing paper hall tickets, circulars, and manual grievance registers, the "
        "digital portal yields substantial recurring cost and time savings."))

    elems.append(add_h3(doc, "3.3.3 Operational Feasibility"))
    elems.append(add_p(doc,
        "Because over 95% of students already use Android smartphones, adoption friction is minimal. Bilingual English/Tamil support, a familiar "
        "bottom NavigationBar, and the GRI-Sahayak assistant reduce training needs. Faculty roll-call and admin dossier approvals mirror existing "
        "university workflows while eliminating paper handoffs. Operational adoption depends on official Registrar/CoE endorsement and periodic "
        "onboarding orientation."))

    elems.append(add_h3(doc, "3.3.4 Schedule Feasibility"))
    elems.append(add_p(doc,
        "Modular separation into models, providers, services, and screens enabled iterative delivery across four phases: "
        "(1) Core UI, Seed Catalog & Navigation; (2) Supabase Schema, RLS & Attendance Gating; (3) GRI-Sahayak AI, Document Certification & "
        "Telegram Bot Integration; and (4) Automated Testing (112 unit/widget tests) and Physical Device APK Deployment. All core development "
        "milestones completed within the MCA mini-project schedule."))

    elems.append(add_h3(doc, "3.3.5 Legal and Security Feasibility"))
    elems.append(add_p(doc,
        "The architecture incorporates @ruraluniv.ac.in email validation, Supabase RLS row isolation, credential redaction in "
        "ActivityLoggingService, and explicit user-initiated Telegram account linking. However, honest legal assessment notes that full "
        "institutional compliance with India's Digital Personal Data Protection (DPDP) Act and university IT governance requires formal "
        "Registrar approval, institutional privacy policy publication, and third-party security auditing prior to production launch."))

    elems.extend(add_styled_table(
        doc,
        ["Dimension", "Verdict", "Supporting Evidence", "Key Constraint / Risk"],
        [
            ["Technical", "Feasible", "Flutter AOT + Impeller + PostgreSQL 16 RLS verified on Android 17", "Requires live Supabase keys for cloud mode"],
            ["Economic", "Feasible", "100% open-source stack; $0 dev license cost", "Free-tier DB/bandwidth limits at full campus scale"],
            ["Operational", "Feasible", "Bilingual UI, intuitive roles, mirrors CoE/Dept workflows", "Needs official CoE/Registrar mandate for rollout"],
            ["Schedule", "Feasible", "All 46 screens, 6 migrations & 112 tests completed on time", "External ERP APIs remain out-of-scope deep links"],
            ["Legal & Security", "Conditionally Feasible", "RLS isolation, credential redaction, token-gated Telegram", "Formal DPDP & university IT audit needed pre-launch"],
        ],
        col_widths=[1.1, 1.1, 2.2, 1.9], font_size=9.0
    ))
    return elems


def build_chapter_7(doc):
    elems = []
    elems.extend(add_chapter_header(doc, 7, "SYSTEM TESTING", page_break=True))

    elems.append(add_h2(doc, "7.1 Introduction"))
    elems.append(add_p(doc,
        "System testing verifies that the GRI Official Mobile Application Portal satisfies its functional, security, and usability specifications "
        "under both automated test harnesses and physical Android hardware execution. Rather than relying on superficial manual checks, "
        "verification is structured around four focused testing methodologies—Unit Testing, Integration Testing, User Interface & Design System "
        "Testing, and System & Device Compatibility Testing—backed by 112 automated test cases and live Samsung Galaxy A15 deployment."))

    elems.append(add_h2(doc, "7.2 Testing Objectives & Environment"))
    elems.append(add_p(doc,
        "Testing aimed to: (1) confirm zero static analysis or type-safety defects; (2) validate state persistence across app restarts; "
        "(3) verify the 75% attendance gate for hall tickets and e-SANAD certificate verification; (4) confirm role-based authorization boundaries; "
        "and (5) validate UI layout, top bar legibility, and release APK execution on physical Android hardware. "
        "Automated static analysis and unit/widget tests ran on Windows 11 (x64) using Flutter 3.x / Dart ^3.5.0 with flutter_test and "
        "SharedPreferences.setMockInitialValues. Physical device testing ran on a Samsung Galaxy A15 (model SM A156E, device ID RZCX2175PPX, "
        "Android 17 / API 37, arm64) running the compiled 130.9 MB release APK (app-release.apk)."))

    elems.extend(add_figure(doc, "7_1_stlc.png",
                            "Figure 7.1: Software Testing Life Cycle (STLC) — GRI Mobile Portal", width_in=5.8))

    elems.append(add_h2(doc, "7.3 Unit Testing"))
    elems.append(add_p(doc,
        "Unit testing isolates individual data models, utility calculations, and service classes to verify deterministic behaviour without UI "
        "overhead. Three dedicated suites—test/models_and_resources_test.dart, test/activity_logging_service_test.dart, and "
        "test/telegram_service_and_models_test.dart—validate core domain invariants before higher-level integration runs."))
    elems.append(add_p(doc,
        "In AppActivityLog and ActivityLoggingService tests, every log entry is verified to serialize cleanly to Map and JSON formats, redact "
        "sensitive credentials (such as /login passwords) before storage, and queue events offline in SharedPreferences when cloud connectivity "
        "is unavailable. In Telegram service tests, deep-link token generation is verified to produce well-formed https://t.me/Gandhigram_rural_institutebot?start=link_ "
        "URLs, while UserModel and AcademicModels tests confirm attendance percentage arithmetic and role-permission lookups."))

    elems.append(add_h2(doc, "7.4 Integration Testing"))
    elems.append(add_p(doc,
        "Integration testing validates end-to-end interactions across GriProvider, LocalDataStoreService, DocumentCertificationService, "
        "SahayakKnowledgeEngine, and OfficialCatalogService. Implemented in test/integrity_and_intelligence_test.dart, "
        "test/rollcall_and_authorization_test.dart, and test/verified_content_test.dart, these tests exercise real multi-step institutional workflows."))
    elems.append(add_p(doc,
        "Restart-safety suites simulate full application restarts by re-instantiating GriProvider against persisted SharedPreferences storage, "
        "confirming that marked student attendance, admin-published circulars, and circular read-states survive across restarts and source refreshes. "
        "Authorization and eligibility suites verify that unapproved accounts remain gated behind ApplicationStatusScreen, hall tickets strictly "
        "enforce the 75% attendance threshold, registered e-SANAD codes return AUTHENTIC while fabricated codes are explicitly refused, and "
        "GRI-Sahayak AI refuses prompt-injection attempts while grounding answers in verified university records."))

    elems.extend(add_figure(doc, "7_2_system_testing_workflow.png",
                            "Figure 7.2: End-to-End System Testing Workflow", width_in=5.8))

    elems.append(add_h2(doc, "7.5 User Interface & Design System Testing"))
    elems.append(add_p(doc,
        "User interface and accessibility testing is automated across test/widget_test.dart, test/design_system_test.dart, and "
        "test/telegram_integration_screen_test.dart. Design system assertions verify that GriTypography assigns every text role across both light "
        "and dark themes, enforces a strict 10px minimum legibility floor, and mirrors button, input, dialog, bottom-sheet, and navigation-bar "
        "themes consistently. Shared primitives—including GriEmptyState, GriSectionHeader, and GriStatusBadge—are tested for Semantics labels "
        "and reduced-motion compliance."))
    elems.append(add_p(doc,
        "Widget tests pump full screens (HomeDashboardScreen, AboutGriHeritageScreen, GovernanceLeadershipScreen, SchoolsProgrammesHubScreen, "
        "DocumentVaultScreen, NotificationsCenterScreen, SettingsScreen, TelegramIntegrationScreen, and GriSplashScreen) under 1080x2400 viewports "
        "to confirm zero overflow errors and accurate state updates upon user taps. During physical device inspection, a top-bar micro-scaling "
        "issue caused by FittedBox in GriTopBar was identified, resolved by removing FittedBox and compacting the role pill, and re-verified."))

    elems.extend(add_figure(doc, "7_3_testing_architecture.png",
                            "Figure 7.3: System Testing Architecture & Validation Layers", width_in=5.8))

    elems.append(add_h2(doc, "7.6 System & Device Compatibility Testing"))
    elems.append(add_p(doc,
        "System and compatibility testing evaluates the complete compiled application on physical Android hardware. After achieving zero issues "
        "in flutter analyze and 112/112 passing cases in flutter test, a signed release build (flutter build apk --release) was compiled, "
        "producing a 130.9 MB binary with 98.4% MaterialIcons tree-shaking reduction."))
    elems.append(add_p(doc,
        "The release APK was streamed via ADB onto a Samsung Galaxy A15 (SM A156E, Android 17 / API 37, arm64) and launched directly into "
        "MainActivity. ADB logcat monitoring (PID 18316) confirmed immediate SurfaceView initialization, clean first-frame rendering, and zero "
        "runtime exceptions, while ADB screenshots verified top-bar legibility and dashboard layout. Formal multi-thousand concurrent user load "
        "testing against a live campus Supabase instance was not executed and is transparently recorded as NOT EXECUTED below."))

    elems.extend(add_figure(doc, "7_4_defect_lifecycle.png",
                            "Figure 7.4: Defect Life Cycle (Bug Tracking & Resolution Workflow)", width_in=5.8))

    elems.append(add_h2(doc, "7.7 Test Cases and Results"))
    elems.append(add_p(doc,
        "Table 7.1 summarizes the executed automated and physical-device test evidence, alongside honestly marked unexecuted external load checks:"))
    elems.append(add_p(doc, "Table 7.1: System Test Case Execution Results",
                       align=WD_ALIGN_PARAGRAPH.CENTER, size=10, bold=True, space_before=4, space_after=3, line_spacing=1.2))
    elems.extend(add_styled_table(
        doc,
        ["Test ID", "Module", "Test Scenario", "Expected Result", "Actual Result", "Status"],
        [
            ["TC-01", "Static Analysis", "Run flutter analyze across lib/ and test/", "Zero warnings or errors", "No issues found", "PASS"],
            ["TC-02", "Core Widgets", "Run widget_test.dart (Dashboard, Heritage, Splash, Settings, Notifications)", "All 17 widget assertions pass", "All widget tests passed", "PASS"],
            ["TC-03", "Design System", "Run design_system_test.dart (Typography, Themes, Primitives)", "Light/dark parity & >=10px floor", "All design tests passed", "PASS"],
            ["TC-04", "Auth & Roll-Call", "Run rollcall_and_authorization_test.dart", "Role gate & roll-call enforced", "All auth tests passed", "PASS"],
            ["TC-05", "AI & Document Cert", "Run integrity_and_intelligence_test.dart (Valid vs fabricated QR)", "Authentic accepted; fake refused", "Exact refusal & persistence verified", "PASS"],
            ["TC-06", "Telegram & Logging", "Run activity_logging_service_test.dart & telegram tests", "Passwords redacted; bot UI renders", "112/112 total suite passed", "PASS"],
            ["TC-07", "Top Bar UI (Device)", "Deploy release APK to Galaxy A15 & inspect top bar", "University title legible & unclipped", "Title clear; 0 logcat crashes", "PASS"],
            ["TC-08", "Cloud Load Test", "Simulate 4,500 concurrent users on live Supabase", "Sub-2s response under peak load", "Live campus load test not run", "NOT EXECUTED"],
        ],
        col_widths=[0.6, 1.0, 1.45, 1.25, 1.25, 0.75], font_size=8.3
    ))

    elems.append(add_h2(doc, "7.8 Conclusion"))
    elems.append(add_p(doc,
        "Across all four testing layers—Unit, Integration, UI/Design System, and Physical Device System Testing—automated verification "
        "(flutter analyze: 0 issues; flutter test: 112/112 passed) and Samsung Galaxy A15 deployment confirm that all implemented client modules, "
        "offline persistence layers, security guards, and UI layouts operate reliably."))
    return elems


def build_software_description(doc):
    elems = []
    elems.append(add_h2(doc, "4.3 SOFTWARE DESCRIPTION"))
    elems.append(add_p(doc,
        "The GRI Official Mobile Application Portal (gri_app) is built on a modern, open-source software stack combining Ahead-of-Time (AOT) "
        "compiled native mobile execution with cloud-backed relational persistence and on-device intelligence. This section describes each "
        "software environment, framework, library, and runtime engine integrated into the production codebase."))

    elems.append(add_h3(doc, "4.3.1 Android Studio & Android Gradle Build Toolchain"))
    elems.append(add_p(doc,
        "Android Studio serves as the primary Integrated Development Environment (IDE) for Android compilation, device profiling, and emulator "
        "debugging. The project uses Gradle with Android Gradle Plugin (AGP) 8.11.1, Kotlin 2.2.20, and Java Development Kit (JDK) 17 to "
        "package the Dart AOT binary and bundled institutional assets into a signed release APK (com.aistudio.grist.kxmpzq, 130.9 MB). "
        "Android Debug Bridge (ADB) automates streamed installation, force-stop restarts, logcat diagnostics, and physical device verification "
        "on Android hardware up to Android 17 (API 37)."))
    elems.append(add_p(doc,
        "In android/app/src/main/AndroidManifest.xml, the application declares the display label 'GRI', internet and network-state permissions "
        "for Supabase and ruraluniv.ac.in synchronization, and intent queries for HTTPS, tel:, and mailto: URL schemes so external portals, "
        "campus helplines, and official PDFs open cleanly in native Android handlers."))

    elems.append(add_h3(doc, "4.3.2 Dart 3.5 Programming Language"))
    elems.append(add_p(doc,
        "Dart (^3.5.0) is Google's client-optimized, strongly typed, object-oriented language powering all application logic, data models, and "
        "asynchronous services. Sound null-safety eliminates null-reference crashes at compile time across all 46 screens and 13 services. "
        "Dart's async/await concurrency model handles non-blocking network calls to Supabase and ruraluniv.ac.in, while dart:convert parses "
        "bundled JSON catalogs into strongly typed model classes (UserModel, CourseModel, OfficialDocument, GrievanceModel) without UI jank. "
        "Enumerations such as UserRole, AccountStatus, InstitutionalPermission, and NavigationTab enforce compile-time exhaustive switch checks."))

    elems.append(add_h3(doc, "4.3.3 Flutter 3.x Framework & Impeller Rendering Engine"))
    elems.append(add_p(doc,
        "Flutter 3.x provides the declarative Material 3 UI framework. Rather than wrapping web views or bridging OEM widgets at runtime, "
        "Flutter compiles Dart to native ARM64 machine code and renders every pixel through the hardware-accelerated Impeller graphics engine. "
        "Impeller pre-compiles vertex and fragment shaders at build time, eliminating first-frame shader compilation stutter when scrolling "
        "through 309 catalog routes or 595+ statutory documents. Release builds also apply icon tree-shaking, reducing MaterialIcons-Regular.otf "
        "from 1.64 MB to 26.8 KB (a 98.4% reduction). Visual consistency is governed by the Gandhian Design System in lib/utils/ (GriColors, "
        "GriTypography, GriMetrics, GriMotion), supporting light/dark parity, 48dp touch targets, and reduced-motion preferences."))
    elems.append(add_p(doc,
        "Shared UI primitives in lib/widgets/gri_primitives.dart (GriEmptyState, GriSectionHeader, GriStatusBadge, GriSkeleton) standardize "
        "empty states, loading shimmers, and semantic status badges across all screens, while GriTopBar in lib/widgets/gri_top_bar.dart "
        "provides single-tap access to the navigation drawer, universal search, live unread notifications, and active role switcher."))

    elems.append(add_h3(doc, "4.3.4 Provider State Management (provider ^6.1.2)"))
    elems.append(add_p(doc,
        "Application state is orchestrated reactively using the provider package (^6.1.2) built around ChangeNotifier. A centralized controller, "
        "GriProvider (lib/providers/gri_provider.dart), maintains the active user profile, currentRole, AccountStatus, NavigationTab selection, "
        "enrolled courses, attendance totals, notifications unread count, and modal states. Widgets subscribe selectively via context.watch and "
        "dispatch mutations via context.read, ensuring deterministic UI updates across all tabs whenever a role switches or attendance is marked."))

    elems.append(add_h3(doc, "4.3.5 Supabase Cloud Backend & PostgreSQL 16 (supabase_flutter ^2.8.0)"))
    elems.append(add_p(doc,
        "Supabase serves as the managed open-source cloud backend built on PostgreSQL 16. Through supabase_flutter (^2.8.0), the app connects to "
        "PostgREST endpoints, Supabase Auth, and PostgreSQL Row-Level Security (RLS) policies defined across six migration scripts in "
        "supabase/migrations/. Thirty-two relational tables store user dossiers, audit logs, student courses, attendance registers, grievances, "
        "faculty leaves, circulars, certificate digests, and Telegram connections. RLS enforces row-level isolation so students can only read "
        "their own records while approved faculty and administrators manage departmental and campus-wide workflows."))
    elems.append(add_p(doc,
        "The six SQL migrations progress chronologically from core schema initialization (20261004000000_init_gri_cloud.sql) and official content "
        "tables (20261004010000_gri_official_content.sql) to document certificates and registration applications (20261028000000), RLS policy "
        "hardening (20261028010000), faculty attendance registers (20261028120000), and Telegram/activity synchronization (20261113000000)."))

    elems.append(add_h3(doc, "4.3.6 Dual-Tier Local Persistence & Offline Seed Cache (shared_preferences ^2.3.2)"))
    elems.append(add_p(doc,
        "To guarantee uninterrupted operation in rural 2G/3G blind spots, the application uses a dual-tier offline architecture. At startup, "
        "SeedDataService and OfficialCatalogService hydrate bundled JSON catalogs (8 Schools, 30+ departments, 309 routes, 595+ document records, "
        "and bus timetables) directly into memory. Simultaneously, LocalDataStoreService persists mutable state—attendance marks, circular "
        "read-states, submitted grievances, theme settings, and pending activity logs—inside SharedPreferences (^2.3.2) so data survives app restarts."))
    elems.append(add_p(doc,
        "Whenever network connectivity is restored, GriProvider triggers background reconciliation: locally queued activity logs drain to "
        "Supabase, and OfficialWebSyncService refreshes live circulars without overwriting user-specific read states or locally marked roll-call "
        "entries. In SettingsScreen, users can also inspect cache status or execute a confirmed Reset Vault Data action to restore baseline seed state."))

    elems.append(add_h3(doc, "4.3.7 Cryptographic QR & Document Certification (qr_flutter ^4.1.0)"))
    elems.append(add_p(doc,
        "Tamper-evident credential verification is implemented using qr_flutter (^4.1.0) and DocumentCertificationService. When a student meets "
        "the statutory >= 75% aggregate attendance threshold, HallTicketModal generates an ISO/IEC 18004-compliant vector QR code encoding the "
        "registration number, examination center code, and e-SANAD verification token. OfficialDocumentCenterScreen also validates certificate "
        "codes against registered digests, explicitly refusing fabricated or unregistered verification codes."))
    elems.append(add_p(doc,
        "Because QrImageView renders vector modules directly on the Skia/Impeller canvas without downloading external raster images, hall tickets "
        "remain scannable even when the student's phone is completely offline at the examination hall entrance."))

    elems.append(add_h3(doc, "4.3.8 On-Device AI & Grounded Retrieval (GRI-Sahayak)"))
    elems.append(add_p(doc,
        "SahayakKnowledgeEngine and OfficialRagService implement an on-device Retrieval-Augmented Generation (RAG) pipeline without external "
        "paid LLM dependencies. Student queries pass through a prompt-injection guard, match against indexed institutional regulations, admissions "
        "rules, fee schedules, and campus contacts, and return grounded responses tagged with confidence scores and clickable source citations."))
    elems.append(add_p(doc,
        "In AskGriAiScreen, each response renders a grounding badge and source chip list so students and faculty can inspect the exact university "
        "circular or departmental record backing the answer."))

    elems.append(add_h3(doc, "4.3.9 Telegram Bot API & Activity Telemetry"))
    elems.append(add_p(doc,
        "TelegramBotService integrates the mobile app with @Gandhigram_rural_institutebot using time-bound deep-link tokens stored in "
        "telegram_link_tokens. Users manage two-way message history and notification channel preferences in TelegramIntegrationScreen. "
        "ActivityLoggingService records authentication, role-switching, and bot events, automatically redacting passwords before queuing "
        "offline telemetry to SharedPreferences and draining logs to Supabase app_activity_logs."))
    elems.append(add_p(doc,
        "Role-based gating inside Telegram mirrors the app's AccountStatus rules: unauthenticated Telegram users can only invoke public help "
        "commands, whereas verified /login sessions unlock student attendance summaries, circular feeds, and faculty/admin notices."))

    elems.append(add_h3(doc, "4.3.10 Networking, Notifications, Formatting & Testing Toolchain"))
    elems.append(add_p(doc,
        "Additional production dependencies include http (^1.2.2) for OfficialWebSyncService live notice scraping from ruraluniv.ac.in, "
        "url_launcher (^6.3.0) for deep linking to Samarth ERP, DigiLocker APAAR, and PDFs, flutter_local_notifications (17.2.3) for on-device "
        "circular alerts, and intl (^0.19.0) for localized date/time formatting. Code quality and verification rely on flutter_lints (^4.0.0) "
        "for static analysis and flutter_test for automated unit, widget, and integration testing (112 test cases across 9 test suites)."))
    elems.append(add_p(doc,
        "The project's automated test suite spans nine dedicated files in test/: activity_logging_service_test.dart, design_system_test.dart, "
        "integrity_and_intelligence_test.dart, models_and_resources_test.dart, rollcall_and_authorization_test.dart, "
        "telegram_integration_screen_test.dart, telegram_service_and_models_test.dart, verified_content_test.dart, and widget_test.dart."))
    elems.append(add_p(doc,
        "Table 4.3 summarizes the complete software environment, package versions, and architectural roles verified against pubspec.yaml and "
        "the project's Gradle build files."))
    elems.append(add_p(doc, "Table 4.3: Software Component & Package Matrix",
                       align=WD_ALIGN_PARAGRAPH.CENTER, size=10, bold=True, space_before=4, space_after=3, line_spacing=1.2))

    elems.extend(add_styled_table(
        doc,
        ["Software / Package", "Version", "Category", "Primary Role in GRI APP"],
        [
            ["Android Studio / AGP / JDK", "AGP 8.11.1 / JDK 17", "Build & IDE", "APK compilation, ADB deployment, AVD & physical device debugging"],
            ["Dart SDK", "^3.5.0", "Language", "Sound null-safe business logic, models, and async streams"],
            ["Flutter + Impeller", "3.x (Material 3)", "UI Engine", "60fps AOT native Android rendering and Gandhian Design System"],
            ["provider", "^6.1.2", "State Mgmt", "Reactive ChangeNotifier orchestration via GriProvider"],
            ["supabase_flutter", "^2.8.0", "Cloud Backend", "PostgreSQL 16 REST, Auth, and 15+ RLS security policies"],
            ["shared_preferences", "^2.3.2", "Local Vault", "Restart-safe offline persistence for student/admin state"],
            ["qr_flutter", "^4.1.0", "Verification", "Vector ISO/IEC 18004 QR codes for hall tickets & certificates"],
            ["flutter_local_notifications", "17.2.3", "Notifications", "Local Android status-bar alerts for official circulars"],
            ["http / url_launcher / intl", "^1.2.2 / ^6.3.0 / ^0.19.0", "Utilities", "Web sync scraping, external portal links, date formatting"],
            ["flutter_test / flutter_lints", "SDK / ^4.0.0", "QA & Testing", "112 automated unit/widget tests and static lint checks"],
        ],
        col_widths=[1.65, 1.15, 0.95, 2.55], font_size=8.4
    ))
    return elems


def build_chapter_11(doc):
    elems = []
    elems.extend(add_chapter_header(doc, 11, "BIBLIOGRAPHY", page_break=True))

    elems.append(add_h2(doc, "11.1 BOOKS"))
    elems.append(add_p(doc,
        "Format: Book Name, Edition, Author Name, Year of Publication, Publisher.",
        size=10.5, italic=True, space_after=6))
    books = [
        "Software Engineering, 10th Edition, Ian Sommerville, 2016, Pearson Education.",
        "Software Engineering: A Practitioner's Approach, 9th Edition, Roger S. Pressman and Bruce R. Maxim, 2020, McGraw-Hill Education.",
        "Fundamentals of Software Engineering, 5th Edition, Rajib Mall, 2018, PHI Learning.",
        "Database System Concepts, 7th Edition, Abraham Silberschatz, Henry F. Korth, and S. Sudarshan, 2019, McGraw-Hill Education.",
        "Fundamentals of Database Systems, 7th Edition, Ramez Elmasri and Shamkant B. Navathe, 2016, Pearson Education.",
        "The Art of Software Testing, 3rd Edition, Glenford J. Myers, Corey Sandler, and Tom Badgett, 2011, John Wiley & Sons.",
    ]
    # Ensure numbered book entries in 11.1 don't get indented if already formatted cleanly, or keep them flush left/hanging
    for idx_b, b in enumerate(books, 1):
        elems.append(add_p(doc, f"{idx_b}. {b}", align=WD_ALIGN_PARAGRAPH.LEFT, size=11.0, space_after=5, line_spacing=1.5, first_line_indent=None))

    elems.append(add_h2(doc, "11.2 WEBSITES & ONLINE LINKS"))
    links = [
        ("The Gandhigram Rural Institute (Official Portal)", "https://www.ruraluniv.ac.in/"),
        ("GRI Mobile Application Source Repository (GitHub)", "https://github.com/vijaymahes9080/gri_android_stdio_structure"),
        ("Flutter Official Documentation & Impeller Guide", "https://docs.flutter.dev/"),
        ("Dart 3.5 Language Documentation", "https://dart.dev/guides"),
        ("Supabase Architecture & Row-Level Security Docs", "https://supabase.com/docs"),
        ("PostgreSQL 16 Official Documentation", "https://www.postgresql.org/docs/16/"),
        ("University Grants Commission (UGC Grievance Regulations 2023)", "https://www.ugc.gov.in/"),
        ("MEA e-SANAD Electronic Verification Portal", "https://esanad.nic.in/"),
        ("W3C Web Content Accessibility Guidelines (WCAG 2.2)", "https://www.w3.org/TR/WCAG22/"),
    ]
    for title, url in links:
        elems.append(add_bullet(doc, title, url, size=11.0))
    return elems


def replace_range(doc, start_idx, end_idx_exclusive, new_elements):
    start_el = doc.paragraphs[start_idx]._element
    end_el = doc.paragraphs[end_idx_exclusive]._element

    # Collect all sibling elements (paragraphs and tables) from start_el up to (not including) end_el
    to_remove = []
    cur = start_el
    while cur is not None and cur is not end_el:
        to_remove.append(cur)
        cur = cur.getnext()

    for el in new_elements:
        elem = el._element if hasattr(el, '_element') else el._tbl
        end_el.addprevious(elem)

    for old in to_remove:
        parent = old.getparent()
        if parent is not None:
            parent.remove(old)


def main():
    doc = docx.Document(DOCX_PATH)

    # Identify exact paragraph indices by marker text
    idx = {}
    for i, p in enumerate(doc.paragraphs):
        t = p.text.strip()
        if t in ['CHAPTER 1', 'CHAPTER 2', 'CHAPTER 3', 'CHAPTER 4', '4.3 SOFTWARE DESCRIPTION', 'CHAPTER 5', 'CHAPTER 7', 'CHAPTER 8', 'CHAPTER 11', 'ONLINE PROJECT REPOSITORIES & DEPLOYMENTS']:
            idx[t] = i
    print("Found markers:", idx)

    ch1 = build_chapter_1(doc)
    ch2 = build_chapter_2(doc)
    ch3 = build_chapter_3(doc)
    sw_desc = build_software_description(doc)
    ch7 = build_chapter_7(doc)
    ch11 = build_chapter_11(doc)

    # Apply replacements in reverse document order so indices stay valid!
    replace_range(doc, idx['CHAPTER 11'], idx['ONLINE PROJECT REPOSITORIES & DEPLOYMENTS'], ch11)
    replace_range(doc, idx['CHAPTER 7'], idx['CHAPTER 8'], ch7)
    replace_range(doc, idx['4.3 SOFTWARE DESCRIPTION'], idx['CHAPTER 5'], sw_desc)
    replace_range(doc, idx['CHAPTER 3'], idx['CHAPTER 4'], ch3)
    replace_range(doc, idx['CHAPTER 2'], idx['CHAPTER 3'], ch2)
    replace_range(doc, idx['CHAPTER 1'], idx['CHAPTER 2'], ch1)

    # Fix minor typos in preserved sections without altering layout
    for p in doc.paragraphs:
        for r in p.runs:
            if 'EXAMINAR' in r.text:
                r.text = r.text.replace('EXAMINAR', 'EXAMINER')
            if 'fifteen cohesive functional modules' in r.text:
                r.text = r.text.replace('fifteen cohesive functional modules', 'sixteen cohesive functional modules')

    doc.save(DOCX_PATH)
    print("Successfully updated:", DOCX_PATH)


if __name__ == "__main__":
    main()
