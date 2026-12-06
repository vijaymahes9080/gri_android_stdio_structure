import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gri_app/main.dart';
import 'package:gri_app/providers/gri_provider.dart';
import 'package:gri_app/services/official_catalog_service.dart';
import 'package:gri_app/services/seed_data_service.dart';
import 'package:gri_app/utils/gri_colors.dart';

import 'package:gri_app/screens/about_gri_heritage_screen.dart';
import 'package:gri_app/screens/academics_hub_screen.dart';
import 'package:gri_app/screens/admin_approval_center_screen.dart';
import 'package:gri_app/screens/admin_directory_screen.dart';
import 'package:gri_app/screens/admissions_prospectus_screen.dart';
import 'package:gri_app/screens/application_status_screen.dart';
import 'package:gri_app/screens/ask_gri_ai_screen.dart';
import 'package:gri_app/screens/auth_forgot_password_screen.dart';
import 'package:gri_app/screens/auth_login_screen.dart';
import 'package:gri_app/screens/auth_register_screen.dart';
import 'package:gri_app/screens/campus_facilities_screen.dart';
import 'package:gri_app/screens/campus_map_screen.dart';
import 'package:gri_app/screens/contact_campus_info_screen.dart';
import 'package:gri_app/screens/department_detail_screen.dart';
import 'package:gri_app/screens/document_vault_screen.dart';
import 'package:gri_app/screens/events_notices_screen.dart';
import 'package:gri_app/screens/examination_services_screen.dart';
import 'package:gri_app/screens/faculty_directory_screen.dart';
import 'package:gri_app/screens/faculty_staff_portal_screen.dart';
import 'package:gri_app/screens/global_website_search_screen.dart';
import 'package:gri_app/screens/governance_leadership_screen.dart';
import 'package:gri_app/screens/grievance_submission_screen.dart';
import 'package:gri_app/screens/home_dashboard_screen.dart';
import 'package:gri_app/screens/hostel_services_screen.dart';
import 'package:gri_app/screens/institutional_activities_hub.dart';
import 'package:gri_app/screens/institutional_article_screen.dart';
import 'package:gri_app/screens/institutional_fee_payment_screen.dart';
import 'package:gri_app/screens/institutional_services_screen.dart';
import 'package:gri_app/screens/institutional_transparency_centre.dart';
import 'package:gri_app/screens/media_gallery_screen.dart';
import 'package:gri_app/screens/notifications_center_screen.dart';
import 'package:gri_app/screens/official_document_center_screen.dart';
import 'package:gri_app/screens/official_portals_gateway_screen.dart';
import 'package:gri_app/screens/research_innovation_hub.dart';
import 'package:gri_app/screens/rural_engagement_hub.dart';
import 'package:gri_app/screens/scholarships_welfare_screen.dart';
import 'package:gri_app/screens/schools_programmes_hub_screen.dart';
import 'package:gri_app/screens/settings_screen.dart';
import 'package:gri_app/screens/student_services_hub_screen.dart';
import 'package:gri_app/screens/telegram_integration_screen.dart';
import 'package:gri_app/screens/transport_info_screen.dart';

class ScreenCase {
  final String name;
  final Widget Function() build;
  final bool bodyOnly;
  const ScreenCase(this.name, this.build, {this.bodyOnly = false});
}

