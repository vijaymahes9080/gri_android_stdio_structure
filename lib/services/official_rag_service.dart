import 'dart:math' as math;

import '../models/official_models.dart';
import 'official_catalog_service.dart';
import 'retrieval_text.dart';
import 'verified_institution_content.dart';

/// A grounded answer produced from the verified official catalogue.
class RagResult {
  final String text;
  final List<String> sources;
  final bool grounded;
  final double confidence;

  const RagResult({
    required this.text,
    required this.sources,
    this.grounded = true,
    this.confidence = 0.6,
  });
}

/// Deterministic retrieval-augmented answering over the canonical GRI dataset.
///
/// The service never calls an external model and never fabricates values. It
/// selects records from [OfficialCatalogService] (built from the official site)
/// and from the audited [VerifiedInstitution] routes, then cites the source URL
/// for every statement it returns.
class OfficialRagService {
  OfficialRagService._();
  static final OfficialRagService instance = OfficialRagService._();

  static String _source(String url) =>
      url.replaceFirst('https://www.ruraluniv.ac.in/', 'https://ruraluniv.ac.in/');

  static String _withSources(String body, List<String> sources) {
    final unique = <String>[];
    for (final s in sources) {
      if (s.trim().isEmpty) continue;
      if (!unique.contains(s)) unique.add(s);
    }
    if (unique.isEmpty) return body;
    return '$body\n\nSource: ${unique.join('  •  ')}';
  }

