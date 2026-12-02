import os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.patches as patches
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

OUT_DIR = r"d:\current project\gri\document\diagrams"
os.makedirs(OUT_DIR, exist_ok=True)

# Light-locked academic palette
BG = "#FFFFFF"
BORDER_DARK = "#1E293B"
NAVY = "#1E3A8A"
FOREST = "#1B5E20"
TEAL = "#0F766E"
AMBER = "#B45309"
CRIMSON = "#B91C1C"
SLATE_FILL = "#F8FAFC"
BLUE_FILL = "#EFF6FF"
GREEN_FILL = "#F0FDF4"
AMBER_FILL = "#FFFBEB"
RED_FILL = "#FEF2F2"
TEAL_FILL = "#F0FDFA"
TEXT_DARK = "#0F172A"
TEXT_MUTED = "#475569"


def new_fig(w=11, h=6.2, title=""):
    fig, ax = plt.subplots(figsize=(w, h), dpi=300)
    fig.patch.set_facecolor(BG)
    ax.set_facecolor(BG)
    ax.set_xlim(0, 100)
    ax.set_ylim(0, 100)
    ax.axis("off")
    if title:
        ax.text(50, 96, title, ha="center", va="top", fontsize=12.5,
                fontweight="bold", color=TEXT_DARK, family="DejaVu Sans")
    return fig, ax


def box(ax, x, y, w, h, title, subtitle="", fc=SLATE_FILL, ec=BORDER_DARK,
        tc=TEXT_DARK, lw=1.4, fs=9.5, sub_fs=7.8, radius=1.5):
    p = FancyBboxPatch((x, y), w, h,
                       boxstyle=f"round,pad=0.3,rounding_size={radius}",
                       facecolor=fc, edgecolor=ec, linewidth=lw, zorder=3)
    ax.add_patch(p)
    cx, cy = x + w / 2, y + h / 2
    if subtitle:
        t_lines = title.count("\n") + 1
        s_lines = subtitle.count("\n") + 1
        t_offset = h * (0.24 if t_lines > 1 else 0.16)
        s_offset = h * (0.24 if s_lines > 1 or t_lines > 1 else 0.18)
        ax.text(cx, cy + t_offset, title, ha="center", va="center",
                fontsize=fs, fontweight="bold", color=tc, family="DejaVu Sans", zorder=4)
        ax.text(cx, cy - s_offset, subtitle, ha="center", va="center",
                fontsize=sub_fs, color=TEXT_MUTED, family="DejaVu Sans", zorder=4)
    else:
        ax.text(cx, cy, title, ha="center", va="center",
                fontsize=fs, fontweight="bold", color=tc, family="DejaVu Sans", zorder=4)


def arrow(ax, x1, y1, x2, y2, label="", color=BORDER_DARK, lw=1.3,
          rad=0.0, lpos=(0, 0), fs=7.5, ls="-"):
    arr = FancyArrowPatch((x1, y1), (x2, y2),
                          connectionstyle=f"arc3,rad={rad}",
                          arrowstyle="-|>,head_length=6,head_width=3.5",
                          color=color, linewidth=lw, linestyle=ls, zorder=2)
    ax.add_patch(arr)
    if label:
        mx = (x1 + x2) / 2 + lpos[0]
        my = (y1 + y2) / 2 + lpos[1]
        ax.text(mx, my, label, ha="center", va="center", fontsize=fs,
                color=color, fontweight="semibold", family="DejaVu Sans",
                bbox=dict(boxstyle="round,pad=0.18", facecolor=BG, edgecolor="none", alpha=0.9),
                zorder=5)


def save(fig, name):
    path = os.path.join(OUT_DIR, name)
    fig.savefig(path, dpi=300, bbox_inches="tight", facecolor=BG, pad_inches=0.18)
    plt.close(fig)
    print("Saved:", path)


