import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/academic_models.dart';
import '../services/seed_data_service.dart';
import '../services/supabase_service.dart';
import '../services/local_data_store_service.dart';
import '../services/official_web_sync_service.dart';
import '../services/document_certification_service.dart';
import '../services/sahayak_knowledge_engine.dart';
import '../services/notification_service.dart';
import '../models/telegram_models.dart';
import '../services/telegram_bot_service.dart';
import '../services/activity_logging_service.dart';

enum NavigationTab {
  HOME,
  ACADEMICS,
  CAMPUS,
  SERVICES,
  MORE,
  APPROVALS,
  EXAMS,
  RESEARCH,
  STATUS,
}

class GriProvider extends ChangeNotifier {
  // Navigation State
  NavigationTab _currentTab = NavigationTab.HOME;
  NavigationTab get currentTab => _currentTab;

  int _activeAcademicTab = 0; // 0: Courses, 1: Exams, 2: Grade Cards, 3: Calendar
  int get activeAcademicTab => _activeAcademicTab;

  String _activeServicesCategory = "services";
  String get activeServicesCategory => _activeServicesCategory;

  String _activeCampusFilter = "all";
  String get activeCampusFilter => _activeCampusFilter;

  // Settings & System Preferences State (Persistent)
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  double _textScaleFactor = 1.0;
  double get textScaleFactor => _textScaleFactor;

  String _languageCode = 'en'; // 'en' for English, 'ta' for Tamil
  String get languageCode => _languageCode;

  bool _reduceMotion = false;
  bool get reduceMotion => _reduceMotion;

  bool _noticesEnabled = true;
  bool get noticesEnabled => _noticesEnabled;

  bool _examAlertsEnabled = true;
  bool get examAlertsEnabled => _examAlertsEnabled;

  DateTime? _lastSyncTimestamp;
  DateTime? get lastSyncTimestamp => _lastSyncTimestamp;

  // Role & User State
  UserRole _currentRole = UserRole.STUDENT;
  UserRole get currentRole => _currentRole;

  AccountStatus _activeAccountStatus = AccountStatus.APPROVED;
  AccountStatus get activeAccountStatus => _activeAccountStatus;

  bool _isAuthenticated = true;
  bool get isAuthenticated => _isAuthenticated;

  /// True when the app has no live university/Supabase session and is running
  /// on locally seeded demo records. All student figures must be labelled
  /// accordingly instead of being presented as official university data.
  bool get isDemoSession => !SupabaseService.instance.isInitialized;

  /// Phase 2 gate: student-only workspace actions stay locked until the user
  /// explicitly acknowledges that the workspace contains demo data unless a
  /// real institutional session exists.
  bool _studentWorkspaceUnlocked = false;
  bool get isStudentWorkspaceUnlocked => _studentWorkspaceUnlocked;

  void unlockStudentWorkspace() {
    _studentWorkspaceUnlocked = true;
    notifyListeners();
  }

  void lockStudentWorkspace() {
    _studentWorkspaceUnlocked = false;
    notifyListeners();
  }

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  // Cloud & Sync State
  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;
  int _pendingSyncCount = 0;
  int get pendingSyncCount => _pendingSyncCount;

  /// Honest runtime mode: reflects whether a Supabase backend is actually
  /// configured ("Cloud Connected • Supabase") or the app runs entirely on
  /// its persistent local vault ("Offline Vault • Local Store").
  String _ktorServerStatus = SupabaseService.instance.dataModeLabel;
  String get ktorServerStatus => _ktorServerStatus;

  // Notifications & Feedback
  String? _notificationMessage;
  String? get notificationMessage => _notificationMessage;

  // Telegram Integration State
  TelegramConnection? _telegramConnection;
  TelegramConnection? get telegramConnection => _telegramConnection;
  bool get isTelegramConnected =>
      _telegramConnection != null &&
      _telegramConnection!.status == TelegramConnectionStatus.connected;

  List<TelegramMessageRecord> _telegramMessages = [];
  List<TelegramMessageRecord> get telegramMessages => _telegramMessages;

  TelegramNotificationPreferences _telegramPreferences =
      const TelegramNotificationPreferences();
  TelegramNotificationPreferences get telegramPreferences => _telegramPreferences;

  bool _isTelegramLoading = false;
  bool get isTelegramLoading => _isTelegramLoading;

  String? _telegramError;
  String? get telegramError => _telegramError;

  // Dialog & Modal States
  bool _isRegistrationWizardOpen = false;
  bool get isRegistrationWizardOpen => _isRegistrationWizardOpen;

  bool _isRoleSwitcherOpen = false;
  bool get isRoleSwitcherOpen => _isRoleSwitcherOpen;

  bool _isAdminReviewOpen = false;
  bool get isAdminReviewOpen => _isAdminReviewOpen;

  bool _isAskAiOpen = false;
  bool get isAskAiOpen => _isAskAiOpen;

  bool _isDocumentCenterOpen = false;
  bool get isDocumentCenterOpen => _isDocumentCenterOpen;

  bool _isFacultyPortalOpen = false;
  bool get isFacultyPortalOpen => _isFacultyPortalOpen;

  RegistrationApplication? _selectedApplication;
  RegistrationApplication? get selectedApplication => _selectedApplication;

  String _applicationFilter = "ALL";
  String get applicationFilter => _applicationFilter;

  String _applicationSearchQuery = "";
  String get applicationSearchQuery => _applicationSearchQuery;

  HallTicketResponse? _hallTicketData;
  HallTicketResponse? get hallTicketData => _hallTicketData;

  /// Persistent inline refusal reason for examination eligibility; surfaced
  /// directly in the Academics hub so the state is never only a transient
  /// snackbar that disappears.
  String? _hallTicketBlockReason;
  String? get hallTicketBlockReason => _hallTicketBlockReason;

  String? _verifiedDocumentStatus;
  String? get verifiedDocumentStatus => _verifiedDocumentStatus;

  // Application Data Lists
  List<CourseModel> _courses = [];
  List<CourseModel> get courses => _courses;

  List<CircularModel> _circulars = [];

  /// Read-state overlay persisted across circular-source refreshes.
  final Set<String> _readCircularIds = {};
  List<CircularModel> get circulars => _circulars;

  List<GrievanceModel> _grievances = [];
  List<GrievanceModel> get grievances => _grievances;

  List<TransportRouteModel> _transportRoutes = [];
  List<TransportRouteModel> get transportRoutes => _transportRoutes;

  List<RegistrationApplication> _applications = [];
  List<RegistrationApplication> get applications => _applications;

  List<InstitutionalAuditLog> _auditLogs = [];
  List<InstitutionalAuditLog> get auditLogs => _auditLogs;

  List<StaffLeaveRecord> _leaveRecords = [];
  List<StaffLeaveRecord> get leaveRecords => _leaveRecords;

  List<PublishingAuditEntry> _publishingAuditLogs = [];
  List<PublishingAuditEntry> get publishingAuditLogs => _publishingAuditLogs;

  List<SahayakMessage> _sahayakMessages = [];
  List<SahayakMessage> get sahayakMessages => _sahayakMessages;

  // Faculty roll-call state (persisted)
  Map<String, List<StudentRollEntry>> _rollCallRosters = {};
  List<RollCallRecord> _rollCallRecords = [];
  Map<String, List<StudentRollEntry>> get rollCallRosters => _rollCallRosters;
  List<RollCallRecord> get rollCallRecords =>
      List.unmodifiable(_rollCallRecords);

  /// Roster for a course code, or an empty list when none exists yet.
  List<StudentRollEntry> rollCallRosterFor(String courseCode) =>
      List.unmodifiable(_rollCallRosters[courseCode] ?? const []);

  /// Cycles a student's roll status (Present -> Absent -> OD -> Present).
  void setRollStatus(String courseCode, String roll) {
    final roster = _rollCallRosters[courseCode];
    if (roster == null) return;
    final index = roster.indexWhere((e) => e.roll == roll);
    if (index == -1) return;
    final current = roster[index].status;
    final next = current == "Present"
        ? "Absent"
        : (current == "Absent" ? "OD" : "Present");
    _rollCallRosters[courseCode] = List.of(roster)
      ..[index] = roster[index].copyWith(status: next);
    LocalDataStoreService.instance.saveRollCallRosters(_rollCallRosters);
    notifyListeners();
  }