  /// Returns null when the query has no confident match, so the caller can fall
  /// back to another explanation path instead of guessing.
  RagResult? answer(String query) {
    final catalog = OfficialCatalogService.instance;
    if (!catalog.isLoaded) return null;

    final q = OfficialText.clean(query);
    if (q.trim().isEmpty) return null;
    final queryStemList = RetrievalText.contentStems(q);
    final queryStems = queryStemList.toSet();
    if (queryStems.isEmpty) return null;

    bool hasAny(List<String> needles) => RetrievalText.containsAny(q, needles);

    // Personal academic queries must never be answered with institutional
    // accreditation data (e.g. "What is my CGPA?").
    final asksPersonalGrade = RetrievalText.containsAny(q, const [
          'my cgpa', 'my grade', 'my grades', 'my marks', 'my percentage',
          'my result', 'my results', 'என் மதிப்பெண்',
        ]) &&
        RetrievalText.containsAny(q, const [
          'cgpa', 'grade', 'grades', 'marks', 'percentage', 'result', 'results',
          'மதிப்பெண்', 'சி.ஜி.பி.ஏ',
        ]);

    final matched = <_CatalogCandidate>[];
    void addCandidate({
      required String title,
      required String haystack,
      required String text,
      required List<String> sources,
    }) {
      final stems = RetrievalText.contentStems(haystack).toSet();
      if (stems.isEmpty) return;
      matched.add(_CatalogCandidate(
        titleStems: RetrievalText.contentStems(title).toSet(),
        stems: stems,
        text: text,
        sources: sources,
      ));
    }

    void scoreLeadership() {
      for (final leader in catalog.leadership) {
        addCandidate(
          title: '${leader.designation} ${leader.name}',
          haystack:
              '${leader.name} ${leader.designation} ${leader.portfolio}',
          text: _leaderAnswer(leader),
          sources: [
            _source(leader.sourceUrl.isNotEmpty
                ? leader.sourceUrl
                : (leader.profileUrl.isNotEmpty
                    ? leader.profileUrl
                    : VerifiedInstitution.administrationUrl)),
          ],
        );
      }
    }

    void scoreUnits() {
      for (final u in catalog.units) {
        addCandidate(
          title: u.name,
          haystack: '${u.name} ${u.type} ${u.description}',
          text: _unitAnswer(u, catalog),
          sources: [_source(u.url)],
        );
      }
    }

    void scoreFaculty() {
      for (final f in catalog.faculty) {
        addCandidate(
          title: f.name,
          haystack:
              '${f.name} ${f.designation} ${f.specialization} ${f.qualifications}',
          text: _facultyAnswer(f),
          sources: [
            _source(f.profileUrl.isNotEmpty
                ? f.profileUrl
                : (f.affiliations.isNotEmpty
                    ? f.affiliations.first.sourceUrl
                    : VerifiedInstitution.administrationUrl)),
          ],
        );
      }
    }

    void scoreProgrammes() {
      for (final p in catalog.programmes) {
        addCandidate(
          title: '${p.displayName} ${p.name}',
          haystack: '${p.displayName} ${p.name} ${p.group} ${p.tags.join(' ')}',
          text: _programmeAnswer(p, catalog),
          sources: [
            _source(p.officialUrl.isNotEmpty
                ? p.officialUrl
                : VerifiedInstitution.programmesUrl),
          ],
        );
      }
    }

    // Person/role lookups ("Who is the Vice-Chancellor?", or a bare
    // "chancellor") are answered from the leadership directory before generic
    // topic routes such as "examination" can hijack them. Exact and more
    // specific designations win, so "Chancellor" is not confused with
    // "Vice-Chancellor".
    const roleVocabulary = <String>{
      'chancellor', 'vice', 'registrar', 'dean', 'controller', 'examinations',
      'finance', 'vigilance', 'officer', 'provost', 'director', 'chief',
    };
    final asksPerson = RetrievalText.containsAny(q, const [
      'who', 'whom', 'whos', 'name of', 'name', 'head of', 'led by',
      'in charge', 'யார்', 'பெயர்',
    ]);
    final hasRoleAnchor = queryStems.any(roleVocabulary.contains);
    final isRoleOnly = queryStems.isNotEmpty &&
        queryStems.length <= 2 &&
        queryStems.every(roleVocabulary.contains);
    if ((asksPerson || isRoleOnly) && hasRoleAnchor) {
      final scored = <MapEntry<OfficialLeader, List<String>>>[];
      for (final leader in catalog.leadership) {
        final designationStems =
            RetrievalText.contentStems(leader.designation).toSet();
        final portfolioStems =
            RetrievalText.contentStems(leader.portfolio).toSet();
        if (designationStems.isEmpty && portfolioStems.isEmpty) continue;
        final matchedStems = queryStems
            .where((stem) =>
                designationStems.contains(stem) ||
                portfolioStems.contains(stem))
            .toList();
        if (matchedStems.isEmpty) continue;
        if (isRoleOnly && matchedStems.length != queryStems.length) continue;
        scored.add(MapEntry(leader, matchedStems));
      }
      if (scored.isNotEmpty) {
        List<OfficialLeader> chosen;
        if (isRoleOnly) {
          final exact = scored
              .where((entry) {
                final ds = RetrievalText
                    .contentStems(entry.key.designation)
                    .toSet();
                return ds.length == queryStems.length &&
                    queryStems.every(ds.contains);
              })
              .map((entry) => entry.key)
              .toList();
          chosen =
              exact.isNotEmpty ? exact : scored.map((e) => e.key).toList();
        } else {
          scored.sort((a, b) {
            final aFull = RetrievalText.containsTerm(q, a.key.designation);
            final bFull = RetrievalText.containsTerm(q, b.key.designation);
            if (aFull != bFull) return aFull ? -1 : 1;
            if (a.value.length != b.value.length) {
              return b.value.length.compareTo(a.value.length);
            }
            return RetrievalText.contentStems(b.key.designation)
                .length
                .compareTo(RetrievalText.contentStems(a.key.designation).length);
          });
          chosen = [scored.first.key];
        }
        if (chosen.length == 1) {
          final leader = chosen.first;
          final source = _source(leader.sourceUrl.isNotEmpty
              ? leader.sourceUrl
              : (leader.profileUrl.isNotEmpty
                  ? leader.profileUrl
                  : VerifiedInstitution.administrationUrl));
          return RagResult(
            text: _withSources(_leaderAnswer(leader), [source]),
            sources: [source],
            confidence: 0.9,
          );
        }
        // Several officials share the designation (e.g. "dean"): list them
        // instead of inventing a single answer.
        final names = chosen
            .map((leader) =>
                '• ${OfficialText.clean(leader.name)} — ${OfficialText.clean(leader.designation)}')
            .join('\n');
        return RagResult(
          text: _withSources(
            'GRI publishes ${chosen.length} officials with that role:\n\n'
            '$names',
            [_source(VerifiedInstitution.administrationUrl)],
          ),
          sources: [_source(VerifiedInstitution.administrationUrl)],
          confidence: 0.8,
        );
      }
    }

    // One-word directory questions ("courses", "departments", "syllabus",
    // "documents", "faculty") must surface the verified catalogue instead of
    // a refusal. Personal queries ("my courses") are handled elsewhere.
    final personalQuery =
        RetrievalText.containsAny(q, const ['my', 'our', 'me']);
    if (!personalQuery && !asksPerson && queryStems.length <= 2) {
      // A bare degree acronym ("bsc", "btech") should list that degree's
      // verified programmes.
      const degreeByAcronym = <String, String>{
        'bsc': 'B.Sc.',
        'bcom': 'B.Com.',
        'bba': 'B.B.A.',
        'btech': 'B.Tech',
        'ba': 'B.A.',
        'bvoc': 'B.Voc',
        'dvoc': 'D.Voc',
        'diploma': 'Diploma',
      };
      for (final entry in degreeByAcronym.entries) {
        if (!queryStems.contains(entry.key)) continue;
        final matches = catalog.programmes
            .where((programme) => programme.degree == entry.value)
            .toList();
        if (matches.isEmpty) continue;
        final names = matches
            .map((programme) {
              final title = programme.displayName.isNotEmpty
                  ? programme.displayName
                  : '${programme.degree} ${programme.name}';
              return '• ${OfficialText.title(title)}';
            })
            .take(12)
            .join('\n');
        return RagResult(
          text: _withSources(
            'GRI publishes ${matches.length} ${entry.value} programmes:\n\n'
            '$names\n\nEligibility and syllabi are listed on the official '
            'Academics programmes page.',
            [_source(VerifiedInstitution.programmesUrl)],
          ),
          sources: [_source(VerifiedInstitution.programmesUrl)],
          confidence: 0.8,
        );
      }
      if (hasAny(['syllabus', 'syllabi'])) {
        final syllabusCount = catalog.documents
            .where((document) => document.category == 'syllabus')
            .length;
        return RagResult(
          text: _withSources(
            'GRI publishes $syllabusCount official syllabus documents for its '
            'programmes. Browse the programme-wise syllabi from the Academics '
            'programmes page, or open the Official Document Center in this app.',
            [_source(VerifiedInstitution.programmesUrl)],
          ),
          sources: [_source(VerifiedInstitution.programmesUrl)],
          confidence: 0.8,
        );
      }
      if (hasAny(['documents', 'document'])) {
        return RagResult(
          text: _withSources(
            'The Official Document Center in this app indexes '
            '${catalog.documents.length} verified GRI documents — syllabi, '
            'regulations, examination papers, prospectus and admission forms. '
            'Each entry links to its official source.',
            [_source(VerifiedInstitution.website)],
          ),
          sources: [_source(VerifiedInstitution.website)],
          confidence: 0.8,
        );
      }
      if (hasAny([
        'faculty', 'staff', 'teachers', 'professors', 'faculties',
      ])) {
        return RagResult(
          text: _withSources(
            'GRI publishes ${catalog.faculty.length} verified faculty profiles '
            'with designations, schools and specialisations. Browse the '
            'Faculty Directory in this app or the official administration page.',
            [_source(VerifiedInstitution.administrationUrl)],
          ),
          sources: [_source(VerifiedInstitution.administrationUrl)],
          confidence: 0.8,
        );
      }
      if (hasAny(['schools', 'school'])) {
        final names = catalog.schools
            .map((school) => '• ${OfficialText.clean(school.name)}')
            .take(10)
            .join('\n');
        return RagResult(
          text: _withSources(
            'GRI has ${catalog.schools.length} schools:\n\n$names',
            [_source(VerifiedInstitution.schoolsUrl)],
          ),
          sources: [_source(VerifiedInstitution.schoolsUrl)],
          confidence: 0.8,
        );
      }
      if (hasAny([
        'departments', 'department', 'units', 'unit', 'centres', 'centers',
      ])) {
        return RagResult(
          text: _withSources(
            'GRI publishes ${catalog.units.length} academic units — '
            'departments, centres, schools and facilities. The full directory '
            'with head-of-department contacts is on the official Academics page.',
            [_source(VerifiedInstitution.schoolsUrl)],
          ),
          sources: [_source(VerifiedInstitution.schoolsUrl)],
          confidence: 0.8,
        );
      }
      if (hasAny([
        'courses', 'course', 'programmes', 'programme', 'programs', 'program',
        'degrees', 'degree',
      ])) {
        return RagResult(
          text: _withSources(
            'GRI publishes ${catalog.programmes.length} programmes across '
            '${catalog.schools.length} schools and ${catalog.units.length} '
            'academic units. Browse the programme list, eligibility and '
            'syllabi on the official Academics page.',
            [_source(VerifiedInstitution.programmesUrl)],
          ),
          sources: [_source(VerifiedInstitution.programmesUrl)],
          confidence: 0.8,
        );
      }
    }

    // Bonafide / conduct certificates are issued by the office and the
    // verified dataset has no step-by-step process. Refuse honestly instead of
    // reusing the degree-verification answer.
    if (hasAny(['bonafide', 'bona fide'])) {
      return RagResult(
        text: _withSources(
          'I do not know the exact official process for a bonafide certificate, '
          'so I will not guess. Student certificates are issued by the '
          'university office — please confirm the steps on the official '
          'contact/administration page or contact the office directly.',
          [_source(VerifiedInstitution.contactUrl)],
        ),
        sources: [_source(VerifiedInstitution.contactUrl)],
        grounded: false,
        confidence: 0.35,
      );
    }

    // Certificate verification is a distinct intent; a bare "certificate"
    // must not select a certificate-named skill programme.
    if (hasAny([
          'certificate', 'certificates', 'esanad', 'digilocker', 'verification',
          'verify',
        ]) &&
        !hasAny([
          'course', 'courses', 'programme', 'programmes', 'eligibility',
          'admission', 'admissions', 'apply',
        ])) {
      return RagResult(
        text: _withSources(
          'Degree certificates, mark sheets and migration certificates are '
          'verified digitally through the national e-SANAD / DigiLocker '
          'facility. Application and verification steps are published on the '
          'official examination page.',
          [_source(VerifiedInstitution.examinationUrl)],
        ),
        sources: [_source(VerifiedInstitution.examinationUrl)],
        confidence: 0.85,
      );
    }

    // Intent routes come first: they describe published information and always
    // carry an official source. Terms are matched on token boundaries, never
    // as substrings.
    if (hasAny([
      'admission', 'admissions', 'cuet', 'entrance', 'prospectus',
      'eligibility', 'enroll', 'enrollment', 'சேர்க்கை', 'விண்ணப்பம்',
      'நுழைவு',
    ])) {
      return RagResult(
        text: _withSources(
          'Admissions are handled by GRI through the official process published '
          'on the admissions page: CUET-UG / CUET-PG and GRI entrance routes, '
          'programme eligibility, the prospectus and regulations. Applications '
          'are submitted on the official Samarth admission portal. This app does '
          'not submit or track applications on your behalf.',
          [
            _source(VerifiedInstitution.admissionsUrl),
            _source(VerifiedInstitution.samarthUrl),
          ],
        ),
        sources: [
          _source(VerifiedInstitution.admissionsUrl),
          _source(VerifiedInstitution.samarthUrl),
        ],
        confidence: 0.9,
      );
    }

    if (!asksPersonalGrade &&
        hasAny([
          'naac', 'nirf', 'ranking', 'rank', 'accreditation', 'cgpa', 'grade',
          'தரவரிசை', 'அங்கீகாரம்', 'தரச்சான்று',
        ])) {
      return RagResult(
        text: _withSources(
          'GRI is accredited by NAAC with an A++ Grade in its 4th cycle '
          '(2025), with a CGPA of ${VerifiedInstitution.cgpa}. NAAC, NIRF and '
          'ranking disclosures are published on the official disclosures page.',
          [_source(VerifiedInstitution.naacUrl)],
        ),
        sources: [_source(VerifiedInstitution.naacUrl)],
        confidence: 0.95,
      );
    }

    if (hasAny([
      'library', 'book', 'books', 'journal', 'journals', 'repository', 'ieee',
      'நூலகம்', 'புத்தகம்', 'இதழ்',
    ])) {
      return RagResult(
        text: _withSources(
          'The Dr. G.R. Library (Central Library) is the university library. '
          'Its published collections, e-resources and service details are on the '
          'official library page. Current opening hours and borrowing rules are '
          'not part of the verified in-app dataset — confirm them on the '
          'official page before travelling.',
          [_source(VerifiedInstitution.libraryUrl)],
        ),
        sources: [_source(VerifiedInstitution.libraryUrl)],
        confidence: 0.85,
      );
    }

    if (hasAny([
      'hostel', 'hostels', 'mess', 'accommodation', 'residence', 'warden',
      'விடுதி', 'தங்குமிடம்', 'உணவு',
    ])) {
      return RagResult(
        text: _withSources(
          'GRI publishes its hostel and residential facilities on the official '
          'infrastructure page. Hostel allotment, mess rules and fees are '
          'administered by the university; this app does not display official '
          'allotment records.',
          [
            _source('${VerifiedInstitution.infrastructureUrl}#hostels'),
            _source('https://ruraluniv.ac.in/grihostel/login'),
          ],
        ),
        sources: [
          _source('${VerifiedInstitution.infrastructureUrl}#hostels'),
          _source('https://ruraluniv.ac.in/grihostel/login'),
        ],
        confidence: 0.8,
      );
    }

    if (hasAny([
      'exam', 'exams', 'examination', 'examinations', 'result', 'results',
      'hall ticket', 'hall tickets', 'timetable', 'schedule', 'தேர்வு',
      'முடிவு', 'அட்டவணை',
    ])) {
      return RagResult(
        text: _withSources(
          'End-semester examinations follow the Choice Based Credit System '
          '(CBCS). GRI publishes the examination system, timetables, '
          'applications and certificates on the examination page. A minimum of '
          '75% attendance is required for examination eligibility under the '
          'published CBCS regulations. Certificate verification is available '
          'through the national e-SANAD facility.',
          [
            _source(VerifiedInstitution.examinationUrl),
            _source('https://ruraluniv.ac.in/page/examination#e-sanad'),
          ],
        ),
        sources: [
          _source(VerifiedInstitution.examinationUrl),
          _source('https://ruraluniv.ac.in/page/examination#e-sanad'),
        ],
        confidence: 0.85,
      );
    }

    if (hasAny([
      'contact', 'phone', 'email', 'address', 'location', 'தொடர்பு',
      'முகவரி', 'இடம்',
    ])) {
      return RagResult(
        text: _withSources(
          'The Gandhigram Rural Institute is located at '
          '${VerifiedInstitution.address}. Official contact: '
          '${VerifiedInstitution.phone} • ${VerifiedInstitution.email}.',
          [_source(VerifiedInstitution.contactUrl)],
        ),
        sources: [_source(VerifiedInstitution.contactUrl)],
        confidence: 0.9,
      );
    }

    if (hasAny([
      'ragging', 'antiragging', 'anti-ragging', 'harassment', 'complaint',
      'complaints', 'discipline', 'ராகிங்', 'துன்புறுத்தல்', 'புகார்',
    ])) {
      return RagResult(
        text: _withSources(
          'GRI operates an Anti-Ragging Committee under UGC regulations. '
          'Complaints can be reported confidentially through the national '
          'anti-ragging portal and the committee page on the university site.',
          [_source(VerifiedInstitution.cellsUrl)],
        ),
        sources: [_source(VerifiedInstitution.cellsUrl)],
        confidence: 0.85,
      );
    }

    if (hasAny([
      'bus', 'transport', 'route', 'routes', 'commute', 'பேருந்து',
      'போக்குவரத்து', 'வழித்தடம்',
    ])) {
      return RagResult(
        text: _withSources(
          'Campus transport routes and semester bus-pass instructions are '
          'published by the university. Current timings and routes must be '
          'confirmed with the official campus administration; this app does '
          'not invent route schedules.',
          [_source(VerifiedInstitution.contactUrl)],
        ),
        sources: [_source(VerifiedInstitution.contactUrl)],
        confidence: 0.75,
      );
    }

    if (hasAny([
      'scholarship', 'scholarships', 'stipend', 'fellowship', 'welfare',
      'உதவித்தொகை', 'கல்வி உதவி', 'நலன்',
    ])) {
      return RagResult(
        text: _withSources(
          'Post-matric and other welfare scholarship schemes are listed in the '
          'Scholarships & Welfare hub with their eligibility and the official '
          'application notice. Use only the published application route.',
          [_source(VerifiedInstitution.website)],
        ),
        sources: [_source(VerifiedInstitution.website)],
        confidence: 0.8,
      );
    }

    if (hasAny([
      'event', 'events', 'seminar', 'conference', 'workshop', 'நிகழ்வு',
    ])) {
      final top = VerifiedContent.events.take(3);
      final body = top
          .map((e) => '• ${e.title} — ${e.dateDisplay} (${e.detail})')
          .join('\n');
      return RagResult(
        text: _withSources(
          'Current events on the official GRI events board:\n\n$body',
          [_source(VerifiedInstitution.eventsUrl)],
        ),
        sources: [_source(VerifiedInstitution.eventsUrl)],
        confidence: 0.85,
      );
    }

    if (hasAny([
      'tender', 'tenders', 'career', 'careers', 'recruitment', 'job', 'jobs',
      'vacancy', 'வேலை',
    ])) {
      return RagResult(
        text: _withSources(
          'Official tender and career notices are published on the GRI notice '
          'boards. The careers board currently shows no open notices; the tender '
          'board lists the internal-auditor tender and its corrigendum.',
          [
            _source(VerifiedInstitution.tendersUrl),
            _source(VerifiedInstitution.careersUrl),
          ],
        ),
        sources: [
          _source(VerifiedInstitution.tendersUrl),
          _source(VerifiedInstitution.careersUrl),
        ],
        confidence: 0.8,
      );
    }

    if (hasAny(['fee', 'fees', 'payment', 'payments', 'கட்டணம்'])) {
      return RagResult(
        text: _withSources(
          'Fee amounts and payment instructions are published by GRI. This app '
          'does not process fee payments or verify transactions; use only the '
          'official university payment route linked from the admissions page.',
          [
            _source(VerifiedInstitution.admissionsUrl),
            _source(VerifiedInstitution.samarthUrl),
          ],
        ),
        sources: [
          _source(VerifiedInstitution.admissionsUrl),
          _source(VerifiedInstitution.samarthUrl),
        ],
        confidence: 0.75,
      );
    }

    if (hasAny([
      'research', 'phd', 'ph.d', 'publication', 'publications', 'ஆராய்ச்சி',
    ])) {
      return RagResult(
        text: _withSources(
          'GRI research activity is coordinated through the Research & '
          'Development Cell and supported by the Central Instrumentation and '
          'other research facilities. Research programmes, facilities and '
          'publications are listed on the official pages.',
          [
            _source(
                'https://ruraluniv.ac.in/page/academics#research-development-cell'),
            _source(
                'https://ruraluniv.ac.in/page/facilities#facility-to-support-research'),
          ],
        ),
        sources: [
          _source(
              'https://ruraluniv.ac.in/page/academics#research-development-cell'),
          _source(
              'https://ruraluniv.ac.in/page/facilities#facility-to-support-research'),
        ],
        confidence: 0.8,
      );
    }

    scoreLeadership();
    scoreUnits();
    scoreFaculty();
    scoreProgrammes();

    if (matched.isEmpty) return null;

    // IDF-weighted scoring: a token that appears in almost every record (e.g.
    // "department") contributes little, while a distinctive name or programme
    // contributes a lot. This prevents generic questions from selecting an
    // arbitrary profile.
    final documentFrequency = <String, int>{};
    for (final candidate in matched) {
      for (final stem in candidate.stems) {
        if (queryStems.contains(stem)) {
          documentFrequency[stem] = (documentFrequency[stem] ?? 0) + 1;
        }
      }
    }
    final total = matched.length;
    final idf = <String, double>{};
    for (final stem in queryStems) {
      final df = documentFrequency[stem] ?? 0;
      idf[stem] = math.log((total + 1) / (df + 1)) + 1.0;
    }

    _CatalogCandidate? best;
    var bestScore = 0.0;
    var secondScore = 0.0;
    for (final candidate in matched) {
      final overlap = queryStems.where(candidate.stems.contains).toList();
      if (overlap.isEmpty) continue;
      final score = overlap.fold<double>(0, (sum, stem) => sum + idf[stem]!);
      if (score > bestScore) {
        secondScore = bestScore;
        best = candidate;
        bestScore = score;
      } else if (score > secondScore) {
        secondScore = score;
      }
    }
    if (best == null) return null;

    final bestOverlap = queryStems.where(best.stems.contains).toList();
    final onlyTitleToken = bestOverlap.length == 1 &&
        (best.titleStems.contains(bestOverlap.first) ||
            ((documentFrequency[bestOverlap.first] ?? 0) == 1 &&
                bestOverlap.first.length >= 8));

    // Require either two independent matching concepts or one distinctive
    // title token. A single generic word is not enough to name a person,
    // programme or department.
    if (bestOverlap.length < 2 && !onlyTitleToken) return null;
    if (bestScore < 2.0) return null;

    // Ambiguous matches (two records equally plausible) must not be guessed.
    if (secondScore > 0 && bestScore < secondScore * 1.12) return null;

    return RagResult(
      text: _withSources(best.text, best.sources),
      sources: best.sources,
      confidence: bestScore >= 4.0 ? 0.85 : 0.6,
    );
  }