# ---------------------------------------------------------
# 3.1 Existing System Architecture
# ---------------------------------------------------------
def gen_3_1():
    fig, ax = new_fig(11, 6.0, "Existing Institutional Digital & Administrative Architecture (ruraluniv.ac.in)")
    box(ax, 4, 72, 22, 14, "Students & Scholars", "Rural Dindigul / Madurai\n2G/3G Mobile Devices", BLUE_FILL, NAVY, NAVY)
    box(ax, 4, 46, 22, 14, "Faculty & Staff", "Departmental Desks\nManual Attendance Registers", BLUE_FILL, NAVY, NAVY)
    box(ax, 4, 20, 22, 14, "CoE & Admin Office", "Paper Dossiers, Stamp\nVerification & Noticeboards", BLUE_FILL, NAVY, NAVY)

    box(ax, 38, 66, 28, 20, "Legacy Web Portal", "ruraluniv.ac.in (Monolithic PHP)\nFixed 1000px+ Desktop Tables\nNo Mobile Viewport / No Offline Cache", RED_FILL, CRIMSON, CRIMSON)
    box(ax, 38, 38, 28, 18, "Unindexed PDF Vault", "~600 Statutory PDFs\nNested Directory Paths\nNo Full-Text Search or Tagging", AMBER_FILL, AMBER, AMBER)
    box(ax, 38, 12, 28, 18, "Manual Paper Workflows", "Physical Hall Tickets & Leave\nPaper Grievance Slips (No Tracking)\nIn-Person Attendance Verification", RED_FILL, CRIMSON, CRIMSON)

    box(ax, 76, 62, 20, 20, "Isolated Web Server", "Single-Point Failure\nDNS / Power Outages\nNo Push Notifications", SLATE_FILL, BORDER_DARK)
    box(ax, 76, 22, 20, 24, "Physical Filing Cabinets", "Departmental Ledgers\nManual Noticeboards\nHigh Administrative Latency", SLATE_FILL, BORDER_DARK)

    arrow(ax, 26, 79, 38, 76, "HTTP (Slow/Fails)", CRIMSON, lpos=(0, 3))
    arrow(ax, 26, 73, 38, 49, "Manual Hunt", AMBER, lpos=(-1, 3))
    arrow(ax, 26, 53, 38, 24, "Paper Registers", AMBER, lpos=(-2, -3))
    arrow(ax, 26, 27, 38, 21, "Physical Queues", CRIMSON, lpos=(0, -3))
    arrow(ax, 66, 76, 76, 72, "Coupled PHP", BORDER_DARK)
    arrow(ax, 66, 47, 76, 66, "Static Files", BORDER_DARK)
    arrow(ax, 66, 21, 76, 32, "Manual Archive", BORDER_DARK)
    save(fig, "3_1_existing_system_architecture.png")


# ---------------------------------------------------------
# 3.2 Existing Workflow
# ---------------------------------------------------------
def gen_3_2():
    fig, ax = new_fig(11, 5.2, "Existing Student-Service & Academic Information Workflow")
    steps = [
        ("1. Information\nNeed", "Circular, Syllabus,\nAttendance or Ticket", BLUE_FILL, NAVY),
        ("2. Desktop Web\nCheck", "Open ruraluniv.ac.in\non Mobile Browser", AMBER_FILL, AMBER),
        ("3. Connectivity /\nLayout Issue", "Horizontal Scroll,\nTimeout or Broken Link", RED_FILL, CRIMSON),
        ("4. Physical\nCampus Visit", "Rural Commute to\nCoE / Dept Office", RED_FILL, CRIMSON),
        ("5. Manual Queue\n& Paper", "Register Lookup &\nPhysical Stamp / Slip", AMBER_FILL, AMBER),
        ("6. Delayed\nOutcome", "Hours Lost; No Digital\nTracking or Receipt", SLATE_FILL, BORDER_DARK),
    ]
    xs = [2.5, 18.8, 35.1, 51.4, 67.7, 84.0]
    for idx, (t, s, fc, ec) in enumerate(steps):
        y = 52 if idx % 2 == 0 else 24
        box(ax, xs[idx], y, 14.0, 24, t, s, fc, ec, ec, fs=7.8, sub_fs=6.8)
        if idx < len(steps) - 1:
            y_next = 52 if (idx + 1) % 2 == 0 else 24
            arrow(ax, xs[idx] + 14.0, y + 12, xs[idx + 1], y_next + 12, color=BORDER_DARK)
    ax.text(50, 9, "Bottleneck: Fragmented channels + zero offline availability force physical travel for routine academic queries.",
            ha="center", va="center", fontsize=8.8, style="italic", color=CRIMSON, family="DejaVu Sans")
    save(fig, "3_2_existing_workflow.png")