final cases = <ScreenCase>[
  ScreenCase('AboutGriHeritage', () => const AboutGriHeritageScreen()),
  ScreenCase('AcademicsHub', () => const AcademicsHubScreen(), bodyOnly: true),
  ScreenCase('AdminApprovalCenter', () => const AdminApprovalCenterScreen(), bodyOnly: true),
  ScreenCase('AdminDirectory', () => const AdminDirectoryScreen(), bodyOnly: true),
  ScreenCase('AdmissionsProspectus', () => const AdmissionsProspectusScreen()),
  ScreenCase('ApplicationStatus', () => const ApplicationStatusScreen(), bodyOnly: true),
  ScreenCase('AskGriAi', () => const AskGriAiScreen(), bodyOnly: true),
  ScreenCase('AuthForgotPassword', () => const AuthForgotPasswordScreen()),
  ScreenCase('AuthLogin', () => const AuthLoginScreen()),
  ScreenCase('AuthRegister', () => const AuthRegisterScreen()),
  ScreenCase('CampusFacilities', () => const CampusFacilitiesScreen()),
  ScreenCase('CampusMap', () => const CampusMapScreen()),
  ScreenCase('ContactCampusInfo', () => const ContactCampusInfoScreen()),
  ScreenCase(
    'DepartmentDetail',
    () => const DepartmentDetailScreen(
      departmentId: 'cs',
      departmentName: 'Department of Computer Science',
      schoolName: 'School of Sciences & Rural Technology',
      hodName: 'Dr. P. Shanmugam',
      email: 'cs@ruraluniv.ac.in',
      phone: '0451-2452371',
      sourceUrl: 'https://www.ruraluniv.ac.in/',
    ),
  ),
  ScreenCase('DocumentVault', () => const DocumentVaultScreen()),
  ScreenCase('EventsNotices', () => const EventsNoticesScreen()),
  ScreenCase('ExaminationServices', () => const ExaminationServicesScreen()),
  ScreenCase('FacultyDirectory', () => const FacultyDirectoryScreen()),
  ScreenCase('FacultyStaffPortal', () => const FacultyStaffPortalScreen(), bodyOnly: true),
  ScreenCase('GlobalWebsiteSearch', () => const GlobalWebsiteSearchScreen()),
  ScreenCase('GovernanceLeadership', () => const GovernanceLeadershipScreen()),
  ScreenCase('GrievanceSubmission', () => const GrievanceSubmissionScreen()),
  ScreenCase('HomeDashboard', () => const HomeDashboardScreen(), bodyOnly: true),
  ScreenCase('HostelServices', () => const HostelServicesScreen()),
  ScreenCase('InstitutionalActivities', () => const InstitutionalActivitiesHub()),
  ScreenCase(
    'InstitutionalArticle',
    () => const InstitutionalArticleScreen(
      title: 'National Accreditation and Institutional Quality',
      category: 'Quality',
      sourceUrl: 'https://www.ruraluniv.ac.in/',
      summary: 'Verified institutional profile summary used for layout checking.',
      keyPoints: ['Accredited institution', 'Rural focus', 'Nai Talim'],
    ),
  ),
  ScreenCase('InstitutionalFeePayment', () => const InstitutionalFeePaymentScreen()),
  ScreenCase('InstitutionalServices', () => const InstitutionalServicesScreen()),
  ScreenCase('InstitutionalTransparency', () => const InstitutionalTransparencyCentre()),
  ScreenCase('MediaGallery', () => const MediaGalleryScreen()),
  ScreenCase('NotificationsCenter', () => const NotificationsCenterScreen()),
  ScreenCase('OfficialDocumentCenter', () => const OfficialDocumentCenterScreen(), bodyOnly: true),
  ScreenCase('OfficialPortalsGateway', () => const OfficialPortalsGatewayScreen()),
  ScreenCase('ResearchInnovation', () => const ResearchInnovationHub()),
  ScreenCase('RuralEngagement', () => const RuralEngagementHub()),
  ScreenCase('ScholarshipsWelfare', () => const ScholarshipsWelfareScreen()),
  ScreenCase('SchoolsProgrammes', () => const SchoolsProgrammesHubScreen()),
  ScreenCase('Settings', () => const SettingsScreen()),
  ScreenCase('StudentServices', () => const StudentServicesHubScreen(), bodyOnly: true),
  ScreenCase('TelegramIntegration', () => const TelegramIntegrationScreen()),
  ScreenCase('TransportInfo', () => const TransportInfoScreen()),
];

const sizes = <String, Size>{
  'small-320x568': Size(320, 568),
  'phone-360x780': Size(360, 780),
  'tablet-800x1280': Size(800, 1280),
};

bool isLayoutIssue(Object e) {
  final s = e.toString();
  return s.contains('overflowed') ||
      s.contains('unbounded') ||
      s.contains('RenderFlex') ||
      s.contains('forces an infinite') ||
      s.contains('BoxConstraints') ||
      s.contains('RenderBox') ||
      s.contains('ParentDataWidget');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SeedDataService.instance.loadSeedData();
    await OfficialCatalogService.instance.ensureLoaded();
  });

  final failures = <String>[];
  var currentCase = '';

  for (final sizeEntry in sizes.entries) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('all screens @ ${sizeEntry.key} scale $scale', (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = sizeEntry.value;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final previousOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          final text = details.exception.toString();
          if (isLayoutIssue(details.exception)) {
            final context = details.context?.toString() ?? '';
            failures.add(
              '$currentCase @ ${sizeEntry.key} x$scale: '
              '${text.split('\n').first} | $context',
            );
          }
        };
        addTearDown(() => FlutterError.onError = previousOnError);

        for (final c in cases) {
          currentCase = c.name;
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create: (_) => GriProvider(),
              child: MaterialApp(
                theme: GriColors.lightTheme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
                home: c.bodyOnly
                    ? Scaffold(body: SafeArea(child: c.build()))
                    : c.build(),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          // Clear any non-layout exception noise (e.g. network images).
          tester.takeException();

          // Walk every scrollable so lazily-built content also gets laid out.
          for (var round = 0; round < 8; round++) {
            final scrollables = find.byType(Scrollable).evaluate().toList();
            if (scrollables.isEmpty) break;
            for (var i = 0; i < scrollables.length; i++) {
              final widget = scrollables[i].widget as Scrollable;
              final reversed = widget.axisDirection == AxisDirection.up ||
                  widget.axisDirection == AxisDirection.left;
              final offset = widget.axisDirection == AxisDirection.up ||
                      widget.axisDirection == AxisDirection.down
                  ? Offset(0, reversed ? 400 : -400)
                  : Offset(reversed ? 400 : -400, 0);
              try {
                await tester.drag(find.byType(Scrollable).at(i), offset);
                await tester.pump(const Duration(milliseconds: 120));
                tester.takeException();
              } catch (_) {
                // Ignore drag misses; layout errors are surfaced above.
              }
            }
          }
        }
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }

  tearDownAll(() {
    if (failures.isEmpty) {
      // ignore: avoid_print
      print('OVERFLOW-CRAWL: no layout failures');
    } else {
      // ignore: avoid_print
      print('OVERFLOW-CRAWL FAILURES (${failures.length}):');
      for (final f in failures) {
        // ignore: avoid_print
        print(' - $f');
      }
    }
  });
}
