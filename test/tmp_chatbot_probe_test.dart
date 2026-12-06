import 'package:flutter_test/flutter_test.dart';
import 'package:gri_app/services/official_catalog_service.dart';
import 'package:gri_app/services/sahayak_knowledge_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await OfficialCatalogService.instance.ensureLoaded();
  });

  test('probe current answers', () {
    final engine = SahayakKnowledgeEngine.instance;
    final queries = <String>[
      'What is the price of coffee in Tokyo?',
      'How do I send a message to the warden?',
      'How can I prevent ragging?',
      "Tell me about Dr. Frank's research",
      'What is my CGPA?',
      'Who is the head of the department?',
      'What is the fee structure?',
      'Tell me about hostel facilities',
      'What are the library timings?',
      'How do I apply for admission?',
      'What is the exam timetable?',
      'Hello',
    ];
    for (final q in queries) {
      final r = engine.answer(q);
      // ignore: avoid_print
      print('Q: $q\n  grounded=${r.grounded} conf=${r.confidence}\n  A: ${r.text.split('\n').first}\n');
    }
  });
}