# ---------------------------------------------------------
# 3.3 Proposed System Architecture
# ---------------------------------------------------------
def gen_3_3():
    fig, ax = new_fig(11, 6.4, "Proposed Unified GRI Mobile Application Architecture (5-Tier Design)")
    # Tier 1
    box(ax, 5, 76, 90, 13, "Tier 1: Presentation & Accessibility Layer (Flutter 3.x / Impeller Engine)",
        "46 Native Screens | Bilingual English & Tamil | Gandhian Palette | WCAG 2.2 AA Contrast & Semantics",
        GREEN_FILL, FOREST, FOREST)
    # Tier 2
    box(ax, 5, 58, 90, 12, "Tier 2: Reactive State Orchestration Layer (Provider / GriProvider)",
        "10 Institutional Roles | AccountStatus Gating | NavigationTab Routing | Theme & Text-Scale State",
        BLUE_FILL, NAVY, NAVY)
    # Tier 3
    box(ax, 5, 39, 90, 13, "Tier 3: Domain & Intelligence Services Layer",
        "SahayakKnowledgeEngine + OfficialRagService | DocumentCertificationService (e-SANAD QR)\nOfficialWebSyncService (SHA-256) | ActivityLoggingService | TelegramBotService",
        TEAL_FILL, TEAL, TEAL)
    # Tier 4
    box(ax, 5, 20, 43, 13, "Tier 4A: On-Device Offline Vault",
        "SeedDataService + LocalDataStoreService\nSharedPreferences + Bundled JSON/PDF Assets",
        AMBER_FILL, AMBER, AMBER)
    box(ax, 52, 20, 43, 13, "Tier 4B: Supabase Cloud Backend",
        "PostgreSQL 16 (32 Tables) + 15+ RLS Policies\nAuth, Audit Logs & Activity Sync",
        BLUE_FILL, NAVY, NAVY)
    # Tier 5
    box(ax, 5, 4, 90, 10, "Tier 5: Institutional & National Gateways",
        "ruraluniv.ac.in Live Sync  |  Telegram Bot (@Gandhigram_rural_institutebot)  |  Samarth ERP  |  DigiLocker APAAR  |  e-SANAD",
        SLATE_FILL, BORDER_DARK, TEXT_DARK)

    arrow(ax, 50, 76, 50, 70, "")
    arrow(ax, 50, 58, 50, 52, "")
    arrow(ax, 27, 39, 27, 33, "Offline-First Read/Write", AMBER, lpos=(-11, 0))
    arrow(ax, 73, 39, 73, 33, "HTTPS / RLS Sync", NAVY, lpos=(10, 0))
    arrow(ax, 27, 20, 27, 14, "")
    arrow(ax, 73, 20, 73, 14, "")
    save(fig, "3_3_proposed_system_architecture.png")


