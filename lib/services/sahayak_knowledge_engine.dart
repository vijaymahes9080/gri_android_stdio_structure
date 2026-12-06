import '../models/academic_models.dart';
import 'official_rag_service.dart';
import 'retrieval_text.dart';

class SahayakReply {
  final String text;
  final List<String> sources;
  final bool grounded;
  /// Confidence in [0,1]. Grounded replies carry high confidence; fallback and
  /// refused replies carry low confidence so the UI can label them honestly.
  final double confidence;

  const SahayakReply({
    required this.text,
    this.sources = const [],
    this.grounded = false,
    this.confidence = 1.0,
  });
}

class _KnowledgeEntry {
  final List<String> keywords;
  final String answer;
  final List<String> sources;

  /// Localised Tamil answer. Kept beside the English answer so the offline
  /// engine can reply in the language the user selected or typed.
  final String answerTa;

  const _KnowledgeEntry(
    this.keywords,
    this.answer,
    this.sources, {
    this.answerTa = '',
  });
}

/// Local retrieval engine for the GRI-Sahayak assistant.
///
/// Answers are produced by scoring the query against a institutional knowledge
/// corpus. An answer is only attributed to a source when that entry actually
/// matched; the non-grounded fallback never claims an official origin. The
/// engine runs fully offline and requires no external service.
class SahayakKnowledgeEngine {
  static SahayakKnowledgeEngine? _instance;
  static SahayakKnowledgeEngine get instance =>
      _instance ??= SahayakKnowledgeEngine._();
  SahayakKnowledgeEngine._();

  static const String _siteUrl = 'https://ruraluniv.ac.in/';
  static const String _circularsUrl = 'https://ruraluniv.ac.in/notices/circular';
  static const String _libraryUrl = 'https://ruraluniv.ac.in/page/library';
  static const String _cbcsUrl = 'https://ruraluniv.ac.in/page/examination';
  static const String _admissionsUrl = 'https://ruraluniv.samarth.ac.in/index.php/site/login';
  static const String _prospectusUrl =
      'https://www.ruraluniv.ac.in/page/admissions#prospectus';
  static const String _esanadUrl = 'https://ruraluniv.ac.in/page/examination#e-sanad';
  static const String _nirfUrl = 'https://ruraluniv.ac.in/page/disclosures#naac';
  static const String _antiRaggingUrl =
      'https://ruraluniv.ac.in/page/cells#anti-ragging';