  /// Submits the attendance register for a course session. Records an
  /// immutable register entry (persisted + queued for the cloud ledger) and
  /// returns the created record; refuses empty rosters honestly.
  RollCallRecord? submitRollCall(String courseCode, String batch) {
    final roster = _rollCallRosters[courseCode];
    if (roster == null || roster.isEmpty) {
      _showNotification(
          "No roll register found for $courseCode — nothing was submitted.");
      notifyListeners();
      return null;
    }
    int count(String status) => roster.where((e) => e.status == status).length;
    final record = RollCallRecord(
      id: "rcl_${DateTime.now().millisecondsSinceEpoch}",
      courseCode: courseCode,
      batch: batch,
      recordedBy: _currentUser?.name ?? "Faculty",
      presentCount: count("Present"),
      absentCount: count("Absent"),
      odCount: count("OD"),
      recordedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _rollCallRecords.insert(0, record);
    LocalDataStoreService.instance.saveRollCallRecords(_rollCallRecords);
    LocalDataStoreService.instance.saveRollCallRosters(_rollCallRosters);
    _queueCloudOp('attendance_registers', record.toMap());
    _showNotification(
      "Register for $courseCode recorded: ${record.presentCount} Present, "
      "${record.absentCount} Absent, ${record.odCount} On-Duty.",
    );
    notifyListeners();
    return record;
  }

  // Simulated preset accounts for testing role workflows
  final List<UserModel> _availableAccounts = [
    UserModel(
      id: "usr_admin",
      name: "Dr. M. Sundaramari",
      email: "registrar@ruraluniv.ac.in",
      role: "ADMIN",
      rollNo: "ADMIN-GRI-01",
      department: "Central Administration",
      semester: "Registrar's Directorate",
      cgpa: "Registrar in-charge",
      accountStatus: "APPROVED",
      approvedRolesCsv: "ADMIN,FACULTY",
    ),
    UserModel(
      id: "usr_faculty",
      name: "Dr. R. Subramanian",
      email: "r.subramanian@ruraluniv.ac.in",
      role: "FACULTY",
      rollNo: "FAC-CS-108",
      department: "School of Sciences & Rural Technology",
      semester: "Senior Associate Professor",
      cgpa: "Ph.D. IIT Madras",
      accountStatus: "APPROVED",
      approvedRolesCsv: "FACULTY,SCHOLAR",
    ),
    UserModel(
      id: "usr_student",
      name: "Vijay Pradhap",
      email: "vijay.p24@ruraluniv.ac.in",
      role: "STUDENT",
      rollNo: "2024-MS-4011",
      department: "Computer Science & Applications",
      semester: "Semester IV",
      cgpa: "8.92",
      accountStatus: "APPROVED",
      approvedRolesCsv: "STUDENT",
    ),
    UserModel(
      id: "usr_pending",
      name: "Kavitha Mohan",
      email: "kavitha.m26@ruraluniv.ac.in",
      role: "GUEST",
      rollNo: "2026-MA-8821",
      department: "Department of Rural Development",
      semester: "Applicant",
      cgpa: "Pending",
      accountStatus: "PENDING_APPROVAL",
      approvedRolesCsv: "GUEST",
      requestedRole: "STUDENT",
      applicationId: "APP-2026-9042",
    ),
    UserModel(
      id: "usr_review",
      name: "Arun Kumar",
      email: "arun.agri26@ruraluniv.ac.in",
      role: "GUEST",
      rollNo: "2026-PHD-AGR-05",
      department: "School of Agriculture & Rural Innovation",
      semester: "Applicant (Under Review)",
      cgpa: "Under Review",
      accountStatus: "UNDER_REVIEW",
      approvedRolesCsv: "GUEST",
      requestedRole: "SCHOLAR",
      applicationId: "APP-2026-8819",
      adminClarificationQuery: "Please upload or provide your PG Degree Provisional Certificate register number.",
    ),
    UserModel(
      id: "usr_coe",
      name: "Dr. K. S. Kavitha",
      email: "coe@ruraluniv.ac.in",
      role: "COE_STAFF",
      rollNo: "COE-GRI-02",
      department: "Office of the Controller of Examinations",
      semester: "Deputy Controller of Examinations",
      cgpa: "Ph.D. Examinations",
      accountStatus: "APPROVED",
      approvedRolesCsv: "COE_STAFF",
    ),
  ];

  List<UserModel> get availableAccounts => _availableAccounts;

  // Preference Storage Keys
  static const String _prefThemeKey = 'gri_pref_theme_mode';
  static const String _prefTextScaleKey = 'gri_pref_text_scale';
  static const String _prefLanguageKey = 'gri_pref_language_code';
  static const String _prefReduceMotionKey = 'gri_pref_reduce_motion';
  static const String _prefNoticesKey = 'gri_pref_notices_enabled';
  static const String _prefExamAlertsKey = 'gri_pref_exam_alerts_enabled';

  GriProvider() {
    _initDefaultState();
    loadPreferences();
  }

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeIndex = prefs.getInt(_prefThemeKey);
      if (themeIndex != null && themeIndex >= 0 && themeIndex < ThemeMode.values.length) {
        _themeMode = ThemeMode.values[themeIndex];
      }

      final scale = prefs.getDouble(_prefTextScaleKey);
      if (scale != null && scale > 0.5 && scale < 2.0) {
        _textScaleFactor = scale;
      }

      final lang = prefs.getString(_prefLanguageKey);
      if (lang != null && (lang == 'en' || lang == 'ta')) {
        _languageCode = lang;
      }

      final motion = prefs.getBool(_prefReduceMotionKey);
      if (motion != null) {
        _reduceMotion = motion;
      }

      final notices = prefs.getBool(_prefNoticesKey);
      if (notices != null) {
        _noticesEnabled = notices;
      }

      final examAlerts = prefs.getBool(_prefExamAlertsKey);
      if (examAlerts != null) {
        _examAlertsEnabled = examAlerts;
      }

      notifyListeners();
    } catch (_) {
      // Graceful fallback to default state
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefThemeKey, mode.index);
    } catch (_) {}
  }

  Future<void> setTextScaleFactor(double scale) async {
    if (_textScaleFactor == scale) return;
    _textScaleFactor = scale;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefTextScaleKey, scale);
    } catch (_) {}
  }

  Future<void> setLanguageCode(String code) async {
    if (_languageCode == code) return;
    _languageCode = code;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLanguageKey, code);
    } catch (_) {}
  }

  Future<void> setReduceMotion(bool value) async {
    if (_reduceMotion == value) return;
    _reduceMotion = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefReduceMotionKey, value);
    } catch (_) {}
  }

  Future<void> setNoticesEnabled(bool value) async {
    if (_noticesEnabled == value) return;
    _noticesEnabled = value;
    notifyListeners();
    if (value) {
      await NotificationService.instance.requestPermissions();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefNoticesKey, value);
    } catch (_) {}
  }

  Future<void> setExamAlertsEnabled(bool value) async {
    if (_examAlertsEnabled == value) return;
    _examAlertsEnabled = value;
    notifyListeners();
    if (value) {
      await NotificationService.instance.requestPermissions();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefExamAlertsKey, value);
    } catch (_) {}
  }

  Future<void> clearApplicationCache() async {
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (_) {}
    _showNotification("Application cache cleared successfully.");
    notifyListeners();
  }

  Future<void> refreshAllData() async {
    _isSyncing = true;
    notifyListeners();
    try {
      await SeedDataService.instance.loadSeedData();
      await syncOfficialWebsite(force: true);
      _lastSyncTimestamp = DateTime.now();
      _showNotification("All institutional datasets refreshed from source.");
    } catch (_) {
      // Never claim success when the refresh actually failed; the existing
      // persisted/seed state remains in effect.
      _showNotification(
        "Refresh could not reach all sources — previously loaded institutional data remains in use.",
      );
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  void _initDefaultState() {
    // Default active user is Vijay Pradhap (Student)
    _currentUser = _availableAccounts[2];
    _currentRole = UserRole.STUDENT;
    _activeAccountStatus = AccountStatus.APPROVED;

    // Seed Courses
    _courses = [
      CourseModel(
        id: "crs_1",
        code: "MCA-401",
        title: "Cloud Native Computing & Microservices",
        credits: 4,
        instructor: "Dr. P. Shanmugam",
        schedule: "Mon, Wed 09:30 AM - Hall 302",
        attendancePercent: 88,
        totalClasses: 42,
        attendedClasses: 37,
      ),
      CourseModel(
        id: "crs_2",
        code: "MCA-402",
        title: "Mobile Application Engineering & Compose",
        credits: 4,
        instructor: "Dr. R. Subramanian",
        schedule: "Tue, Thu 11:15 AM - Lab 4",
        attendancePercent: 92,
        totalClasses: 38,
        attendedClasses: 35,
      ),
      CourseModel(
        id: "crs_3",
        code: "GRI-VAP",
        title: "Gandhian Philosophy & Rural Community Leadership",
        credits: 2,
        instructor: "Prof. S. Soundarapandian",
        schedule: "Fri 02:00 PM - Gandhi Bhawan",
        attendancePercent: 80,
        totalClasses: 20,
        attendedClasses: 16,
      ),
      CourseModel(
        id: "crs_4",
        code: "MCA-403",
        title: "Enterprise Database Systems & Supabase Cloud",
        credits: 4,
        instructor: "Dr. K. S. Kavitha",
        schedule: "Mon, Wed 02:00 PM - Seminar Room B",
        attendancePercent: 78,
        totalClasses: 40,
        attendedClasses: 31,
      ),
    ];

    // Seed Circulars
    _circulars = [
      CircularModel(
        id: "cir_1",
        title: "End Semester Examinations — Nov/Dec 2026 Schedule & Hall Tickets",
        category: "Examinations",
        publishedDate: "10 Oct 2026",
        summary: "Controller of Examinations releases timetable for all PG & UG programmes. Eligible students with >75% attendance can download e-Hall Tickets.",
        issuedBy: "Office of CoE, GRI",
        isUrgent: true,
      ),
      CircularModel(
        id: "cir_2",
        title: "National Seminar on Sustainable Rural Innovations and Nai Talim",
        category: "Academic Event",
        publishedDate: "08 Oct 2026",
        summary: "Three-day national conference organized by the School of Rural Development. Registration opens for research scholars and faculty.",
        issuedBy: "Dean, Academic Affairs",
      ),
      CircularModel(
        id: "cir_3",
        title: "Hostel Mess Rebate Application Submission Window for Diwali Break",
        category: "Student Welfare",
        publishedDate: "05 Oct 2026",
        summary: "Hostellers residing in Kasturba, Tagore, and Bapu Hostels may apply for mess rebate before 15th October via portal.",
        issuedBy: "Chief Warden's Office",
      ),
      CircularModel(
        id: "cir_4",
        title: "University Bus Route Schedule Revised for Dindigul & Madurai",
        category: "Transport",
        publishedDate: "02 Oct 2026",
        summary: "Bus departure timings adjusted from 04:45 PM to 05:00 PM to facilitate practical laboratory completion.",
        issuedBy: "Transport Section, GRI",
      ),
    ];

    // Seed Grievances
    _grievances = [
      GrievanceModel(
        id: 1,
        ticketNumber: "GRV-2026-1049",
        category: "Hostel Facility",
        subject: "Wi-Fi connectivity in Tagore Hostel Block C",
        description: "The access point on the second floor drops connection during peak study hours between 8 PM and 11 PM.",
        status: "RESOLVED",
        studentRollNo: "2024-MS-4011",
        createdAt: DateTime.now().subtract(const Duration(days: 4)).millisecondsSinceEpoch,
        resolvedAt: DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch,
        remarks: "Network repeater re-configured and verified with IT Cell engineer.",
      ),
      GrievanceModel(
        id: 2,
        ticketNumber: "GRV-2026-1055",
        category: "Library Services",
        subject: "Request for IEEE Digital Library remote proxy access",
        description: "Need off-campus proxy credentials for research project literature survey.",
        status: "IN_REVIEW",
        studentRollNo: "2024-MS-4011",
        createdAt: DateTime.now().subtract(const Duration(days: 2)).millisecondsSinceEpoch,
        remarks: "Forwarded to Central Library Systems Administrator.",
      ),
    ];

    // Seed Transport
    //
    // NOTE: GRI does not publish route schedules, bus numbers or driver
    // contact details in the verified in-app dataset. These entries are
    // locally seeded QA placeholders used only to exercise the transport UI.
    // They are labelled as demo data in the student services hub and must
    // never be presented as official university transport records.
    _transportRoutes = [
      TransportRouteModel(
        id: "tr_demo_1",
        routeNo: "Route 01 (demo)",
        routeName: "Dindigul Bus Stand - GRI Campus",
        source: "Dindigul Bus Stand",
        destination: "GRI Main Administrative Arch",
        busNumber: "Not published",
        departureTime: "Not published",
        returnTime: "Not published",
        driverName: "Not published",
        driverPhone: "Not published",
        currentStatus: "Demo data",
      ),
      TransportRouteModel(
        id: "tr_demo_2",
        routeNo: "Route 02 (demo)",
        routeName: "Madurai Mattuthavani - GRI Campus",
        source: "Mattuthavani Integrated Terminal",
        destination: "GRI Library Plaza",
        busNumber: "Not published",
        departureTime: "Not published",
        returnTime: "Not published",
        driverName: "Not published",
        driverPhone: "Not published",
        currentStatus: "Demo data",
      ),
      TransportRouteModel(
        id: "tr_demo_3",
        routeNo: "Route 03 (demo)",
        routeName: "Batlagundu - GRI Campus",
        source: "Batlagundu Bus Stand",
        destination: "GRI Agriculture Campus",
        busNumber: "Not published",
        departureTime: "Not published",
        returnTime: "Not published",
        driverName: "Not published",
        driverPhone: "Not published",
        currentStatus: "Demo data",
      ),
    ];

    // Seed Applications
    _applications = [
      RegistrationApplication(
        id: "APP-2026-9042",
        userId: "usr_pending",
        fullName: "Kavitha Mohan",
        email: "kavitha.m26@ruraluniv.ac.in",
        mobile: "+91 98765 43210",
        institutionalId: "2026-MA-8821",
        requestedRole: UserRole.STUDENT,
        department: "Department of Rural Development",
        programme: "M.A. Rural Development (CBCS)",
        yearSemester: "First Year (Sem I)",
        status: AccountStatus.PENDING_APPROVAL,
        submittedDate: "08 Oct 2026, 09:45 AM",
        history: [
          ApplicationHistoryEntry(
            timestamp: "08 Oct 2026, 09:45 AM",
            action: "APPLICATION_SUBMITTED",
            actor: "Kavitha Mohan",
            details: "Application submitted with verified Admission Allotment Order.",
          ),
        ],
      ),
      RegistrationApplication(
        id: "APP-2026-8819",
        userId: "usr_review",
        fullName: "Arun Kumar",
        email: "arun.agri26@ruraluniv.ac.in",
        mobile: "+91 94421 99881",
        institutionalId: "2026-PHD-AGR-05",
        requestedRole: UserRole.SCHOLAR,
        department: "School of Agriculture & Rural Innovation",
        programme: "Ph.D. Agronomy",
        researchTopic: "Organic Micro-nutrients in Semi-Arid Cotton Cultivation",
        status: AccountStatus.UNDER_REVIEW,
        submittedDate: "05 Oct 2026, 11:20 AM",
        adminQuery: "Please upload or provide your PG Degree Provisional Certificate register number.",
        history: [
          ApplicationHistoryEntry(
            timestamp: "05 Oct 2026, 11:20 AM",
            action: "APPLICATION_SUBMITTED",
            actor: "Arun Kumar",
            details: "Ph.D. Scholar Registration initiated.",
          ),
          ApplicationHistoryEntry(
            timestamp: "06 Oct 2026, 03:15 PM",
            action: "CLARIFICATION_REQUESTED",
            actor: "Dr. M. Sundaramari (Registrar)",
            details: "Query posted regarding PG provisional register number.",
          ),
        ],
      ),
    ];

    // Seed Audit Logs
    _auditLogs = [
      InstitutionalAuditLog(
        id: "log_1",
        timestamp: "09 Oct 2026, 02:40 PM",
        adminName: "Dr. M. Sundaramari",
        adminRole: "ADMIN",
        action: "ROLE_PROMOTION",
        targetUser: "Vijay Pradhap",
        targetRole: "STUDENT",
        previousState: "PENDING_APPROVAL",
        newState: "APPROVED",
        reasonOrNotes: "Verified via Samarth Portal Admission List Batch 2024-26.",
      ),
      InstitutionalAuditLog(
        id: "log_2",
        timestamp: "06 Oct 2026, 03:15 PM",
        adminName: "Dr. M. Sundaramari",
        adminRole: "ADMIN",
        action: "QUERY_ISSUED",
        targetUser: "Arun Kumar",
        targetRole: "SCHOLAR",
        previousState: "PENDING_APPROVAL",
        newState: "UNDER_REVIEW",
        reasonOrNotes: "Missing PG certificate registration number verification.",
      ),
    ];

    // Seed Leave Records
    _leaveRecords = [
      StaffLeaveRecord(
        id: "lv_1",
        leaveType: "Casual Leave (CL)",
        days: 2,
        fromDate: "2026-11-12",
        toDate: "2026-11-13",
        status: "APPROVED",
        reason: "Personal family function in Dindigul",
      ),
      StaffLeaveRecord(
        id: "lv_2",
        leaveType: "Earned Leave (EL)",
        days: 5,
        fromDate: "2026-09-10",
        toDate: "2026-09-14",
        status: "APPROVED",
        reason: "Annual academic break duty compensation",
      ),
    ];

    // Seed Sahayak AI Initial Message
    _sahayakMessages = [
      SahayakMessage(
        id: "msg_init",
        text: "Vanakkam! I am GRI-Sahayak, your institutional guide for The Gandhigram Rural Institute (Deemed to be University). Ask me about Admissions 2026, CBCS courses, examinations, attendance criteria, hostels, library facilities, or transport.",
        isUser: false,
        source: "ruraluniv.ac.in",
      ),
    ];

    // Seed faculty roll-call rosters (demo batch register per course)
    _rollCallRosters = _buildDefaultRollCallRosters();

    // Preload institutional seed
    SeedDataService.instance.loadSeedData();
    syncOfficialWebsite();
    _restorePersistedState();
  }

  Map<String, List<StudentRollEntry>> _buildDefaultRollCallRosters() {
    List<StudentRollEntry> roster(int offset) => List.generate(
          8,
          (i) => StudentRollEntry(
            roll: "${2440101 + offset + i}",
            name: const [
              "Ananya R.",
              "Karthik S.",
              "Priya M.",
              "Dinesh K.",
              "Meena V.",
              "Vigneshwaran R.",
              "Sneha B.",
              "Mohammed Farhan",
            ][i],
            status: i == 3 ? "Absent" : (i == 6 ? "OD" : "Present"),
          ),
        );
    return {
      "MCA-401": roster(0),
      "MCA-402": roster(8),
      "GRI-VAP": roster(16),
    };
  }

  /// Restores durable workflow state from the local vault so that user
  /// actions survive application restarts. Seeded baseline data is used
  /// only for first launch (vault empty) and is snapshotted immediately.
  Future<void> _restorePersistedState() async {
    try {
      final store = LocalDataStoreService.instance;

      final persistedCourses = await store.loadCourses();
      final persistedGrievances = await store.loadGrievances();
      final persistedApplications = await store.loadApplications();
      final persistedAuditLogs = await store.loadAuditLogs();
      final persistedLeaves = await store.loadLeaveRecords();
      final persistedSahayak = await store.loadSahayakMessages();
      final persistedRosters = await store.loadRollCallRosters();
      final persistedRollCall = await store.loadRollCallRecords();
      final persistedReadIds = await store.loadReadCircularIds();
      final persistedAccountId = await store.loadActiveAccountId();
      final persistedRole = await store.loadActiveRole();

      // Snapshot the seeded baseline on first launch so the next session
      // resumes from the same institutional state.
      final firstLaunch = persistedCourses == null && persistedGrievances == null;
      if (firstLaunch) {
        await _persistWorkflowState();
        return;
      }

      if (persistedCourses != null && persistedCourses.isNotEmpty) {
        _courses = persistedCourses;
      }
      if (persistedGrievances != null && persistedGrievances.isNotEmpty) {
        _grievances = persistedGrievances;
      }
      if (persistedApplications != null && persistedApplications.isNotEmpty) {
        _applications = persistedApplications;
      }
      if (persistedAuditLogs != null && persistedAuditLogs.isNotEmpty) {
        _auditLogs = persistedAuditLogs;
      }
      if (persistedLeaves != null && persistedLeaves.isNotEmpty) {
        _leaveRecords = persistedLeaves;
      }
      if (persistedSahayak != null && persistedSahayak.isNotEmpty) {
        _sahayakMessages = persistedSahayak;
      }
      if (persistedRosters.isNotEmpty) {
        _rollCallRosters = persistedRosters;
      }
      if (persistedRollCall != null) {
        _rollCallRecords = persistedRollCall;
      }
      if (persistedReadIds.isNotEmpty) {
        _readCircularIds.addAll(persistedReadIds);
        for (final c in _circulars) {
          if (persistedReadIds.contains(c.id)) {
            _circulars[_circulars.indexOf(c)] = c.copyWith(isRead: true);
          }
        }
      }

      // Locally published circulars must survive restarts as well; they are
      // re-merged ahead of any live feed by the sync path.
      final restoredPublished = await store.loadPublishedCirculars();
      if (restoredPublished != null && restoredPublished.isNotEmpty) {
        final knownIds = _circulars.map((c) => c.id).toSet();
        final missing = restoredPublished
            .where((c) => !knownIds.contains(c.id))
            .toList();
        _locallyPublishedCirculars = restoredPublished;
        if (missing.isNotEmpty) {
          _circulars = [...missing, ..._circulars];
        }
      }

      // Pending cloud operations queued while offline.
      final pendingOps = await store.loadPendingCloudOps();
      _pendingSyncCount = pendingOps.length;

      // Restore active session (account + role)
      if (persistedAccountId != null) {
        final match = _availableAccounts
            .where((a) => a.id == persistedAccountId)
            .toList();
        if (match.isNotEmpty) {
          _currentUser = match.first;
          _activeAccountStatus = match.first.getAccountStatusEnum();
        }
      }
      if (persistedRole != null) {
        try {
          final restoredRole = UserRole.values.byName(persistedRole);
          final approved = _currentUser?.getApprovedRolesList() ??
              const <UserRole>[UserRole.STUDENT];
          if (approved.contains(restoredRole)) {
            _currentRole = restoredRole;
          }
        } catch (_) {
          // Ignore malformed persisted role
        }
      }
      // Restore Telegram Integration state
      _telegramConnection = await store.loadTelegramConnection();
      _telegramMessages = await store.loadTelegramMessages();
      _telegramPreferences = await store.loadTelegramPreferences();

      // Drain any queued offline activity logs
      unawaited(ActivityLoggingService.instance.drainPendingLogs());

      notifyListeners();
    } catch (_) {
      // Graceful fallback: keep seeded in-memory defaults
    }
  }

  /// Persists every durable workflow dataset. Fire-and-forget safe.
  Future<void> _persistWorkflowState() async {
    try {
      final store = LocalDataStoreService.instance;
      await store.saveCourses(_courses);
      await store.saveGrievances(_grievances);
      await store.saveApplications(_applications);
      await store.saveAuditLogs(_auditLogs);
      await store.saveLeaveRecords(_leaveRecords);
      await store.saveSahayakMessages(_sahayakMessages);
      await store.saveRollCallRosters(_rollCallRosters);
      await store.saveRollCallRecords(_rollCallRecords);
      await store
          .saveReadCircularIds(_circulars.where((c) => c.isRead).map((c) => c.id).toSet());
      final activeId = _currentUser?.id;
      if (activeId != null && activeId.isNotEmpty) {
        await store.saveActiveAccountId(activeId);
      }
      await store.saveActiveRole(_currentRole.name);
    } catch (_) {
      // Persistence is best-effort; in-memory state remains usable
    }
  }

  /// Clears every persisted workflow record and restores seeded defaults.
  Future<void> resetInstitutionalData() async {
    try {
      await LocalDataStoreService.instance.clearAll();
    } catch (_) {}
    _courses = [];
    _grievances = [];
    _applications = [];
    _auditLogs = [];
    _leaveRecords = [];
    _sahayakMessages = [];
    _rollCallRecords = [];
    _rollCallRosters = {};
    _initDefaultState();
    _showNotification("All workflow data reset to institutional baseline.");
    notifyListeners();
  }

  bool _isSyncingWebsite = false;
  bool get isSyncingWebsite => _isSyncingWebsite;

  Future<void> syncOfficialWebsite({bool force = false}) async {
    _isSyncingWebsite = true;
    notifyListeners();
    try {
      final live = await OfficialWebSyncService.instance.fetchOfficialNotices(forceRefresh: force);
      if (live.isNotEmpty) {
        // Keep locally published circulars visible above the live feed and
        // re-apply the persisted read-state overlay after a source refresh.
        _circulars = [
          ..._locallyPublishedCirculars,
          ...live.map((c) => c.copyWith(isRead: _readCircularIds.contains(c.id))),
        ];
      }
    } catch (_) {}
    _isSyncingWebsite = false;
    notifyListeners();
  }

  // Navigation Methods
  void switchTab(NavigationTab tab) {
    _currentTab = tab;
    notifyListeners();
  }

  void setActiveAcademicTab(int index) {
    _activeAcademicTab = index;
    notifyListeners();
  }

  void setActiveServicesCategory(String cat) {
    _activeServicesCategory = cat;
    notifyListeners();
  }

  void setActiveCampusFilter(String filter) {
    _activeCampusFilter = filter;
    notifyListeners();
  }

  // Role & Account Switching
  void switchAuthorizedRole(UserRole newRole) {
    // Authorization gate: only roles recorded on the account's approved
    // institutional dossier may be activated.
    final approvedRoles = _currentUser?.getApprovedRolesList() ??
        const <UserRole>[UserRole.STUDENT];
    if (!approvedRoles.contains(newRole)) {
      _showNotification(
        "Not authorized: ${newRole.name} role is not on your approved dossier. Submit a registration request to the Registrar instead.",
      );
      notifyListeners();
      return;
    }
    _currentRole = newRole;
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(role: newRole.name);
    }
    _hallTicketBlockReason = null;
    // Dynamic default tab based on role
    if (newRole == UserRole.ADMIN || newRole == UserRole.SUPER_ADMIN) {
      _currentTab = NavigationTab.APPROVALS;
    } else {
      _currentTab = NavigationTab.HOME;
    }
    _persistWorkflowState();
    _showNotification("Active role switched to ${newRole.name}");
    notifyListeners();
  }

  void switchUserAccount(UserModel account) {
    _currentUser = account;
    _isAuthenticated = true;
    _hallTicketBlockReason = null;
    try {
      _currentRole = UserRole.values.byName(account.role);
    } catch (_) {
      _currentRole = UserRole.STUDENT;
    }
    _activeAccountStatus = account.getAccountStatusEnum();

    if (_activeAccountStatus != AccountStatus.APPROVED) {
      _currentTab = NavigationTab.STATUS;
    } else if (_currentRole == UserRole.ADMIN || _currentRole == UserRole.SUPER_ADMIN) {
      _currentTab = NavigationTab.APPROVALS;
    } else {
      _currentTab = NavigationTab.HOME;
    }
    unawaited(loadConversationsForCurrentUser());

    _persistWorkflowState();
    _showNotification("Switched account to ${account.name} (${account.role})");
    notifyListeners();
  }

  /// Signs in against the local Offline-Vault account list by email.
  bool signInOfflineByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    for (final account in _availableAccounts) {
      if (account.email.trim().toLowerCase() == normalized) {
        switchUserAccount(account);
        return true;
      }
    }
    return false;
  }

  /// Restores the built-in student demo dossier for the Offline Demo Mode
  /// fallback on the sign-in screen.
  void continueOfflineDemo() {
    signInOfflineByEmail(_availableAccounts[2].email);
  }

  /// Synchronizes the active provider session from a verified Supabase Auth user.
  Future<void> syncFromSupabaseAuthUser(dynamic authUser) async {
    if (authUser == null) return;
    final String authId = authUser.id?.toString() ?? '';
    final String email = authUser.email?.toString() ?? '';
    final Map<String, dynamic> meta =
        (authUser.userMetadata is Map<String, dynamic>)
            ? authUser.userMetadata as Map<String, dynamic>
            : const <String, dynamic>{};

    final cloudProfile = authId.isNotEmpty
        ? await SupabaseService.instance.fetchUserProfileByAuthId(authId)
        : null;

    final roleStr = (cloudProfile?['active_role'] ??
            meta['requested_role'] ??
            UserRole.STUDENT.name)
        .toString();
    final statusStr =
        (cloudProfile?['status'] ?? AccountStatus.APPROVED.name).toString();
    final fullName = (cloudProfile?['full_name'] ??
            meta['full_name'] ??
            email.split('@').first)
        .toString();

    final syncedUser = UserModel(
      id: authId.isNotEmpty ? authId : email,
      name: fullName,
      email: email,
      role: roleStr,
      department:
          (cloudProfile?['department'] ?? meta['department'] ?? 'General')
              .toString(),
      accountStatus: statusStr,
      rollNo: (cloudProfile?['institutional_id'] ??
              meta['institutional_id'] ??
              'GRI-USER')
          .toString(),
      semester: (cloudProfile?['semester'] ?? '1').toString(),
      cgpa: (cloudProfile?['cgpa'] ?? '0.0').toString(),
    );

    switchUserAccount(syncedUser);
  }

  /// Registers a new user in the local Offline Vault (never auto-granting Admin/COE).
  void registerUser({
    required String name,
    required String email,
    required String mobile,
    required UserRole role,
    required String department,
    required String idNumber,
    String? programme,
    String? designation,
    String? researchArea,
  }) {
    final safeRole = (role == UserRole.ADMIN ||
            role == UserRole.SUPER_ADMIN ||
            role == UserRole.COE_STAFF)
        ? UserRole.STUDENT
        : role;
    final status = safeRole == UserRole.FACULTY
        ? AccountStatus.PENDING_APPROVAL
        : AccountStatus.APPROVED;

    final newUser = UserModel(
      id: 'REG-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      role: safeRole.name,
      department: department,
      accountStatus: status.name,
      rollNo: idNumber,
      semester: '1',
      cgpa: '0.0',
    );

    _availableAccounts.add(newUser);
    switchUserAccount(newUser);
  }

  /// Signs out from Supabase Auth (if configured) and clears every piece of
  /// session-scoped state: the active identity, elevated role, workspace gate
  /// and all in-memory assistant conversations.
  Future<void> signOutAndReset() async {
    await SupabaseService.instance.signOut();
    clearSensitiveChatOnLogout();
    _isAuthenticated = false;
    _currentUser = null;
    _currentRole = UserRole.GUEST;
    _activeAccountStatus = AccountStatus.APPROVED;
    _studentWorkspaceUnlocked = false;
    _currentTab = NavigationTab.HOME;
    _hallTicketData = null;
    _hallTicketBlockReason = null;
    _verifiedDocumentStatus = null;
    _isRoleSwitcherOpen = false;
    _isRegistrationWizardOpen = false;
    _isAdminReviewOpen = false;
    _isAskAiOpen = false;
    _isDocumentCenterOpen = false;
    _isFacultyPortalOpen = false;
    _showNotification('Signed out securely.');
    notifyListeners();
  }

  // Modals & Sheets
  void openRegistrationWizard() {
    _isRegistrationWizardOpen = true;
    notifyListeners();
  }

  void closeRegistrationWizard() {
    _isRegistrationWizardOpen = false;
    notifyListeners();
  }

  void toggleRoleSwitcher(bool open) {
    _isRoleSwitcherOpen = open;
    notifyListeners();
  }

  void toggleAskAi(bool open) {
    _isAskAiOpen = open;
    notifyListeners();
  }

  void toggleDocumentCenter(bool open) {
    _isDocumentCenterOpen = open;
    notifyListeners();
  }

  void toggleFacultyPortal(bool open) {
    _isFacultyPortalOpen = open;
    notifyListeners();
  }

  void openAdminReviewModal(RegistrationApplication application) {
    _selectedApplication = application;
    _isAdminReviewOpen = true;
    notifyListeners();
  }

  void closeAdminReviewModal() {
    _isAdminReviewOpen = false;
    _selectedApplication = null;
    notifyListeners();
  }

  void setApplicationFilter(String filter) {
    _applicationFilter = filter;
    notifyListeners();
  }

  void setApplicationSearchQuery(String query) {
    _applicationSearchQuery = query;
    notifyListeners();
  }

  void clearNotification() {
    _notificationMessage = null;
    notifyListeners();
  }

  void _showNotification(String msg) {
    _notificationMessage = msg;
    notifyListeners();
  }

  // Attendance
  void markAttendance(String courseId) {
    final index = _courses.indexWhere((c) => c.id == courseId);
    if (index != -1) {
      final course = _courses[index];
      final newAttended = course.attendedClasses + 1;
      final newTotal = course.totalClasses + 1;
      final newPercent = ((newAttended / newTotal) * 100).round();
      _courses[index] = course.copyWith(
        attendedClasses: newAttended,
        totalClasses: newTotal,
        attendancePercent: newPercent,
      );
      LocalDataStoreService.instance.saveCourses(_courses);
      _queueCloudOp('student_courses', {
        'id': course.id,
        'attendance': newPercent,
        'total': newTotal,
        'attended': newAttended,
      });
      _showNotification("Attendance marked for ${course.code} (${newPercent}%)");
      notifyListeners();
    }
  }

  // Hall Ticket
  ///
  /// Eligibility is enforced server-side of the UI: hall tickets are only
  /// generated for approved students/scholars holding at least 75% attendance
  /// in every enrolled course (CBCS regulation). Any refusal states the exact
  /// reason; a fake success is never shown.
  static (bool eligible, String reason) evaluateHallTicketEligibility({
    required List<CourseModel> courses,
    required String role,
    required String accountStatus,
  }) {
    if (accountStatus != "APPROVED") {
      return (false, "Hall tickets are issued only to accounts in APPROVED status.");
    }
    if (role != "STUDENT" && role != "SCHOLAR") {
      return (false, "Examination hall tickets apply to student and scholar accounts only. Your active role ($role) is not exam-registered.");
    }
    final coursesNeedingAttendance = courses.where((c) => c.totalClasses > 0).toList();
    if (coursesNeedingAttendance.isEmpty) {
      return (false, "No enrolled courses with recorded attendance were found. Contact the Controller of Examinations if this looks wrong.");
    }
    final shortfall = coursesNeedingAttendance.where((c) => c.attendancePercent < 75).toList();
    if (shortfall.isNotEmpty) {
      final detail = shortfall
          .map((c) => "${c.code}: ${c.attendancePercent}%")
          .join(", ");
      return (false, "Hall ticket withheld — minimum 75% attendance required in every course. Shortfall in: $detail.");
    }
    return (true, "Eligible");
  }

  void fetchHallTicket() {
    final role = _currentRole.name;
    final status = _activeAccountStatus == AccountStatus.APPROVED ? "APPROVED" : _activeAccountStatus.name;
    final (eligible, reason) = evaluateHallTicketEligibility(
      courses: _courses,
      role: role,
      accountStatus: status,
    );
    if (!eligible) {
      _hallTicketData = null;
      _hallTicketBlockReason = reason;
      _showNotification(reason);
      notifyListeners();
      return;
    }

    _hallTicketBlockReason = null;
    _hallTicketData = HallTicketResponse(
      rollNo: _currentUser?.rollNo ?? "2024-MS-4011",
      studentName: _currentUser?.name ?? "Vijay Pradhap",
      degree: "M.C.A. (Master of Computer Applications) - CBCS",
      semester: "Semester IV (End Semester Examinations Nov 2026)",
      examCenter: "Multi-Purpose Examination Complex, Block A",
      instructions: "1. Candidate must bring this Hall Ticket along with valid GRI Identity Card.\n2. Programmable calculators and cellular phones are strictly prohibited in the exam hall.\n3. Candidate must be seated 15 minutes before exam commencement.",
      subjects: [
        ExamSubject(code: "MCA-401", title: "Cloud Native Computing & Microservices", date: "16 Nov 2026", session: "10:00 AM - 01:00 PM", venue: "Hall 201"),
        ExamSubject(code: "MCA-402", title: "Mobile Application Engineering & Compose", date: "19 Nov 2026", session: "10:00 AM - 01:00 PM", venue: "Hall 204"),
        ExamSubject(code: "MCA-403", title: "Enterprise Database Systems & Cloud", date: "23 Nov 2026", session: "10:00 AM - 01:00 PM", venue: "Hall 201"),
        ExamSubject(code: "GRI-VAP", title: "Gandhian Philosophy & Rural Leadership", date: "26 Nov 2026", session: "10:00 AM - 12:00 PM", venue: "Auditorium"),
      ],
    );
    notifyListeners();
  }

  void clearHallTicket() {
    _hallTicketData = null;
    _hallTicketBlockReason = null;
    notifyListeners();
  }

  // Grievances
  void submitGrievance(String category, String subject, String description) {
    final newId = _grievances.isEmpty
        ? 1
        : _grievances.map((g) => g.id).reduce((a, b) => a > b ? a : b) + 1;
    final ticket = "GRV-2026-${1060 + newId}";
    _grievances.insert(
      0,
      GrievanceModel(
        id: newId,
        ticketNumber: ticket,
        category: category,
        subject: subject,
        description: description,
        status: "SUBMITTED",
        studentRollNo: _currentUser?.rollNo ?? "2024-MS-4011",
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    LocalDataStoreService.instance.saveGrievances(_grievances);
    _queueCloudOp('grievances', _grievances.first.toMap());
    _showNotification("Grievance $ticket submitted successfully.");

    // Log Activity & Dispatch Telegram notification if configured
    ActivityLoggingService.instance.logEvent(
      userId: _currentUser?.rollNo ?? _currentUser?.id ?? '2026GRI001',
      action: 'GRIEVANCE_SUBMITTED',
      module: 'SERVICES',
      entityType: 'grievances',
      entityId: ticket,
      metadata: {'category': category, 'subject': subject},
    );
    if (isTelegramConnected && _telegramPreferences.grievanceAlertsEnabled) {
      TelegramBotService.instance.sendTestNotification(
        _currentUser?.rollNo ?? _currentUser?.id ?? '2026GRI001',
        'Grievance ticket $ticket [$category] submitted: "$subject". Status: SUBMITTED.',
      );
    }

    notifyListeners();
  }

  void resolveGrievance(int id, String remarks) {
    final index = _grievances.indexWhere((g) => g.id == id);
    if (index != -1) {
      _grievances[index] = _grievances[index].copyWith(
        status: "RESOLVED",
        resolvedAt: DateTime.now().millisecondsSinceEpoch,
        remarks: remarks,
      );
      LocalDataStoreService.instance.saveGrievances(_grievances);
      _queueCloudOp('grievances', {
        'id': _grievances[index].ticketNumber,
        'status': "RESOLVED",
        'remarks': remarks,
      });
      _showNotification("Ticket ${_grievances[index].ticketNumber} marked resolved.");
      notifyListeners();
    }
  }

  // Circulars
  List<CircularModel> _locallyPublishedCirculars = [];

  int get unreadNotificationsCount {
    return _circulars.where((c) => !c.isRead).length;
  }

  void markAllCircularsRead() {
    for (int i = 0; i < _circulars.length; i++) {
      _circulars[i] = _circulars[i].copyWith(isRead: true);
      _readCircularIds.add(_circulars[i].id);
    }
    _persistCircularReadState();
    notifyListeners();
  }

  void markCircularRead(String id) {
    final index = _circulars.indexWhere((c) => c.id == id);
    if (index != -1) {
      _circulars[index] = _circulars[index].copyWith(isRead: true);
      _readCircularIds.add(id);
      _persistCircularReadState();
      notifyListeners();
    }
  }

  void _persistCircularReadState() {
    final readIds = _circulars.where((c) => c.isRead).map((c) => c.id).toSet();
    LocalDataStoreService.instance.saveReadCircularIds(readIds);
  }

  void publishCircular(String title, String category, String summary, bool isUrgent, String issuedBy) {
    final newCir = CircularModel(
      id: "cir_${DateTime.now().millisecondsSinceEpoch}",
      title: title,
      category: category,
      publishedDate: "Just now",
      summary: summary,
      issuedBy: issuedBy,
      isUrgent: isUrgent,
      isRead: false,
    );
    _locallyPublishedCirculars.insert(0, newCir);
    _circulars.insert(0, newCir);
    LocalDataStoreService.instance
        .savePublishedCirculars(_locallyPublishedCirculars);
    _publishingAuditLogs.insert(
      0,
      PublishingAuditEntry(
        id: "pbl_${DateTime.now().millisecondsSinceEpoch}",
        noticeId: newCir.id,
        title: title,
        author: _currentUser?.name ?? "Administrator",
        authorRole: _currentRole.name,
        authorizedBy: "Statutory Publishing Hub (companion stage ledger)",
        timestamp: "Just now",
        status: "PUBLISHED",
      ),
    );
    if (_noticesEnabled) {
      NotificationService.instance.showNotification(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: isUrgent ? "🚨 GRI URGENT: $title" : "🏛️ GRI Circular: $title",
        body: summary,
        channelId: NotificationService.channelIdOfficial,
        channelName: NotificationService.channelNameOfficial,
      );
    }
    _showNotification("Official Circular published successfully.");
    notifyListeners();
  }

  // Registration & Institutional Workflows
  void submitRegistrationApplication({
    required String name,
    required String email,
    required String mobile,
    required String id,
    required UserRole role,
    required String department,
    String programme = "",
    String yearSemester = "",
    String designation = "",
    String researchTopic = "",
  }) {
    final appId = "APP-2026-${1000 + _applications.length + 1}";
    final newApp = RegistrationApplication(
      id: appId,
      userId: "usr_new_${DateTime.now().millisecondsSinceEpoch}",
      fullName: name,
      email: email,
      mobile: mobile,
      institutionalId: id,
      requestedRole: role,
      department: department,
      programme: programme,
      yearSemester: yearSemester,
      designation: designation,
      researchTopic: researchTopic,
      status: AccountStatus.PENDING_APPROVAL,
      submittedDate: "Just now",
      history: [
        ApplicationHistoryEntry(
          timestamp: "Just now",
          action: "APPLICATION_SUBMITTED",
          actor: name,
          details: "Submitted registration request for ${role.name}.",
        ),
      ],
    );
    _applications.insert(0, newApp);
    LocalDataStoreService.instance.saveApplications(_applications);
    _queueCloudOp('registration_applications', newApp.toMap());
    _isRegistrationWizardOpen = false;
    _showNotification("Application $appId submitted. Pending Registrar approval.");
    notifyListeners();
  }

  void adminApproveApplication(String appId) {
    final index = _applications.indexWhere((a) => a.id == appId);
    if (index != -1) {
      final app = _applications[index];
      final previousStatus = app.status.name;
      _applications[index] = app.copyWith(
        status: AccountStatus.APPROVED,
        history: [
          ...app.history,
          ApplicationHistoryEntry(
            timestamp: "Just now",
            action: "APPROVED",
            actor: _currentUser?.name ?? "Registrar",
            details: "Application verified against official University Admission / Staff rolls.",
          ),
        ],
      );

      final ledger = InstitutionalAuditLog(
        id: "log_${DateTime.now().millisecondsSinceEpoch}",
        timestamp: "Just now",
        adminName: _currentUser?.name ?? "Registrar",
        adminRole: _currentRole.name,
        action: "APPLICATION_APPROVED",
        targetUser: app.fullName,
        targetRole: app.requestedRole.name,
        previousState: previousStatus,
        newState: "APPROVED",
        reasonOrNotes: "Institutional roll credentials authenticated.",
      );
      _auditLogs.insert(0, ledger);

      LocalDataStoreService.instance.saveApplications(_applications);
      LocalDataStoreService.instance.saveAuditLogs(_auditLogs);
      _queueCloudOp('audit_logs', ledger.toMap());
      _queueCloudOp('registration_applications', _applications[index].toMap());

      closeAdminReviewModal();
      _showNotification("Approved application for ${app.fullName}.");
      notifyListeners();
    }
  }

  void adminRejectApplication(String appId, String reason) {
    final index = _applications.indexWhere((a) => a.id == appId);
    if (index != -1) {
      final app = _applications[index];
      final previousStatus = app.status.name;
      _applications[index] = app.copyWith(
        status: AccountStatus.REJECTED,
        rejectionReason: reason,
        history: [
          ...app.history,
          ApplicationHistoryEntry(
            timestamp: "Just now",
            action: "REJECTED",
            actor: _currentUser?.name ?? "Registrar",
            details: "Rejected: $reason",
          ),
        ],
      );

      final ledger = InstitutionalAuditLog(
        id: "log_${DateTime.now().millisecondsSinceEpoch}",
        timestamp: "Just now",
        adminName: _currentUser?.name ?? "Registrar",
        adminRole: _currentRole.name,
        action: "APPLICATION_REJECTED",
        targetUser: app.fullName,
        targetRole: app.requestedRole.name,
        previousState: previousStatus,
        newState: "REJECTED",
        reasonOrNotes: reason,
      );
      _auditLogs.insert(0, ledger);

      LocalDataStoreService.instance.saveApplications(_applications);
      LocalDataStoreService.instance.saveAuditLogs(_auditLogs);
      _queueCloudOp('audit_logs', ledger.toMap());
      _queueCloudOp('registration_applications', _applications[index].toMap());

      closeAdminReviewModal();
      _showNotification("Application rejected.");
      notifyListeners();
    }
  }

  void adminRequestMoreInformation(String appId, String query) {
    final index = _applications.indexWhere((a) => a.id == appId);
    if (index != -1) {
      final app = _applications[index];
      _applications[index] = app.copyWith(
        status: AccountStatus.UNDER_REVIEW,
        adminQuery: query,
        history: [
          ...app.history,
          ApplicationHistoryEntry(
            timestamp: "Just now",
            action: "QUERY_POSTED",
            actor: _currentUser?.name ?? "Registrar",
            details: "Registrar Query: $query",
          ),
        ],
      );

      LocalDataStoreService.instance.saveApplications(_applications);
      _queueCloudOp('registration_applications', _applications[index].toMap());

      closeAdminReviewModal();
      _showNotification("Query sent to applicant.");
      notifyListeners();
    }
  }

  void submitApplicantClarification(String appId, String response) {
    final index = _applications.indexWhere((a) => a.id == appId);
    if (index != -1) {
      final app = _applications[index];
      _applications[index] = app.copyWith(
        applicantResponse: response,
        history: [
          ...app.history,
          ApplicationHistoryEntry(
            timestamp: "Just now",
            action: "RESPONSE_SUBMITTED",
            actor: app.fullName,
            details: "Applicant response: $response",
          ),
        ],
      );
      LocalDataStoreService.instance.saveApplications(_applications);
      _queueCloudOp('registration_applications', _applications[index].toMap());
      if (_currentUser != null && _currentUser!.applicationId == appId) {
        _currentUser = _currentUser!.copyWith(
          applicantClarificationResponse: response,
        );
      }
      _showNotification("Your response has been sent to the University Directorate.");
      notifyListeners();
    }
  }

  // Staff Leave
  void applyStaffLeave(String type, String from, String to, String reason) {
    final record = StaffLeaveRecord(
      id: "lv_${DateTime.now().millisecondsSinceEpoch}",
      leaveType: type,
      days: 1,
      fromDate: from,
      toDate: to,
      status: "SUBMITTED",
      reason: reason,
    );
    _leaveRecords.insert(0, record);
    LocalDataStoreService.instance.saveLeaveRecords(_leaveRecords);
    _queueCloudOp('faculty_leaves', {
      ...record.toMap(),
      'owner_id': _currentUser?.rollNo ?? '',
      'owner_name': _currentUser?.name ?? '',
    });
    _showNotification("Leave request submitted for approval.");
    notifyListeners();
  }

  // Document Authenticity Verification
  /// Evidence-based verification: format validation, check-digit checksum
  /// recomputation, and lookup on the verification register (locally mirrored
  /// from the Supabase `document_certificates` table when available). The
  /// result never overstates what was actually found.
  void verifyDocumentAuthenticity(String docCode) {
    final result = DocumentCertificationService.instance.verify(docCode);
    _verifiedDocumentStatus = result.message;
    _showNotification(
      result.isAuthentic ? "Document verified as authentic." : "Document could not be verified.",
    );
    notifyListeners();
  }

  // Cloud & Official Web Sync
  /// Pending cloud operations are recorded on-device even without network or
  /// credentials and are flushed here whenever a backend is reachable.
  Future<void> _queueCloudOp(String table, Map<String, dynamic> payload) async {
    try {
      final ops = await LocalDataStoreService.instance.loadPendingCloudOps();
      ops.add({'table': table, 'payload': payload});
      await LocalDataStoreService.instance.savePendingCloudOps(ops);
      _pendingSyncCount = ops.length;
      notifyListeners();
    } catch (_) {
      // Vault unavailable: the operation stays effective locally only.
    }
  }

  Future<void> _drainPendingCloudOps() async {
    if (!SupabaseService.instance.isInitialized) return;
    try {
      final store = LocalDataStoreService.instance;
      final ops = await store.loadPendingCloudOps();
      if (ops.isEmpty) {
        _pendingSyncCount = 0;
        return;
      }
      final remaining = <Map<String, dynamic>>[];
      for (final op in ops) {
        final table = op['table']?.toString() ?? '';
        final payload = (op['payload'] as Map<String, dynamic>?) ?? const {};
        bool ok;
        switch (table) {
          case 'grievances':
            ok = await SupabaseService.instance
                .pushGrievance(SupabaseService.cloudGrievanceRow(payload));
            break;
          case 'registration_applications':
            ok = await SupabaseService.instance.pushApplication(payload);
            break;
          case 'audit_logs':
            ok = await SupabaseService.instance
                .pushAuditLog(SupabaseService.cloudAuditRow(payload));
            break;
          case 'faculty_leaves':
            ok = await SupabaseService.instance
                .pushLeaveRecord(SupabaseService.cloudLeaveRow(payload));
            break;
          case 'attendance_registers':
            ok = await SupabaseService.instance
                .pushRollCallRecord(SupabaseService.cloudRollCallRow(payload));
            break;
          case 'student_courses':
            final id = payload['id'];
            if (id == null) {
              ok = false;
            } else {
              ok = await SupabaseService.instance.updateRecord(
                'student_courses', 'id', id,
                payload..remove('id'),
              );
            }
            break;
          default:
            ok = false;
        }
        if (!ok) {
          remaining.add(op);
        }
      }
      await store.savePendingCloudOps(remaining);
      _pendingSyncCount = remaining.length;
      _ktorServerStatus = SupabaseService.instance.dataModeLabel;
    } catch (_) {
      // Network/backend failure keeps the queue intact for the next attempt.
    }
  }

  Future<void> triggerCloudSync() async {
    _isSyncing = true;
    notifyListeners();

    // Concurrently refresh official website announcements and the cloud
    // register; a missing backend degrades to cache + vault without error noise.
    await syncOfficialWebsite(force: true);

    if (SupabaseService.instance.isInitialized) {
      await _drainPendingCloudOps();

      final cloudCirculars = await SupabaseService.instance.fetchPublishedCirculars();
      if (cloudCirculars != null && cloudCirculars.isNotEmpty) {
        final live = cloudCirculars
            .map((row) => CircularModel(
                  id: row['id']?.toString() ?? '',
                  title: row['title']?.toString() ?? '',
                  category: row['category']?.toString() ?? '',
                  publishedDate: row['date']?.toString() ?? '',
                  summary: row['summary']?.toString() ?? '',
                  issuedBy: row['issued_by']?.toString() ?? '',
                  isUrgent: row['urgent'] as bool? ?? false,
                  isRead: _readCircularIds.contains(row['id']?.toString() ?? ''),
                ))
            .toList();
        _circulars = [..._locallyPublishedCirculars, ...live];
      }

      final certs = await SupabaseService.instance.fetchCertificates();
      if (certs != null && certs.isNotEmpty) {
        DocumentCertificationService.instance.mergeCloudRecords(certs);
      }
      _ktorServerStatus = SupabaseService.instance.dataModeLabel;
    } else {
      _ktorServerStatus = SupabaseService.instance.dataModeLabel;
    }

    _isSyncing = false;
    _lastSyncTimestamp = DateTime.now();
    _showNotification(_pendingSyncCount > 0
        ? "Sync complete for available sources. $_pendingSyncCount record(s) queued for the cloud backend."
        : "Official website and records synchronized.");
    notifyListeners();
  }

  // AI Assistant (GRI-Sahayak) — Multi-User Isolated Conversations
  List<ChatConversation> _conversations = [];
  String? _activeConversationId;
  String _chatLanguage = 'auto';
  bool _isSahayakTyping = false;

  List<ChatConversation> get conversations => List.unmodifiable(_conversations);
  String? get activeConversationId => _activeConversationId;
  String get chatLanguage => _chatLanguage;
  bool get isSahayakTyping => _isSahayakTyping;

  String get _activeChatUserId =>
      _currentUser?.id ?? _currentUser?.rollNo ?? 'guest';

  void setChatLanguage(String lang) {
    _chatLanguage = lang;
    notifyListeners();
  }

  Future<void> loadConversationsForCurrentUser() async {
    final uid = _activeChatUserId;
    final loaded = await LocalDataStoreService.instance.loadUserConversations(uid);
    _conversations = loaded;
    if (_conversations.isEmpty) {
      await createNewConversation(notify: false);
    } else {
      _activeConversationId = _conversations.first.id;
      _sahayakMessages = List<SahayakMessage>.from(_conversations.first.messages);
    }
    notifyListeners();
  }

  Future<void> createNewConversation({bool notify = true}) async {
    final uid = _activeChatUserId;
    final now = DateTime.now();
    final id = 'conv_${now.millisecondsSinceEpoch}';
    final initMsg = SahayakMessage(
      id: 'msg_init_${now.millisecondsSinceEpoch}',
      conversationId: id,
      text: _chatLanguage == 'ta'
          ? 'வணக்கம்! நான் காந்திகிராம கிராமியப் பல்கலைக்கழகத்தின் GRI-Sahayak AI உதவியாளர். சேர்க்கை, பாடத்திட்டம், தேர்வுகள், வருகை, விடுதி மற்றும் போக்குவரத்து குறித்து கேளுங்கள்.'
          : 'Vanakkam! I am GRI-Sahayak, your institutional guide for The Gandhigram Rural Institute (Deemed to be University). Ask me about Admissions 2026, CBCS courses, examinations, attendance criteria, hostels, library facilities, or transport.',
      isUser: false,
      source: 'ruraluniv.ac.in',
      sources: const ['https://ruraluniv.ac.in/'],
      grounded: true,
      timestamp: _currentFormattedTime(),
    );
    final conv = ChatConversation(
      id: id,
      userId: uid,
      title: 'New Conversation',
      userRoleSnapshot: currentRole.name,
      createdAt: now,
      updatedAt: now,
      messages: [initMsg],
    );
    _conversations.insert(0, conv);
    _activeConversationId = id;
    _sahayakMessages = List<SahayakMessage>.from(conv.messages);
    await LocalDataStoreService.instance.saveUserConversations(uid, _conversations);
    if (notify) notifyListeners();
  }

  void selectConversation(String conversationId) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) return;
    _activeConversationId = conversationId;
    _sahayakMessages = List<SahayakMessage>.from(_conversations[idx].messages);
    notifyListeners();
  }

  Future<void> renameConversation(String conversationId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) return;
    _conversations[idx] = _conversations[idx].copyWith(
      title: trimmed,
      updatedAt: DateTime.now(),
    );
    await LocalDataStoreService.instance.saveUserConversations(_activeChatUserId, _conversations);
    notifyListeners();
  }

  Future<void> deleteConversation(String conversationId) async {
    _conversations.removeWhere((c) => c.id == conversationId);
    unawaited(SupabaseService.instance.deleteCloudConversation(conversationId));
    if (_conversations.isEmpty) {
      await createNewConversation(notify: false);
    } else if (_activeConversationId == conversationId) {
      _activeConversationId = _conversations.first.id;
      _sahayakMessages = List<SahayakMessage>.from(_conversations.first.messages);
    }
    await LocalDataStoreService.instance.saveUserConversations(_activeChatUserId, _conversations);
    notifyListeners();
  }

  void clearSensitiveChatOnLogout() {
    _conversations = [];
    _activeConversationId = null;
    _sahayakMessages = [];
    _isSahayakTyping = false;
    notifyListeners();
  }

  String _currentFormattedTime() {
    final now = DateTime.now();
    return "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";
  }

  Future<void> sendSahayakMessage(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    if (_sahayakMessages.isNotEmpty &&
        _sahayakMessages.last.isUser &&
        _sahayakMessages.last.text == trimmed) {
      return;
    }

    if (_activeConversationId == null || _conversations.isEmpty) {
      await createNewConversation(notify: false);
    }

    final userMsg = SahayakMessage(
      id: "msg_${DateTime.now().millisecondsSinceEpoch}",
      conversationId: _activeConversationId,
      text: trimmed,
      isUser: true,
      language: _chatLanguage,
      timestamp: _currentFormattedTime(),
    );

    _sahayakMessages.add(userMsg);
    _syncActiveConversation(titleHint: trimmed);
    _isSahayakTyping = true;
    notifyListeners();

    // 1. Try authenticated cloud RAG Edge Function first
    final cloud = await SupabaseService.instance.invokeSahayakChat(
      query: trimmed,
      conversationId: _activeConversationId,
      language: _chatLanguage,
    );

    SahayakMessage aiMsg;
    if (cloud != null && cloud['reply'] != null) {
      final srcs = (cloud['sources'] as List?)?.map((e) => e.toString()).toList() ?? const [];
      aiMsg = SahayakMessage(
        id: "msg_ai_${DateTime.now().millisecondsSinceEpoch}",
        conversationId: _activeConversationId,
        text: cloud['reply'].toString(),
        isUser: false,
        source: srcs.isNotEmpty ? srcs.first : null,
        sources: srcs,
        confidence: (cloud['confidence'] as num?)?.toDouble() ?? 0.85,
        grounded: cloud['grounded'] as bool? ?? srcs.isNotEmpty,
        timestamp: _currentFormattedTime(),
      );
    } else {
      // 2. Deterministic offline bilingual RAG fallback
      final reply = SahayakKnowledgeEngine.instance.answer(
        trimmed,
        circulars: _circulars,
        routes: _transportRoutes,
        history: _sahayakMessages,
        userRole: currentRole.name,
        courses: _courses,
        preferredLanguage: _chatLanguage,
        userCgpa: _currentUser?.cgpa,
      );
      aiMsg = SahayakMessage(
        id: "msg_ai_${DateTime.now().millisecondsSinceEpoch}",
        conversationId: _activeConversationId,
        text: reply.text,
        isUser: false,
        timestamp: _currentFormattedTime(),
        source: reply.sources.isNotEmpty ? reply.sources.first : null,
        sources: reply.sources,
        confidence: reply.confidence,
        grounded: reply.grounded,
      );
    }

    _isSahayakTyping = false;
    _sahayakMessages.add(aiMsg);
    _syncActiveConversation();
    notifyListeners();
  }

  void _syncActiveConversation({String? titleHint}) {
    final idx = _conversations.indexWhere((c) => c.id == _activeConversationId);
    if (idx == -1) return;
    final cur = _conversations[idx];
    final nextTitle = (cur.title == 'New Conversation' && titleHint != null)
        ? (titleHint.length > 42 ? '${titleHint.substring(0, 42)}...' : titleHint)
        : cur.title;
    _conversations[idx] = cur.copyWith(
      title: nextTitle,
      updatedAt: DateTime.now(),
      messages: List<SahayakMessage>.from(_sahayakMessages),
    );
    LocalDataStoreService.instance.saveUserConversations(_activeChatUserId, _conversations);
    LocalDataStoreService.instance.saveSahayakMessages(_sahayakMessages);
  }

  Future<void> retryLastFailedMessage() async {
    for (int i = _sahayakMessages.length - 1; i >= 0; i--) {
      if (_sahayakMessages[i].isUser) {
        final q = _sahayakMessages[i].text;
        await sendSahayakMessage(q);
        return;
      }
    }
  }

  void clearSahayakHistory() {
    createNewConversation();
  }

  // ------------------------------------------------------------------
  // Telegram Bot Integration Actions & Telemetry
  // ------------------------------------------------------------------

  Future<String?> initiateTelegramLinking() async {
    _isTelegramLoading = true;
    _telegramError = null;
    notifyListeners();

    try {
      final userId = _currentUser?.rollNo ?? _currentUser?.id ?? '2026GRI001';
      final link = await TelegramBotService.instance.initiateDeepLinkConnect(userId);
      _isTelegramLoading = false;
      notifyListeners();
      return link;
    } catch (e) {
      _telegramError = 'Failed to generate linking token: $e';
      _isTelegramLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> disconnectTelegram() async {
    _isTelegramLoading = true;
    _telegramError = null;
    notifyListeners();

    try {
      final userId = _currentUser?.rollNo ?? _currentUser?.id ?? '2026GRI001';
      final ok = await TelegramBotService.instance.disconnectTelegram(userId);
      if (ok) {
        _telegramConnection = await LocalDataStoreService.instance.loadTelegramConnection();
        _showNotification("Telegram account disconnected.");
      }
      _isTelegramLoading = false;
      notifyListeners();
      return ok;
    } catch (e) {
      _telegramError = 'Failed to disconnect: $e';
      _isTelegramLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendTelegramTestMessage(String message) async {
    _isTelegramLoading = true;
    _telegramError = null;
    notifyListeners();

    try {
      final userId = _currentUser?.rollNo ?? _currentUser?.id ?? '2026GRI001';
      final ok = await TelegramBotService.instance.sendTestNotification(userId, message);
      _telegramMessages = await TelegramBotService.instance.fetchMessageHistory(userId);
      _isTelegramLoading = false;
      if (ok) {
        _showNotification("Telegram test alert dispatched.");
      } else {
        _showNotification("Failed to send Telegram alert.");
      }
      notifyListeners();
      return ok;
    } catch (e) {
      _telegramError = 'Message dispatch error: $e';
      _isTelegramLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshTelegramStatus() async {
    _isTelegramLoading = true;
    _telegramError = null;
    notifyListeners();

    try {
      final userId = _currentUser?.rollNo ?? _currentUser?.id ?? '2026GRI001';
      _telegramConnection = await TelegramBotService.instance.fetchConnectionStatus(userId);
      _telegramMessages = await TelegramBotService.instance.fetchMessageHistory(userId);
      _telegramPreferences = await LocalDataStoreService.instance.loadTelegramPreferences();
    } catch (e) {
      _telegramError = 'Status refresh error: $e';
    } finally {
      _isTelegramLoading = false;
      notifyListeners();
    }
  }

  Future<void> setTelegramNotificationPreferences(
    TelegramNotificationPreferences prefs,
  ) async {
    _telegramPreferences = prefs;
    notifyListeners();
    final userId = _currentUser?.rollNo ?? _currentUser?.id ?? '2026GRI001';
    await TelegramBotService.instance.updatePreferences(userId, prefs);
  }
}