# ---------------------------------------------------------
# 3.4 Level-0 DFD (Context Diagram)
# ---------------------------------------------------------
def gen_3_4():
    fig, ax = new_fig(11, 6.0, "Level-0 Context Data Flow Diagram (DFD)")
    # Central process
    circle = patches.Circle((50, 50), 17, facecolor=GREEN_FILL, edgecolor=FOREST, linewidth=2.0, zorder=3)
    ax.add_patch(circle)
    ax.text(50, 53, "0.0\nGRI Official Mobile\nApplication Portal", ha="center", va="center",
            fontsize=10, fontweight="bold", color=FOREST, family="DejaVu Sans", zorder=4)
    ax.text(50, 42, "(Flutter + Supabase + AI)", ha="center", va="center",
            fontsize=8, color=TEXT_MUTED, family="DejaVu Sans", zorder=4)

    box(ax, 4, 72, 22, 13, "Student / Scholar", "External Entity", BLUE_FILL, NAVY, NAVY)
    box(ax, 4, 15, 22, 13, "Faculty / Staff", "External Entity", BLUE_FILL, NAVY, NAVY)
    box(ax, 74, 72, 22, 13, "Admin / CoE Staff", "External Entity", AMBER_FILL, AMBER, AMBER)
    box(ax, 74, 15, 22, 13, "External Systems", "Supabase, Telegram Bot,\nruraluniv.ac.in, e-SANAD", TEAL_FILL, TEAL, TEAL)

    arrow(ax, 26, 78, 37, 61, "Registration, Queries,\nGrievances", NAVY, rad=-0.12, lpos=(3, 1))
    arrow(ax, 34, 55, 24, 72, "Hall Ticket, Attendance,\nNotices, AI Answers", FOREST, rad=-0.12, lpos=(-8, -6))

    arrow(ax, 26, 23, 35, 40, "Roll-Call Attendance,\nLeave Requests", NAVY, rad=0.12, lpos=(-6, 5))
    arrow(ax, 38, 35, 26, 17, "Class Rosters, Circulars", FOREST, rad=0.12, lpos=(2, -6))

    arrow(ax, 74, 78, 63, 61, "Dossier Approvals,\nCircular Broadcasts", AMBER, rad=0.12, lpos=(-3, 1))
    arrow(ax, 66, 55, 76, 72, "Audit Logs, Pending\nApplications", FOREST, rad=0.12, lpos=(8, -6))

    arrow(ax, 64, 40, 74, 24, "RLS Queries, Bot\nDispatch, SHA-256 Sync", TEAL, rad=-0.12, lpos=(5, 5))
    arrow(ax, 74, 17, 61, 35, "Verified Cloud Data,\nLive Notices", BORDER_DARK, rad=-0.12, lpos=(-3, -6))
    save(fig, "3_4_level0_dfd.png")


# ---------------------------------------------------------
# 3.5 Level-1 DFD
# ---------------------------------------------------------
def gen_3_5():
    fig, ax = new_fig(11, 6.4, "Level-1 Data Flow Diagram — Functional Decomposition")
    # External entities
    box(ax, 3, 73, 15, 11, "Student", "", BLUE_FILL, NAVY, NAVY)
    box(ax, 3, 44, 15, 11, "Faculty", "", BLUE_FILL, NAVY, NAVY)
    box(ax, 3, 15, 15, 11, "Admin / CoE", "", AMBER_FILL, AMBER, AMBER)

    # Processes
    box(ax, 28, 74, 22, 13, "1.0 Auth & RBAC", "Registration Wizard &\nRole Switcher", GREEN_FILL, FOREST, FOREST, fs=9.0, sub_fs=7.3)
    box(ax, 28, 51, 22, 14, "2.0 Academics &\nAttendance Gate", "75% Check & Roll-Call", GREEN_FILL, FOREST, FOREST, fs=8.8, sub_fs=7.3)
    box(ax, 28, 28, 22, 14, "3.0 Hall Ticket &\nGRI-Care", "e-SANAD QR & Ticket", GREEN_FILL, FOREST, FOREST, fs=8.8, sub_fs=7.3)
    box(ax, 28, 5, 22, 14, "4.0 Sahayak AI &\nTelegram Sync", "On-Device RAG & Bot", TEAL_FILL, TEAL, TEAL, fs=8.8, sub_fs=7.3)

    # Data Stores
    box(ax, 65, 75, 31, 10, "D1: user_profiles & audit_logs", "Supabase + Local Vault", SLATE_FILL, BORDER_DARK, fs=8.5, sub_fs=7.3)
    box(ax, 65, 53, 31, 10, "D2: courses & attendance_registers", "Offline Seed + Cloud Sync", SLATE_FILL, BORDER_DARK, fs=8.3, sub_fs=7.3)
    box(ax, 65, 30, 31, 10, "D3: grievances & certificates", "Document Certification Store", SLATE_FILL, BORDER_DARK, fs=8.5, sub_fs=7.3)
    box(ax, 65, 7, 31, 10, "D4: circulars & telegram_messages", "Web Sync + Bot Ledger", SLATE_FILL, BORDER_DARK, fs=8.3, sub_fs=7.3)

    arrow(ax, 18, 80, 28, 80, "Credentials", NAVY, lpos=(0, 3.2), fs=7.2)
    arrow(ax, 18, 75, 28, 61, "Course View", NAVY, lpos=(-1, 2.5), fs=7.2)
    arrow(ax, 18, 50, 28, 56, "Mark Roll", NAVY, lpos=(-1, 3.2), fs=7.2)
    arrow(ax, 18, 24, 28, 76, "Approve Role", AMBER, rad=-0.12, lpos=(-4, -2), fs=7.2)
    arrow(ax, 18, 18, 28, 12, "Broadcast", AMBER, lpos=(0, -3.2), fs=7.2)
    arrow(ax, 18, 73, 28, 36, "Grievance", NAVY, rad=0.14, lpos=(1, -4), fs=7.2)

    arrow(ax, 50, 80, 65, 80, "Profile / Role", BORDER_DARK, lpos=(0, 3))
    arrow(ax, 50, 58, 65, 58, "Attendance %", BORDER_DARK, lpos=(0, 3))
    arrow(ax, 50, 35, 65, 35, "QR Hash / Ticket", BORDER_DARK, lpos=(0, 3))
    arrow(ax, 50, 12, 65, 12, "RAG / Bot Log", BORDER_DARK, lpos=(0, 3))
    arrow(ax, 39, 51, 39, 42, "Eligibility >=75%", FOREST, lpos=(9, 0))
    save(fig, "3_5_level1_dfd.png")