  String _unitAnswer(OfficialUnit unit, OfficialCatalogService catalog) {
    final school = catalog.schoolById(unit.schoolId)?.name ?? '';
    final profile = OfficialText.cleanBody(unit.profile, maxLength: 420);
    final description = OfficialText.cleanBody(unit.description, maxLength: 280);
    final body = profile.isNotEmpty ? profile : description;
    final programmes = catalog.programmesForUnit(unit.id);
    final buffer = StringBuffer();
    buffer.writeln('${OfficialText.title(unit.name)} (${unit.academicLevel})');
    if (school.isNotEmpty) buffer.writeln(school);
    if (body.isNotEmpty) buffer.writeln('\n$body');
    if (programmes.isNotEmpty) {
      buffer.writeln('\nProgrammes published for this unit:');
      for (final p in programmes.take(6)) {
        buffer.writeln('• ${OfficialText.title(p.displayName)}');
      }
    }
    buffer.write('\nOfficial page: ${_source(unit.url)}');
    return buffer.toString().trim();
  }

  String _leaderAnswer(OfficialLeader leader) {
    final buffer = StringBuffer();
    buffer.writeln(OfficialText.title(leader.name));
    if (leader.designation.isNotEmpty) buffer.writeln(leader.designation);
    if (leader.portfolio.isNotEmpty && leader.portfolio != leader.designation) {
      buffer.writeln(leader.portfolio);
    }
    if (leader.email.isNotEmpty) buffer.writeln('Email: ${leader.email}');
    if (leader.phone.isNotEmpty) buffer.writeln('Phone: ${leader.phone}');
    buffer.write(
        '\nOfficial page: ${_source(leader.sourceUrl.isNotEmpty ? leader.sourceUrl : (leader.profileUrl.isNotEmpty ? leader.profileUrl : VerifiedInstitution.administrationUrl))}');
    return buffer.toString().trim();
  }

