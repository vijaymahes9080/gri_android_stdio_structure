import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class Config {
  final String label;
  final Size size;
  final double scale;
  const Config(this.label, this.size, this.scale);
}

final configs = <Config>[
  const Config('phone-360x780', Size(360, 780), 1.0),
  const Config('phone-360x780@1.3', Size(360, 780), 1.3),
  const Config('small-320x568', Size(320, 568), 1.0),
  const Config('tablet-800x1280', Size(800, 1280), 1.0),
];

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

final failures = <String>[];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SeedDataService.instance.loadSeedData();
    await OfficialCatalogService.instance.ensureLoaded();
  });

  for (final cfg in configs) {
    for (final c in cases) {
      testWidgets('${c.name} @ ${cfg.label}', (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = cfg.size;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        void check(String phase) {
          while (true) {
            final error = tester.takeException();
            if (error == null) break;
            if (isLayoutIssue(error)) {
              failures.add(
                '${c.name} @ ${cfg.label} [$phase]:\n${error.toString()}',
              );
            }
          }
        }

        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => GriProvider(),
            child: MaterialApp(
              theme: GriColors.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(cfg.scale),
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
        await tester.pump(const Duration(milliseconds: 400));
        check('initial');

        for (var round = 0; round < 3; round++) {
          final scrollables = find.byType(Scrollable).evaluate().toList();
          if (scrollables.isEmpty) break;
          for (var i = 0; i < scrollables.length; i++) {
            final widget = scrollables[i].widget as Scrollable;
            final vertical = widget.axisDirection == AxisDirection.up ||
                widget.axisDirection == AxisDirection.down;
            final reversed = widget.axisDirection == AxisDirection.up ||
                widget.axisDirection == AxisDirection.left;
            final delta = reversed ? 400.0 : -400.0;
            try {
              await tester.drag(
                find.byType(Scrollable).at(i),
                vertical ? Offset(0, delta) : Offset(delta, 0),
              );
              await tester.pump(const Duration(milliseconds: 120));
              check('scroll$round.$i');
            } catch (_) {}
          }
        }
        // ignore: avoid_print
        print('PAGE-OK ${c.name} @ ${cfg.label}');
      }, timeout: const Timeout(Duration(seconds: 30)));
    }
  }

  tearDownAll(() {
    final unique = failures.toSet().toList();
    final path = '${Directory.systemTemp.path}/gri_overflow_details.txt';
    File(path).writeAsStringSync(unique.join('\n\n=====\n\n'));
    // ignore: avoid_print
    print('OVERFLOW-CRAWL FAILURES (${unique.length}) -> $path');
    for (final f in unique) {
      // ignore: avoid_print
      print(' - ${f.split('\n').first}');
    }
  });
}