# ---------------------------------------------------------
# 3.6 Module Interaction Diagram
# ---------------------------------------------------------
def gen_3_6():
    fig, ax = new_fig(11, 6.2, "Module Interaction Diagram (Verified Codebase Architecture)")
    box(ax, 36, 42, 28, 16, "GriProvider (ChangeNotifier)", "Central State Machine & Navigation\nlib/providers/gri_provider.dart", GREEN_FILL, FOREST, FOREST)

    box(ax, 4, 72, 24, 13, "UI Screens & Modals", "46 Screens (Home, Academics,\nHallTicket, GRI-Care, AI, Bot)", BLUE_FILL, NAVY, NAVY)
    box(ax, 38, 74, 24, 12, "Seed & Local Store", "SeedDataService\nLocalDataStoreService", AMBER_FILL, AMBER, AMBER)
    box(ax, 72, 72, 24, 13, "SupabaseService", "PostgreSQL 16 + RLS\nCloud Mirror & Auth", BLUE_FILL, NAVY, NAVY)

    box(ax, 4, 12, 26, 14, "SahayakKnowledgeEngine", "& OfficialRagService\nOn-Device Grounded Q&A", TEAL_FILL, TEAL, TEAL)
    box(ax, 37, 12, 26, 14, "DocumentCertification", "& OfficialWebSyncService\ne-SANAD QR & SHA-256 Sync", TEAL_FILL, TEAL, TEAL)
    box(ax, 70, 12, 26, 14, "TelegramBotService", "& ActivityLoggingService\nBot Commands & Audit Drain", TEAL_FILL, TEAL, TEAL)

    arrow(ax, 28, 76, 40, 58, "Dispatch Actions", NAVY, lpos=(-4, 3))
    arrow(ax, 36, 54, 22, 72, "NotifyListeners", FOREST, rad=0.15, lpos=(-6, -3))
    arrow(ax, 50, 58, 50, 74, "Hydrate / Persist", AMBER, lpos=(9, 0))
    arrow(ax, 64, 54, 78, 72, "Sync Cloud", NAVY, lpos=(5, -2))
    arrow(ax, 42, 42, 20, 26, "Ask GRI", TEAL, lpos=(-6, 2))
    arrow(ax, 50, 42, 50, 26, "Verify / Sync", TEAL, lpos=(7, 0))
    arrow(ax, 58, 42, 80, 26, "Link / Log Event", TEAL, lpos=(6, 2))
    save(fig, "3_6_module_interaction.png")