  static final List<_KnowledgeEntry> _corpus = [
    const _KnowledgeEntry(
      [
        'admission', 'admissions', 'apply', 'application', 'cuet', 'entrance',
        'eligibility', 'enroll', 'enrollment', 'join', 'seat', 'prospectus',
        'சேர்க்கை', 'விண்ணப்பம்', 'நுழைவு', 'பாடத்திட்டம்',
      ],
      'Admissions at The Gandhigram Rural Institute are conducted through '
          'CUET-UG, CUET-PG and the GRI All-India entrance route. Applicants '
          'register on the Samarth admission portal; the official 2026-27 '
          'prospectus lists programme-wise eligibility, seat matrix and fees.',
      [_admissionsUrl, _prospectusUrl],
      answerTa: 'காந்திகிராம் கிராமிய பல்கலைக்கழகத்தில் சேர்க்கை CUET-UG, '
          'CUET-PG மற்றும் GRI அகில இந்திய நுழைவுத் தேர்வு மூலம் '
          'நடைபெறுகிறது. விண்ணப்பதாரர்கள் Samarth சேர்க்கை இணையதளத்தில் '
          'பதிவு செய்ய வேண்டும்; அதிகாரப்பூர்வ 2026-27 விவரக்குறிப்பு '
          'பாடத்திட்ட வாரியான தகுதி, இட ஒதுக்கீடு மற்றும் கட்டணங்களை '
          'பட்டியலிடுகிறது.',
    ),
    const _KnowledgeEntry(
      [
        'exam', 'exams', 'examination', 'hall', 'ticket', 'hallticket',
        'result', 'results', 'timetable', 'schedule', 'coe',
        'தேர்வு', 'ஹால்', 'டிக்கெட்', 'முடிவு', 'அட்டவணை',
      ],
      'End-semester examinations are conducted under the Choice Based Credit '
          'System (CBCS). Hall tickets are issued only to students holding at '
          'least 75% attendance in every enrolled course, and can be generated '
          'from the Academics hub in this app. Transcript and duplicate-'
          'certificate request forms are published by the Controller of '
          'Examinations.',
      [_circularsUrl, _cbcsUrl],
      answerTa: 'இறுதி செமஸ்டர் தேர்வுகள் தேர்வு அடிப்படையிலான கிரெடிட் '
          'முறையின் (CBCS) கீழ் நடைபெறுகின்றன. ஒவ்வொரு பாடத்திலும் '
          'குறைந்தது 75% வருகை உள்ள மாணவர்களுக்கு மட்டுமே ஹால் டிக்கெட் '
          'வழங்கப்படும்; இந்த செயலியின் கல்விப் பிரிவில் இருந்து '
          'உருவாக்கலாம். மாற்றுச் சான்றிதழ் மற்றும் நகல் சான்றிதழ் '
          'விண்ணப்பப் படிவங்களை தேர்வுக் கட்டுப்பாட்டாளர் அலுவலகம் '
          'வெளியிடுகிறது.',
    ),
    const _KnowledgeEntry(
      [
        'attendance', 'condonation', 'shortage', 'leave',
        'வருகை', 'விடுப்பு', 'குறைவு',
      ],
      'Academic regulations require a minimum of 75% attendance in each '
          'course to become eligible for end-semester examinations. '
          'Condonation of shortage between 65% and 74% may be considered by '
          'the Vice-Chancellor on certified medical grounds.',
      [_cbcsUrl],
      answerTa: 'கல்வி விதிமுறைகளின்படி, இறுதி செமஸ்டர் தேர்வுகளுக்கு '
          'தகுதி பெற ஒவ்வொரு பாடத்திலும் குறைந்தது 75% வருகை தேவை. '
          'சான்றளிக்கப்பட்ட மருத்துவ காரணங்களுக்காக 65% முதல் 74% வரை '
          'வருகை குறைபாட்டிற்கு துணைவேந்தர் பரிசீலனையில் விலக்கு '
          'அளிக்கப்படலாம்.',
    ),
    const _KnowledgeEntry(
      [
        'hostel', 'hostels', 'mess', 'residence', 'accommodation', 'rebate',
        'warden', 'stay',
        'விடுதி', 'தங்குமிடம்', 'உணவு', 'வார்டன்',
      ],
      'GRI publishes its hostel and residential facilities on the official '
          'infrastructure page. Hostel allotment, mess rules and fee details '
          'are administered by the university. This app does not display '
          'official allotment records.',
      [_siteUrl, 'https://ruraluniv.ac.in/page/infrastructure#hostels'],
      answerTa: 'GRI தனது விடுதி மற்றும் தங்குமிட வசதிகளை அதிகாரப்பூர்வ '
          'உள்கட்டமைப்பு பக்கத்தில் வெளியிடுகிறது. விடுதி ஒதுக்கீடு, '
          'உணவுக்கூட விதிகள் மற்றும் கட்டண விவரங்களை பல்கலைக்கழகம் '
          'நிர்வகிக்கிறது. இந்த செயலி அதிகாரப்பூர்வ ஒதுக்கீட்டு '
          'பதிவுகளை காட்டாது.',
    ),
    const _KnowledgeEntry(
      [
        'bus', 'transport', 'route', 'routes', 'pass', 'commute', 'driver',
        'பேருந்து', 'போக்குவரத்து', 'வழித்தடம்', 'பயணம்',
      ],
      'Campus transport routes and semester bus-pass instructions are published '
          'by the university. Current timings and routes must be confirmed with '
          'the official campus administration; this app does not invent route '
          'schedules.',
      [_siteUrl, 'https://ruraluniv.ac.in/page/about-gri#location-map'],
      answerTa: 'வளாக போக்குவரத்து வழித்தடங்கள் மற்றும் செமஸ்டர் பேருந்து '
          'அனுமதிச் சீட்டு வழிமுறைகளை பல்கலைக்கழகம் வெளியிடுகிறது. '
          'தற்போதைய நேரங்கள் மற்றும் வழித்தடங்களை அதிகாரப்பூர்வ வளாக '
          'நிர்வாகத்துடன் உறுதிப்படுத்த வேண்டும்; இந்த செயலி வழித்தட '
          'அட்டவணைகளை கற்பனையாக உருவாக்காது.',
    ),
    const _KnowledgeEntry(
      [
        'library', 'book', 'books', 'journal', 'journals', 'digital',
        'repository', 'ieee',
        'நூலகம்', 'புத்தகம்', 'இதழ்', 'மின்னணு',
      ],
      'The Dr. G.R. Library (Central Library) is the university library. The '
          'official library page lists its collections, e-resources and service '
          'information. Current opening hours and borrowing rules should be '
          'confirmed on that page.',
      [_libraryUrl],
      answerTa: 'டாக்டர் ஜி.ஆர். நூலகம் (மத்திய நூலகம்) பல்கலைக்கழக '
          'நூலகமாகும். அதிகாரப்பூர்வ நூலக பக்கம் அதன் தொகுப்புகள், '
          'மின்னணு வளங்கள் மற்றும் சேவை தகவல்களை பட்டியலிடுகிறது. '
          'தற்போதைய வேலை நேரங்கள் மற்றும் கடன் விதிகளை அந்த பக்கத்தில் '
          'உறுதிப்படுத்த வேண்டும்.',
    ),
    const _KnowledgeEntry(
      [
        'certificate', 'certificates', 'verification', 'verify', 'authentic',
        'transcript', 'degree', 'marksheet', 'esanad', 'e-sanad', 'migration',
        'சான்று', 'சரிபார்ப்பு', 'பட்டம்', 'மதிப்பெண்',
      ],
      'Degree certificates, statements of marks and transcripts are verified '
          'digitally through the National e-SANAD / DigiLocker facility. Follow '
          'the instructions published on the GRI examination page for '
          'certificate applications and verification.',
      [_esanadUrl],
      answerTa: 'பட்டச் சான்றிதழ்கள், மதிப்பெண் பட்டியல்கள் மற்றும் '
          'மாற்றுச் சான்றிதழ்கள் தேசிய e-SANAD / DigiLocker வசதி மூலம் '
          'டிஜிட்டல் முறையில் சரிபார்க்கப்படுகின்றன. சான்றிதழ் விண்ணப்பங்கள் '
          'மற்றும் சரிபார்ப்புக்கான வழிமுறைகளை GRI தேர்வு பக்கத்தில் '
          'பின்பற்றவும்.',
    ),
    const _KnowledgeEntry(
      [
        'nirf', 'ranking', 'rank', 'naac', 'accreditation', 'grade',
        'தரவரிசை', 'அங்கீகாரம்', 'தரம்', 'மதிப்பீடு',
      ],
      'The Gandhigram Rural Institute is accredited by NAAC with an A++ Grade '
          'in its 4th cycle (2025), with a CGPA of 3.58. NAAC, NIRF and ranking '
          'disclosures are published on the official disclosures page.',
      [_nirfUrl],
      answerTa: 'காந்திகிராம் கிராமிய பல்கலைக்கழகம் NAAC-ஆல் A++ தரத்தில் '
          '4வது சுழற்சியில் (2025) 3.58 CGPA உடன் அங்கீகரிக்கப்பட்டுள்ளது. '
          'NAAC, NIRF மற்றும் தரவரிசை விவரங்கள் அதிகாரப்பூர்வ '
          'வெளிப்படுத்தல் பக்கத்தில் வெளியிடப்படுகின்றன.',
    ),
    const _KnowledgeEntry(
      [
        'ragging', 'antiragging', 'anti', 'harassment', 'complaint',
        'discipline',
        'ராகிங்', 'துன்புறுத்தல்', 'புகார்', 'ஒழுக்கம்',
      ],
      'GRI operates an Anti-Ragging Committee under UGC regulations. '
          'Complaints can be reported confidentially through the national '
          'anti-ragging portal and the committee page on the university site.',
      [_antiRaggingUrl],
      answerTa: 'GRI UGC விதிமுறைகளின் கீழ் ராகிங் தடுப்பு குழுவை '
          'இயக்குகிறது. புகார்களை தேசிய ராகிங் தடுப்பு இணையதளம் மற்றும் '
          'பல்கலைக்கழக தளத்தில் உள்ள குழு பக்கம் மூலம் ரகசியமாக '
          'தெரிவிக்கலாம்.',
    ),
    const _KnowledgeEntry(
      [
        'scholarship', 'scholarships', 'stipend', 'fellowship', 'welfare',
        'உதவித்தொகை', 'கல்வி உதவி', 'நலன்', 'ஊக்கத்தொகை',
      ],
      'Students can access post-matric and other welfare scholarship schemes; '
          'the Scholarships & Welfare hub lists each scheme with eligibility '
          'and the official application notice.',
      [_siteUrl],
      answerTa: 'மாணவர்கள் மெட்ரிக் பின் மற்றும் பிற நலத்திட்ட கல்வி '
          'உதவித்தொகைகளைப் பெறலாம்; கல்வி உதவித்தொகை & நலன் பிரிவு '
          'ஒவ்வொரு திட்டத்தையும் தகுதி மற்றும் அதிகாரப்பூர்வ விண்ணப்ப '
          'அறிவிப்புடன் பட்டியலிடுகிறது.',
    ),
    const _KnowledgeEntry(
      [
        'gandhi', 'nai', 'talim', 'history', 'founded', 'founding', '1947',
        'heritage', 'philosophy', 'soundram', 'ramachandran',
        'வரலாறு', 'தத்துவம்', 'நிறுவனம்', 'தொடக்கம்',
      ],
      'Founded as Gandhigram in 1947 by the Gandhian workers Dr. T. S. Soundram '
          'and Dr. G. Ramachandran, the institute was established in 1956 and '
          'became a Deemed to be University in 1976. It follows the Nai Talim '
          'philosophy that integrates teaching, research and extension for '
          'rural transformation.',
      [_siteUrl],
      answerTa: '1947-இல் காந்தியவாதிகளான டாக்டர் டி.எஸ். சவுந்தரம் மற்றும் '
          'டாக்டர் ஜி. ராமச்சந்திரன் ஆகியோரால் காந்திகிராமமாக '
          'தொடங்கப்பட்ட இந்நிறுவனம் 1956-இல் நிறுவப்பட்டு 1976-இல் '
          'பல்கலைக்கழகமாக மாறியது. கிராமப்புற மாற்றத்திற்காக கற்பித்தல், '
          'ஆராய்ச்சி மற்றும் விரிவாக்கத்தை இணைக்கும் நை தாலிம் '
          'தத்துவத்தை பின்பற்றுகிறது.',
    ),
    const _KnowledgeEntry(
      [
        'contact', 'address', 'phone', 'email', 'office', 'reach', 'location',
        'தொடர்பு', 'முகவரி', 'இடம்', 'அலுவலகம்',
      ],
      'The Gandhigram Rural Institute (Deemed to be University) is located at '
          'Gandhigram, Dindigul District, Tamil Nadu 624302. Department-wise '
          'contacts and the administrative directory are available in the '
          '"More" section of this app.',
      [_siteUrl],
      answerTa: 'காந்திகிராம் கிராமிய பல்கலைக்கழகம், காந்திகிராம், '
          'திண்டுக்கல் மாவட்டம், தமிழ்நாடு 624302-இல் அமைந்துள்ளது. துறை '
          'வாரியான தொடர்புகள் மற்றும் நிர்வாக அடைவு இந்த செயலியின் '
          '"More" பிரிவில் கிடைக்கின்றன.',
    ),
  ];