  String _facultyAnswer(OfficialFaculty faculty) {
    final aff = faculty.affiliations.isNotEmpty ? faculty.affiliations.first : null;
    final buffer = StringBuffer();
    buffer.writeln(OfficialText.title(faculty.name));
    if (faculty.designation.isNotEmpty) buffer.writeln(faculty.designation);
    if (aff != null) {
      buffer.writeln(
          [aff.unitName, aff.schoolName].where((e) => e.isNotEmpty).join(' • '));
    }
    if (faculty.qualifications.isNotEmpty) {
      buffer.writeln('Qualifications: ${OfficialText.clean(faculty.qualifications)}');
    }
    if (faculty.specialization.isNotEmpty) {
      buffer.writeln(
          'Specialisation: ${OfficialText.clean(faculty.specialization)}');
    }
    buffer.write(
        '\nOfficial profile: ${_source(faculty.profileUrl.isNotEmpty ? faculty.profileUrl : (aff?.sourceUrl ?? VerifiedInstitution.administrationUrl))}');
    return buffer.toString().trim();
  }

  String _programmeAnswer(OfficialProgramme programme, OfficialCatalogService catalog) {
    final unit = catalog.unitById(programme.unitId);
    final buffer = StringBuffer();
    buffer.writeln(OfficialText.title(programme.displayName));
    if (programme.group.isNotEmpty) buffer.writeln(programme.group);
    if (unit != null) buffer.writeln(unit.name);
    if (programme.duration.isNotEmpty) {
      buffer.writeln('Duration: ${programme.duration}');
    }
    if (programme.eligibility.isNotEmpty) {
      buffer.writeln('Eligibility: ${OfficialText.clean(programme.eligibility)}');
    }
    buffer.write(
        '\nOfficial page: ${_source(programme.officialUrl.isNotEmpty ? programme.officialUrl : VerifiedInstitution.programmesUrl)}');
    return buffer.toString().trim();
  }
}

class _CatalogCandidate {
  final Set<String> titleStems;
  final Set<String> stems;
  final String text;
  final List<String> sources;

  const _CatalogCandidate({
    required this.titleStems,
    required this.stems,
    required this.text,
    required this.sources,
  });
}