# ---------------------------------------------------------
# 7.1 Software Testing Life Cycle (STLC)
# ---------------------------------------------------------
def gen_7_1():
    fig, ax = new_fig(11, 5.4, "Software Testing Life Cycle (STLC) — GRI Mobile Portal")
    row1 = [
        ("1. Requirement\nAnalysis", "Review FRs, 75% Gate,\nRLS & Role Specs"),
        ("2. Test\nPlanning", "Scope, Tools (flutter test),\nDevice Matrix"),
        ("3. Test Case\nDesign", "Unit, Widget, Integration\n& Manual Scenarios"),
        ("4. Test Env.\nSetup", "Dart VM, MockPrefs &\nGalaxy A15 (API 37)"),
    ]
    row2 = [
        ("8. Test\nClosure", "112/112 Pass Summary\n& Release Sign-Off"),
        ("7. Retesting", "Re-run Suite After\nTop Bar / Lint Fixes"),
        ("6. Defect\nReporting", "Log Lint, UI Overflow\n& Layout Issues"),
        ("5. Test\nExecution", "Run flutter analyze,\nflutter test & APK"),
    ]
    xs = [4, 28, 52, 76]
    for i, (t, s) in enumerate(row1):
        box(ax, xs[i], 58, 19, 24, t, s, BLUE_FILL, NAVY, NAVY, fs=9, sub_fs=7.3)
        if i < 3:
            arrow(ax, xs[i] + 19, 70, xs[i + 1], 70, "", NAVY)
    arrow(ax, 85.5, 58, 85.5, 42, "Execute", FOREST, lpos=(6, 0))
    for i, (t, s) in enumerate(row2):
        fc, ec = (GREEN_FILL, FOREST) if i == 0 else (TEAL_FILL, TEAL)
        box(ax, xs[i], 18, 19, 24, t, s, fc, ec, ec, fs=9, sub_fs=7.3)
        if i > 0:
            arrow(ax, xs[i], 30, xs[i - 1] + 19, 30, "", TEAL)
    save(fig, "7_1_stlc.png")


# ---------------------------------------------------------
# 7.2 System Testing Workflow
# ---------------------------------------------------------
def gen_7_2():
    fig, ax = new_fig(11, 5.0, "End-to-End System Testing Workflow")
    nodes = [
        ("1. User Input", "Tap / Form / Query", BLUE_FILL, NAVY),
        ("2. Flutter App", "Widget & GriProvider", BLUE_FILL, NAVY),
        ("3. Authentication", "Role & Status Gate", AMBER_FILL, AMBER),
        ("4. Backend / API", "Services & Edge Calls", TEAL_FILL, TEAL),
        ("5. Database", "Local Vault / Supabase", TEAL_FILL, TEAL),
        ("6. Response\nProcessing", "Model Parse & State", GREEN_FILL, FOREST),
        ("7. UI Output", "Render Screen / QR", GREEN_FILL, FOREST),
        ("8. Validation", "Assert Expected vs Actual", GREEN_FILL, FOREST),
    ]
    xs = [3, 27, 51, 75]
    for i in range(4):
        t, s, fc, ec = nodes[i]
        box(ax, xs[i], 58, 20, 22, t, s, fc, ec, ec, fs=9, sub_fs=7.4)
        if i < 3:
            arrow(ax, xs[i] + 20, 69, xs[i + 1], 69)
    arrow(ax, 85, 58, 85, 40, "Query / Persist", TEAL, lpos=(8, 0))
    for j, idx in enumerate([7, 6, 5, 4]):
        t, s, fc, ec = nodes[idx]
        box(ax, xs[j], 18, 20, 22, t, s, fc, ec, ec, fs=9, sub_fs=7.4)
        if j > 0:
            arrow(ax, xs[j], 29, xs[j - 1] + 20, 29)
    save(fig, "7_2_system_testing_workflow.png")


