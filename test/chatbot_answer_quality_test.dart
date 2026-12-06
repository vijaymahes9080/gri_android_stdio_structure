import 'package:flutter_test/flutter_test.dart';
import 'package:gri_app/models/academic_models.dart';
import 'package:gri_app/services/official_catalog_service.dart';
import 'package:gri_app/services/sahayak_knowledge_engine.dart';

/// Regression suite for the offline answer engine with the full official
/// catalogue loaded. These are the real-world queries that previously produced
/// confidently wrong answers because keyword matching used raw substrings.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await OfficialCatalogService.instance.ensureLoaded();
  });

  SahayakReply ask(String query, {String role = 'STUDENT', String? cgpa}) =>
      SahayakKnowledgeEngine.instance.answer(
        query,
        userRole: role,
        userCgpa: cgpa,
      );

  group('Substring false-positive regressions', () {
    test('"coffee" does not match the fee route', () {
      final reply = ask('What is the price of coffee in Tokyo?');
      expect(reply.grounded, isFalse);
      expect(reply.text.toLowerCase(), isNot(contains('fee amounts')));
    });

    test('"message" does not match the hostel "mess" route', () {
      final reply = ask('How do I send a message to my friend?');
      expect(reply.grounded, isFalse);
    });

    test('"prevent ragging" answers anti-ragging, not the events board', () {
      final reply = ask('How can I prevent ragging?');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('anti-ragging'));
      expect(reply.text.toLowerCase(), isNot(contains('events board')));
    });

    test('a person name is not mistaken for the NAAC "rank" keyword', () {
      final reply = ask("Tell me about Dr. Frank's research");
      expect(reply.text.toLowerCase(), isNot(contains('naac')));
    });
  });

  group('Follow-up detection', () {
    test('"credit" is not mistaken for the follow-up pronoun "it"', () {
      final history = [
        SahayakMessage(
          id: '1',
          text: 'Tell me about hostel facilities',
          isUser: true,
        ),
      ];
      final reply = SahayakKnowledgeEngine.instance.answer(
        'What is my credit score?',
        history: history,
      );
      expect(reply.text.toLowerCase(), isNot(contains('allotment records')));
    });

    test('a genuine "more details" still resolves against the prior turn', () {
      final history = [
        SahayakMessage(
          id: '1',
          text: 'Tell me about hostel facilities',
          isUser: true,
        ),
      ];
      final reply = SahayakKnowledgeEngine.instance.answer(
        'more details',
        history: history,
      );
      expect(reply.text.toLowerCase(), contains('allotment records'));
    });
  });

  group('Personal vs institutional data', () {
    test('"my CGPA" returns the signed-in student value', () {
      final reply = ask('What is my CGPA?', cgpa: '8.92');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('8.92'));
    });

    test('institutional NAAC question still returns the accreditation', () {
      final reply = ask('What is the NAAC grade?');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('A++'));
    });

    test('GUEST cannot read a personal CGPA', () {
      final reply = ask('What is my CGPA?', role: 'GUEST', cgpa: '8.92');
      expect(reply.grounded, isFalse);
      expect(reply.text.toLowerCase(), contains('restricted'));
    });
  });

  group('Leadership lookups', () {
    test('Vice-Chancellor resolves to the right person', () {
      final reply = ask('Who is the Vice Chancellor?');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('Panchanatham'));
    });

    test('Chancellor is not confused with the Vice-Chancellor', () {
      final reply = ask('Who is the Chancellor?');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('Annamalai'));
      expect(reply.text, isNot(contains('Panchanatham')));
    });

    test('Controller of Examinations is not hijacked by the exam route', () {
      final reply = ask('Who is the Controller of Examinations?');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('Sivakumar'));
    });

    test('Dean of a named school resolves to that dean', () {
      final reply = ask('Who is the Dean of Computer Science?');
      expect(reply.grounded, isTrue);
      expect(reply.text.toUpperCase(), contains('KALAVATHI'));
    });

    test('an underspecified department head question abstains honestly', () {
      final reply = ask('Who is the head of the department?');
      expect(reply.grounded, isFalse);
    });
  });

  group('Programme and greeting handling', () {
    test('dotted abbreviation B.Sc. resolves to the programme', () {
      final reply = ask('B.Sc Computer Science');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('computer science'));
    });

    test('a greeting gets a greeting, not a refusal', () {
      final reply = ask('Hello');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('gri-sahayak'));
    });

    test('Tamil greeting answers in Tamil', () {
      final reply = ask('வணக்கம்', role: 'STUDENT');
      final tamilMode = SahayakKnowledgeEngine.instance.answer(
        'Hello',
        preferredLanguage: 'ta',
      );
      expect(SahayakKnowledgeEngine.isTamilText(tamilMode.text), isTrue);
      expect(reply.grounded, isTrue);
    });

    test('notice questions without a matching circular link the notice board',
        () {
      final reply = ask('What is the latest circular?');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('circulars page'));
    });

    test('an out-of-scope question is refused honestly', () {
      final reply = ask('What is the meaning of life?');
      expect(reply.grounded, isFalse);
      expect(reply.confidence, lessThan(0.5));
    });
  });

  group('Single-word questions', () {
    test('"chancellor" returns the Chancellor', () {
      final reply = ask('chancellor');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('Annamalai'));
    });

    test('"dean" lists the deans instead of guessing one', () {
      final reply = ask('dean');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('officials with that role'));
    });

    test('"bsc" lists the verified B.Sc. programmes', () {
      final reply = ask('bsc');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('B.Sc.'));
    });

    test('"syllabus" points to the syllabus corpus', () {
      final reply = ask('syllabus');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('syllabus documents'));
    });

    test('"documents" points to the Official Document Center', () {
      final reply = ask('documents');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('Document Center'));
    });

    test('"courses" gives the programme directory', () {
      final reply = ask('courses');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('programmes'));
    });

    test('"verify eligibility" stays an admission question', () {
      final reply = ask('verify eligibility');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('admissions'));
    });

    test('"certificate" means verification, not a certificate-named course',
        () {
      final reply = ask('certificate');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('e-SANAD'));
      expect(reply.text.toLowerCase(), isNot(contains('two wheeler')));
    });

    test('"mca" lists the student\'s own enrolled MCA courses', () {
      final courses = [
        CourseModel(
          id: 'c1',
          code: 'MCA-401',
          title: 'Cloud Computing',
          credits: 4,
          instructor: 'Dr. A',
          schedule: 'Mon',
          attendancePercent: 88,
          totalClasses: 40,
          attendedClasses: 35,
        ),
      ];
      final reply = SahayakKnowledgeEngine.instance.answer(
        'mca',
        userRole: 'STUDENT',
        courses: courses,
      );
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('MCA-401'));
    });

    test('"placement" abstains honestly because no verified data exists', () {
      final reply = ask('placement');
      expect(reply.grounded, isFalse);
    });
  });

  group('Honest refusal for unknown questions', () {
    test('out-of-scope question says it does not know and will not guess', () {
      final reply = ask('What is the capital of France?');
      expect(reply.grounded, isFalse);
      expect(reply.text.toLowerCase(), contains("don't know"));
      expect(reply.text.toLowerCase(), contains("won't guess"));
    });

    test('bonafide certificate process is not guessed', () {
      final reply = ask('How to get a bonafide certificate?');
      expect(reply.grounded, isFalse);
      expect(reply.text.toLowerCase(), contains('bonafide'));
      expect(reply.text.toLowerCase(), isNot(contains('e-sanad')));
    });

    test('identity questions are answered, not refused', () {
      final reply = ask('Who are you?');
      expect(reply.grounded, isTrue);
      expect(reply.text, contains('GRI-Sahayak'));
    });

    test('capability questions list supported topics', () {
      final reply = ask('What can you do?');
      expect(reply.grounded, isTrue);
      expect(reply.text.toLowerCase(), contains('admissions'));
    });

    test('Tamil refusal states the answer is not known', () {
      final tamil = SahayakKnowledgeEngine.instance.answer(
        'What is the capital of France?',
        preferredLanguage: 'ta',
      );
      expect(tamil.grounded, isFalse);
      expect(tamil.text, contains('தெரியவில்லை'));
    });
  });
}