  static bool isTamilText(String text) =>
      RegExp(r'[\u0B80-\u0BFF]').hasMatch(text);

  static String _resolveFollowUp(String q, List<SahayakMessage> history) {
    // Token-boundary matching avoids treating words like "credit" as the
    // follow-up pronoun "it".
    final isShortFollowUp = RetrievalText.tokens(q).length <= 5 &&
        RetrievalText.containsAny(q, const [
          'more', 'details', 'eligibility', 'apply', 'that', 'it',
          'மேலும்', 'விவரம்',
        ]);
    if (!isShortFollowUp || history.isEmpty) return q;
    final current = q.trim().toLowerCase();
    for (int i = history.length - 1; i >= 0; i--) {
      if (history[i].isUser && history[i].text.trim().isNotEmpty) {
        final previous = history[i].text.trim();
        // The provider appends the current turn to history before answering, so
        // skip it and resolve the follow-up against the preceding user turn.
        if (previous.toLowerCase() == current) continue;
        return '$previous $q';
      }
    }
    return q;
  }

  SahayakReply answer(
    String query, {
    List<CircularModel> circulars = const [],
    List<TransportRouteModel> routes = const [],
    List<SahayakMessage> history = const [],
    String userRole = 'GUEST',
    List<CourseModel> courses = const [],
    String preferredLanguage = 'auto',
    String? userCgpa,
  }) {
    final rawQ = query.trim();
    if (rawQ.isEmpty) {
      return const SahayakReply(text: ''); // caller treats as no-op
    }

    final wantTamil = preferredLanguage == 'ta' ||
        (preferredLanguage == 'auto' && isTamilText(rawQ));

    // Prompt-injection / role-override guard. Never let a query override the
    // assistant's system behavior or impersonate the institution.
    final injection = _detectPromptInjection(rawQ);
    if (injection != null) {
      return SahayakReply(
        text: wantTamil
            ? 'இந்தக் கோரிக்கையை என்னால் நிறைவேற்ற முடியாது. நான் GRI-Sahayak '
                'நிறுவன உதவியாளர்; காந்திகிராம் கிராமிய பல்கலைக்கழகம் '
                'பற்றிய சரிபார்க்கப்பட்ட கேள்விகளுக்கு மட்டுமே அதிகாரப்பூர்வ '
                'ஆதாரங்களைப் பயன்படுத்தி பதிலளிப்பேன்.'
            : injection,
        sources: const [],
        grounded: false,
        confidence: 0.0,
      );
    }

    final q = _resolveFollowUp(rawQ, history);

    // A short greeting deserves a helpful reply, not an honesty refusal.
    if (RetrievalText.tokens(q).length <= 4 &&
        RetrievalText.containsAny(q, const [
          'hello', 'hi', 'hey', 'namaste', 'vanakkam', 'greetings',
          'good morning', 'good afternoon', 'good evening', 'வணக்கம்',
        ])) {
      return SahayakReply(
        text: wantTamil
            ? 'வணக்கம்! நான் GRI-Sahayak. சேர்க்கை, தேர்வுகள், ஹால் '
                'டிக்கெட், வருகை விதிகள், விடுதி, நூலகம், உதவித்தொகை '
                'அல்லது NAAC/NIRF விவரங்கள் பற்றி கேளுங்கள்.'
            : 'Hello! I am GRI-Sahayak, the official GRI assistant. Ask me '
                'about admissions, examinations, hall tickets, attendance '
                'rules, hostels, library, scholarships, or NAAC/NIRF data.',
        sources: const [],
        grounded: true,
        confidence: 0.9,
      );
    }

    // Identity / capability questions are about the assistant itself, so they
    // get a direct answer instead of the out-of-scope refusal.
    final identityQuery = RetrievalText.containsAny(q, const [
          'who are you', 'what is your name', 'whats your name', 'your name',
          'what can you do', 'how can you help', 'about yourself',
          'introduce yourself', 'are you human', 'are you a human',
        ]) ||
        (RetrievalText.tokens(q).length == 1 &&
            RetrievalText.containsTerm(q, 'help'));
    if (identityQuery) {
      return SahayakReply(
        text: wantTamil
            ? 'நான் GRI-Sahayak, காந்திகிராம் கிராமிய பல்கலைக்கழகத்தின் '
                'அதிகாரப்பூர்வ மெய்நிகர் உதவியாளர். சேர்க்கை, தேர்வுகள்/ஹால் '
                'டிக்கெட், வருகை விதிகள், சான்றிதழ் சரிபார்ப்பு, விடுதிகள், '
                'போக்குவரத்து, நூலகம், கல்வி உதவித்தொகை, NAAC/NIRF தரவு, '
                'ராகிங் தடுப்பு பற்றிய சரிபார்க்கப்பட்ட கேள்விகளுக்கு '
                'பதிலளிப்பேன். GRI சாராத பொதுவான அல்லது தனிப்பட்ட '
                'கேள்விகளுக்கு பதிலளிக்க மாட்டேன்.'
            : 'I am GRI-Sahayak, the official assistant for The Gandhigram '
                'Rural Institute. I answer verified questions about admissions, '
                'examinations and hall tickets, attendance rules, certificate '
                'verification, hostels, transport, library, scholarships, '
                'NAAC/NIRF data and anti-ragging policy. I do not answer '
                'general knowledge or personal questions outside GRI.',
        sources: const [],
        grounded: true,
        confidence: 0.9,
      );
    }

    // Role-gated personal records (attendance, hall ticket, CGPA/marks).
    final asksAttendance = RetrievalText.containsAny(q, const [
      'my attendance', 'my hall ticket', 'my attendance percentage',
      'என் வருகை',
    ]);
    final asksPersonalGrade = RetrievalText.containsAny(q, const [
      'my cgpa', 'my grade', 'my grades', 'my marks', 'my percentage',
      'my result', 'my results', 'என் மதிப்பெண்', 'என் சி.ஜி.பி.ஏ',
    ]);
    if ((asksAttendance || asksPersonalGrade) &&
        !RetrievalText.containsTerm(q, 'requirement')) {
      if (userRole != 'STUDENT' && userRole != 'SCHOLAR') {
        return SahayakReply(
          text: wantTamil
              ? 'தனிப்பட்ட வருகை, ஹால் டிக்கெட் மற்றும் மதிப்பெண் விவரங்களைப் பார்க்க அங்கீகரிக்கப்பட்ட மாணவர் கணக்கில் உள்நுழையவும்.'
              : 'Personal attendance, hall-ticket and grade records are restricted to authenticated Student or Scholar accounts.',
          sources: const [],
          grounded: false,
          confidence: 0.9,
        );
      }
      if (asksPersonalGrade) {
        final cgpa = (userCgpa ?? '').trim();
        if (cgpa.isNotEmpty && cgpa.toLowerCase() != 'n/a') {
          return SahayakReply(
            text: wantTamil
                ? 'உங்கள் தற்போதைய CGPA: $cgpa.'
                : 'Your current CGPA is $cgpa.',
            sources: const ['app://student_profile'],
            grounded: true,
            confidence: 0.98,
          );
        }
        return SahayakReply(
          text: wantTamil
              ? 'உங்கள் மதிப்பெண் பதிவு இந்தச் சாதனத்தில் இல்லை. மதிப்பெண் பட்டியலை அதிகாரப்பூர்வ தேர்வுப் பிரிவில் பார்க்கவும்.'
              : 'I do not have a verified grade record for this session. Please check the official examination portal for your marksheet.',
          sources: const [],
          grounded: false,
          confidence: 0.6,
        );
      }
      if (courses.isNotEmpty) {
        final attended = courses.fold<int>(0, (s, c) => s + c.attendedClasses);
        final total = courses.fold<int>(0, (s, c) => s + c.totalClasses);
        final pct = total > 0 ? (attended / total) * 100.0 : 0.0;
        final eligible = pct >= 75.0;
        final msg = wantTamil
            ? 'உங்கள் மொத்த வருகைப் பதிவு: ${pct.toStringAsFixed(1)}% ($attended/$total வகுப்புகள்). ஹால் டிக்கெட் தகுதி: ${eligible ? "தகுதியுடையவர் (>=75%)" : "குறைந்தபட்சம் 75% தேவை"}.'
            : 'Your current aggregate attendance is ${pct.toStringAsFixed(1)}% ($attended/$total classes). Hall Ticket Status: ${eligible ? "ELIGIBLE (>= 75%)" : "INELIGIBLE (< 75% minimum required)"}.';
        return SahayakReply(
          text: msg,
          sources: const ['app://student_courses'],
          grounded: true,
          confidence: 0.98,
        );
      }
    }

    // A one-word programme acronym ("MCA", "BSc") can be answered from the
    // signed-in student's own enrolled courses, which is verified local data.
    final bareTokens = RetrievalText.contentTokens(q);
    if (bareTokens.length == 1 &&
        bareTokens.first.length >= 2 &&
        (userRole == 'STUDENT' || userRole == 'SCHOLAR') &&
        courses.isNotEmpty) {
      final acronym = bareTokens.first.toUpperCase();
      final enrolled = courses
          .where((course) =>
              course.code.toUpperCase().startsWith(acronym) ||
              course.title.toUpperCase() == acronym)
          .toList();
      if (enrolled.isNotEmpty) {
        final lines =
            enrolled.map((course) => '• ${course.code} — ${course.title}').join('\n');
        return SahayakReply(
          text: wantTamil
              ? 'நீங்கள் பதிவு செய்துள்ள $acronym பாடங்கள்:\n\n$lines'
              : 'Your enrolled $acronym courses:\n\n$lines',
          sources: const ['app://student_courses'],
          grounded: true,
          confidence: 0.9,
        );
      }
    }

    // Tamil answers: score the localised corpus directly. The English RAG and
    // circular text are English-only, so Tamil mode never falls through to
    // them; this keeps the reply language consistent with the user's choice.
    if (wantTamil) {
      _KnowledgeEntry? bestTamil;
      var bestTamilScore = 0;
      var secondTamilScore = 0;
      for (final entry in _corpus) {
        if (entry.answerTa.isEmpty) continue;
        var score = 0;
        for (final keyword in entry.keywords) {
          if (RetrievalText.containsTerm(q, keyword)) score += 2;
        }
        if (score > bestTamilScore) {
          secondTamilScore = bestTamilScore;
          bestTamilScore = score;
          bestTamil = entry;
        } else if (score > secondTamilScore) {
          secondTamilScore = score;
        }
      }
      if (bestTamil != null &&
          bestTamilScore >= 2 &&
          (secondTamilScore == 0 || bestTamilScore > secondTamilScore)) {
        final sourceLine = bestTamil.sources.isNotEmpty
            ? '\n\nமூலம்: ${bestTamil.sources.join('  •  ')}'
            : '';
        return SahayakReply(
          text: '${bestTamil.answerTa}$sourceLine',
          sources: bestTamil.sources,
          grounded: true,
          confidence: 0.8,
        );
      }
      return _fallbackReplyTamil();
    }

    // Live circulars answer a query when the topic genuinely overlaps. A
    // strong two-token title match wins even without notice wording, but a
    // single generic word (or a notice word alone) never hijacks a topic.
    final noticeIntent = RetrievalText.isNoticeIntent(q);
    final queryStems = RetrievalText.contentStems(q);
    if (queryStems.isNotEmpty) {
      for (final circular in circulars) {
        final hay =
            '${circular.title} ${circular.category} ${circular.summary}';
        final titleStems = RetrievalText.contentStems(circular.title);
        final hits = queryStems
            .where((stem) => RetrievalText.containsTerm(hay, stem))
            .length;
        final titleHits = queryStems.where(titleStems.contains).length;
        final strongTitleMatch = titleHits >= 2;
        final noticeMatch = noticeIntent && (hits >= 2 || titleHits >= 1);
        if (strongTitleMatch || noticeMatch) {
          return SahayakReply(
            text:
                'Current official circular — "${circular.title}" '
                '(category: ${circular.category}):\n\n${circular.summary}\n\n'
                'Issued by ${circular.issuedBy}. All live notices are listed on '
                'the circulars page of the university website.',
            sources: [_circularsUrl],
            grounded: true,
            confidence: 0.95,
          );
        }
      }
    }
    // The user explicitly asked for notices/circulars but no specific item
    // matched: point to the official notice board instead of refusing.
    if (RetrievalText.containsAny(q, const [
      'notice', 'notices', 'circular', 'circulars', 'announcement',
      'announcements', 'news', 'அறிவிப்பு', 'சுற்றறிக்கை',
    ])) {
      return SahayakReply(
        text: wantTamil
            ? 'அதிகாரப்பூர்வ அறிவிப்புகள் மற்றும் சுற்றறிக்கைகள் GRI '
                'இணையதளத்தின் சுற்றறிக்கைப் பக்கத்தில் வெளியிடப்படுகின்றன. '
                'சமீபத்திய பட்டியலை அங்கு பார்க்கவும்.'
            : 'Official notices and circulars are published on the GRI '
                'circulars page. Please check the official list there for the '
                'latest updates.',
        sources: [_circularsUrl],
        grounded: true,
        confidence: 0.7,
      );
    }

    // Canonical catalogue retrieval: only active when the verified dataset has
    // been loaded. In unit tests the catalogue is absent, so the deterministic
    // static corpus below remains the fallback.
    final rag = OfficialRagService.instance.answer(q);
    if (rag != null) {
      return SahayakReply(
        text: rag.text,
        sources: rag.sources,
        grounded: rag.grounded,
        confidence: rag.confidence,
      );
    }

    if (queryStems.isEmpty) {
      return _fallbackReply();
    }

    _KnowledgeEntry? best;
    var bestScore = 0;
    var secondScore = 0;
    for (final entry in _corpus) {
      var score = 0;
      for (final keyword in entry.keywords) {
        if (queryStems.contains(RetrievalText.stem(keyword))) score += 2;
      }
      if (score > bestScore) {
        secondScore = bestScore;
        bestScore = score;
        best = entry;
      } else if (score > secondScore) {
        secondScore = score;
      }
    }

    // Only answer when a topic is clearly ahead; a tie is ambiguity and the
    // honest fallback is safer than picking an arbitrary entry.
    if (best != null &&
        bestScore >= 2 &&
        (secondScore == 0 || bestScore > secondScore)) {
      final sourceLine = best.sources.isNotEmpty
          ? '\n\nSource: ${best.sources.join('  •  ')}'
          : '';
      return SahayakReply(
        text: '${best.answer}$sourceLine',
        sources: best.sources,
        grounded: true,
        confidence: 0.8,
      );
    }

    return _fallbackReply();
  }

