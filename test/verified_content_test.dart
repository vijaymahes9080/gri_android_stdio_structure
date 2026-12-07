import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gri_app/providers/gri_provider.dart';
import 'package:gri_app/screens/events_notices_screen.dart';
import 'package:gri_app/screens/faculty_directory_screen.dart';
import 'package:gri_app/screens/grievance_submission_screen.dart';
import 'package:gri_app/screens/hostel_services_screen.dart';
import 'package:gri_app/screens/institutional_activities_hub.dart';
import 'package:gri_app/screens/institutional_services_screen.dart';
import 'package:gri_app/screens/institutional_transparency_centre.dart';
import 'package:gri_app/screens/research_innovation_hub.dart';
import 'package:gri_app/screens/rural_engagement_hub.dart';
import 'package:gri_app/screens/student_services_hub_screen.dart';
import 'package:gri_app/screens/transport_info_screen.dart';
import 'package:gri_app/services/official_catalog_service.dart';
import 'package:gri_app/services/verified_institution_content.dart';

Widget _app(Widget child, {GriProvider? provider}) {
  return ChangeNotifierProvider<GriProvider>(
    create: (_) => provider ?? GriProvider(),
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Verified institutional content', () {
    test('uses audited institutional facts', () {
      expect(VerifiedInstitution.accreditation, contains('A++'));
      expect(VerifiedInstitution.cgpa, '3.58');
      expect(VerifiedInstitution.campusAcres, 207);
      expect(VerifiedInstitution.phone, '0451-2452371');
      expect(VerifiedInstitution.email, 'grucc@ruraluniv.ac.in');
      expect(VerifiedInstitution.website, startsWith('https://'));
    });

    test('services and facilities are non-empty and sourced', () {
      expect(VerifiedContent.services, isNotEmpty);
      expect(VerifiedContent.facilities, isNotEmpty);
      expect(VerifiedContent.events, isNotEmpty);
      for (final service in VerifiedContent.services) {
        expect(service.url, startsWith('https://'), reason: service.id);
      }
      for (final facility in VerifiedContent.facilities) {
        expect(facility.sourceUrl, startsWith('https://'), reason: facility.id);
      }
      expect(VerifiedContent.serviceCategories, contains('Academics'));
    });

    test('OfficialText removes collection artifacts without touching clean text', () {
      expect(OfficialText.clean('Department of Tamil'), 'Department of Tamil');
      expect(OfficialText.clean('Computer ?? Centre \uFFFD'), 'Computer Centre');
      expect(OfficialText.title('??', fallback: 'Fallback'), 'Fallback');
    });
  });

  group('Canonical catalogue', () {
    test('loads the verified dataset and answers grounded queries', () async {
      await OfficialCatalogService.instance.ensureLoaded();
      final catalog = OfficialCatalogService.instance;
      expect(catalog.isLoaded, isTrue);
      expect(catalog.schools, isNotEmpty);
      expect(catalog.units, isNotEmpty);
      expect(catalog.faculty, isNotEmpty);
      expect(catalog.programmes, isNotEmpty);
      expect(catalog.documents, isNotEmpty);
    });
  });

  group('Phase 2 student workspace gate', () {
    testWidgets('student services stay locked until demo workspace is accepted',
        (tester) async {
      final provider = GriProvider();
      await tester.pumpWidget(_app(const StudentServicesHubScreen(),
          provider: provider));
      await tester.pumpAndSettle();

      expect(find.text('Student Workspace'), findsOneWidget);
      expect(provider.isStudentWorkspaceUnlocked, isFalse);
      expect(find.text('Continue to demo workspace'), findsOneWidget);

      await tester.tap(find.text('Continue to demo workspace'));
      await tester.pumpAndSettle();

      expect(provider.isStudentWorkspaceUnlocked, isTrue);
      expect(find.textContaining('Demo workspace'), findsOneWidget);
    });
  });

  group('New verified screens render', () {
    testWidgets('faculty directory shows verified header', (tester) async {
      await OfficialCatalogService.instance.ensureLoaded();
      await tester.pumpWidget(_app(const FacultyDirectoryScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Faculty Directory'), findsOneWidget);
      expect(find.textContaining('VERIFIED FACULTY RECORDS'), findsOneWidget);
    });

    testWidgets('events screen exposes all four boards', (tester) async {
      await OfficialCatalogService.instance.ensureLoaded();
      await tester.pumpWidget(_app(const EventsNoticesScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Events & Notices'), findsOneWidget);
      expect(find.text('Notices'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Tenders'), findsOneWidget);
      expect(find.text('Careers'), findsOneWidget);
    });

    testWidgets('institutional services screen filters verified entries',
        (tester) async {
      await tester.pumpWidget(_app(const InstitutionalServicesScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Institutional Services'), findsOneWidget);
      expect(find.textContaining('VERIFIED OFFICIAL COVERAGE'), findsOneWidget);
    });
  });

  group('Phase 3 connected campus services', () {
    testWidgets('hostel services screen shows verified info and honest enquiry',
        (tester) async {
      await tester.pumpWidget(_app(const HostelServicesScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Hostel Services'), findsOneWidget);
      expect(find.text('Hostels'), findsOneWidget);
      // No fabricated room allocations.
      expect(find.text('Block B, Room 204'), findsNothing);
      expect(find.text('Official infrastructure page'), findsOneWidget);
    });

    testWidgets('transport info screen states live GPS is not published',
        (tester) async {
      await tester.pumpWidget(_app(const TransportInfoScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Campus Transport'), findsOneWidget);
      expect(find.text('Live GPS tracking is not published'), findsOneWidget);
      expect(find.text('Campus location & transport'), findsOneWidget);
    });

    testWidgets('grievance screen is gated behind student workspace',
        (tester) async {
      final provider = GriProvider();
      await tester.pumpWidget(_app(const GrievanceSubmissionScreen(),
          provider: provider));
      await tester.pumpAndSettle();
      expect(find.text('Grievance & Support'), findsOneWidget);
      // Submission disabled until workspace unlocked; honest demo notice shown.
      expect(find.textContaining('not transmitted to the university'),
          findsOneWidget);
      expect(provider.isStudentWorkspaceUnlocked, isFalse);
    });

    testWidgets('transparency centre shows verified disclosures',
        (tester) async {
      await tester.pumpWidget(
          _app(const InstitutionalTransparencyCentre()));
      await tester.pumpAndSettle();
      expect(find.text('Transparency Centre'), findsOneWidget);
      expect(find.textContaining('NAAC'), findsOneWidget);
      expect(find.textContaining('RTI'), findsOneWidget);
    });

    testWidgets('research & innovation hub shows verified research content',
        (tester) async {
      await tester.pumpWidget(_app(const ResearchInnovationHub()));
      await tester.pumpAndSettle();
      expect(find.text('Research & Innovation'), findsOneWidget);
      expect(find.textContaining('Research & Development Cell'),
          findsOneWidget);
    });

    testWidgets('institutional activities hub shows NSS and UBA',
        (tester) async {
      await tester.pumpWidget(_app(const InstitutionalActivitiesHub()));
      await tester.pumpAndSettle();
      expect(find.text('Institutional Activities'), findsOneWidget);
      expect(find.textContaining('National Service Scheme (NSS)'),
          findsOneWidget);
      expect(find.textContaining('Unnat Bharat Abhiyan (UBA)'), findsOneWidget);
    });

    testWidgets('rural engagement hub shows UBA rural engagement',
        (tester) async {
      await tester.pumpWidget(_app(const RuralEngagementHub()));
      await tester.pumpAndSettle();
      expect(find.text('Rural Engagement'), findsOneWidget);
      expect(find.textContaining('Unnat Bharat Abhiyan (UBA)'), findsOneWidget);
      // No fabricated village names or beneficiary statistics.
      expect(find.text('Gandhigram Village'), findsNothing);
      expect(find.textContaining('beneficiaries'), findsNothing);
    });
  });

  group('Campus map asset', () {
    test('ships a downscaled offline copy of the official map', () async {
      expect(VerifiedInstitution.campusMapAsset, startsWith('assets/'));
      final data = await rootBundle.load(VerifiedInstitution.campusMapAsset);
      // The bundled copy must be a real image (the original remote PNG is
      // ~4.9 MB; the downscaled copy is ~0.5 MB).
      expect(data.lengthInBytes, greaterThan(1024));
      expect(data.lengthInBytes, lessThan(4 * 1024 * 1024));
    });

    test('keeps the full-size official map URL for external opening', () {
      expect(
        VerifiedInstitution.campusMapImageUrl,
        contains('ruraluniv.ac.in'),
      );
      expect(VerifiedInstitution.campusMapImageUrl, endsWith('.png'));
    });
  });
}