# ---------------------------------------------------------
# 7.3 Testing Architecture
# ---------------------------------------------------------
def gen_7_3():
    fig, ax = new_fig(11, 6.2, "System Testing Architecture & Validation Layers")
    box(ax, 4, 76, 92, 12, "Actors: Student / Faculty / Admin (Simulated WidgetTester & Physical Samsung Galaxy A15)",
        "Role-Specific User Journeys & Accessibility Touch-Target Verification", BLUE_FILL, NAVY, NAVY)
    box(ax, 4, 58, 92, 12, "Flutter Application Layer (46 Screens + 8 Widgets)",
        "Tested via widget_test.dart, design_system_test.dart, telegram_integration_screen_test.dart", GREEN_FILL, FOREST, FOREST)
    box(ax, 4, 40, 44, 12, "Authentication & RBAC Layer",
        "Tested via rollcall_and_authorization_test.dart\nRole Gate, Status Machine & Email Validation", AMBER_FILL, AMBER, AMBER)
    box(ax, 52, 40, 44, 12, "Backend Services & AI Layer",
        "Tested via integrity_and_intelligence_test.dart\nSahayak RAG, e-SANAD Cert & ActivityLogging", TEAL_FILL, TEAL, TEAL)
    box(ax, 4, 22, 44, 12, "Database & Persistence Layer",
        "LocalDataStoreService (SharedPreferences)\nSupabase PostgreSQL 16 + RLS Policies", SLATE_FILL, BORDER_DARK)
    box(ax, 52, 22, 44, 12, "External Integrations",
        "Telegram Bot API (@Gandhigram_rural_institutebot)\nruraluniv.ac.in Web Sync & URL Launchers", SLATE_FILL, BORDER_DARK)
    box(ax, 4, 4, 92, 11, "Validation & Reporting Harness",
        "flutter analyze (0 issues)  |  flutter test (112/112 passed)  |  ADB Logcat & Visual Screencap Inspection",
        GREEN_FILL, FOREST, FOREST)

    arrow(ax, 50, 76, 50, 70)
    arrow(ax, 26, 58, 26, 52)
    arrow(ax, 74, 58, 74, 52)
    arrow(ax, 26, 40, 26, 34)
    arrow(ax, 74, 40, 74, 34)
    arrow(ax, 26, 22, 26, 15)
    arrow(ax, 74, 22, 74, 15)
    save(fig, "7_3_testing_architecture.png")


# ---------------------------------------------------------
# 7.4 Defect Life Cycle
# ---------------------------------------------------------
def gen_7_4():
    fig, ax = new_fig(11, 5.8, "Defect Life Cycle (Bug Tracking & Resolution Workflow)")
    box(ax, 4, 52, 13, 14, "New", "Defect Logged", BLUE_FILL, NAVY, NAVY)
    box(ax, 22, 52, 14, 14, "Assigned", "Triaged to Dev", BLUE_FILL, NAVY, NAVY)
    box(ax, 41, 52, 13, 14, "Open", "Root Cause Fix", AMBER_FILL, AMBER, AMBER)
    box(ax, 59, 52, 13, 14, "Fixed", "Patch Ready", TEAL_FILL, TEAL, TEAL)
    box(ax, 77, 52, 18, 14, "Retest", "Re-run Tests", TEAL_FILL, TEAL, TEAL)

    box(ax, 77, 18, 18, 14, "Verified", "Fix Confirmed", GREEN_FILL, FOREST, FOREST)
    box(ax, 50, 18, 18, 14, "Closed", "Merged & Done", GREEN_FILL, FOREST, FOREST)
    box(ax, 22, 18, 16, 14, "Rejected", "Invalid / Dup", RED_FILL, CRIMSON, CRIMSON)
    box(ax, 41, 78, 16, 11, "Reopened", "Regression Found", RED_FILL, CRIMSON, CRIMSON)

    arrow(ax, 17, 59, 22, 59)
    arrow(ax, 36, 59, 41, 59)
    arrow(ax, 54, 59, 59, 59)
    arrow(ax, 72, 59, 77, 59)
    arrow(ax, 86, 52, 86, 32, "Pass", FOREST, lpos=(4, 0))
    arrow(ax, 77, 25, 68, 25, "", FOREST)
    arrow(ax, 29, 52, 29, 32, "Not a Bug", CRIMSON, lpos=(6, 0))
    arrow(ax, 82, 66, 57, 83, "Fail", CRIMSON, rad=-0.15, lpos=(0, 3))
    arrow(ax, 47, 78, 47, 66, "Re-fix", CRIMSON, lpos=(5, 0))
    save(fig, "7_4_defect_lifecycle.png")


if __name__ == "__main__":
    gen_3_1()
    gen_3_2()
    gen_3_3()
    gen_3_4()
    gen_3_5()
    gen_3_6()
    gen_7_1()
    gen_7_2()
    gen_7_3()
    gen_7_4()
    print("All 10 diagrams generated successfully.")