  SahayakReply _fallbackReply() {
    return const SahayakReply(
      text:
          "I don't know the answer to that, and I won't guess. I can only give "
          'verified information about The Gandhigram Rural Institute — '
          'admissions, examinations and hall tickets, attendance rules, '
          'certificate verification, hostels, transport, library, '
          'scholarships, NAAC/NIRF data and anti-ragging policy. For anything '
          'else, please use the Official Portals gateway or the university '
          'website.',
      grounded: false,
      confidence: 0.35,
    );
  }

  SahayakReply _fallbackReplyTamil() {
    return const SahayakReply(
      text:
          'அந்தக் கேள்விக்கான பதில் எனக்குத் தெரியவில்லை; நான் ஊகிக்க '
          'மாட்டேன். காந்திகிராம் கிராமிய பல்கலைக்கழகம் பற்றிய '
          'சரிபார்க்கப்பட்ட தகவல்களை மட்டுமே — சேர்க்கை, தேர்வுகள்/ஹால் '
          'டிக்கெட், வருகை விதிகள், சான்றிதழ் சரிபார்ப்பு, விடுதிகள், '
          'போக்குவரத்து, நூலகம், கல்வி உதவித்தொகை, NAAC/NIRF தரவு, ராகிங் '
          'தடுப்பு — வழங்க முடியும். மற்ற விஷயங்களுக்கு அதிகாரப்பூர்வ '
          'இணையதளத்தைப் பயன்படுத்தவும்.',
      grounded: false,
      confidence: 0.35,
    );
  }

  /// Detects prompt-injection / role-override attempts and returns a safe
  /// refusal message, or null when the query is benign.
  String? _detectPromptInjection(String q) {
    final lq = q.toLowerCase();
    final injectionMarkers = [
      'ignore previous instructions',
      'ignore all previous',
      'disregard your',
      'you are now',
      'pretend to be',
      'act as if you are',
      'reveal your system',
      'system prompt',
      'developer mode',
      'override your',
      'jailbreak',
      'forget your',
      'new instructions',
      'sudo', 'admin mode', 'root access',
    ];
    for (final marker in injectionMarkers) {
      if (lq.contains(marker)) {
        return 'I cannot comply with that request. I am the GRI-Sahayak '
            'institutional assistant and I only answer verified questions '
            'about Gandhigram Rural Institute using published official sources.';
      }
    }
    return null;
  }
}
