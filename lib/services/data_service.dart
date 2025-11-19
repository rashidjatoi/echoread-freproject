import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:echoread/models/book_summary.dart';
import 'package:echoread/models/user.dart';
import 'package:echoread/models/achievement.dart';

class DataService {
  static const String _userKey = 'user_data';
  static const String _bookmarksKey = 'bookmarks';
  static const String _downloadedKey = 'downloaded_summaries';
  static const String _achievementsKey = 'achievements';
  static const String _quotesKey = 'quotes';
  static const String _onboardingSeenKey = 'onboarding_seen';

  static DataService? _instance;
  static DataService get instance => _instance ??= DataService._();
  DataService._();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // User data management
  Future<User?> getUser() async {
    await init();
    final String? userData = _prefs?.getString(_userKey);
    if (userData == null) return null;
    return User.fromJson(jsonDecode(userData));
  }

  Future<void> saveUser(User user) async {
    await init();
    await _prefs?.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> clearUser() async {
    await init();
    await _prefs?.remove(_userKey);
  }

  // Bookmarks management
  Future<List<String>> getBookmarkedIds() async {
    await init();
    return _prefs?.getStringList(_bookmarksKey) ?? [];
  }

  Future<void> toggleBookmark(String summaryId) async {
    await init();
    List<String> bookmarks = await getBookmarkedIds();
    if (bookmarks.contains(summaryId)) {
      bookmarks.remove(summaryId);
    } else {
      bookmarks.add(summaryId);
    }
    await _prefs?.setStringList(_bookmarksKey, bookmarks);
  }

  // Downloaded summaries management
  Future<List<String>> getDownloadedIds() async {
    await init();
    return _prefs?.getStringList(_downloadedKey) ?? [];
  }

  Future<void> addDownloaded(String summaryId) async {
    await init();
    List<String> downloaded = await getDownloadedIds();
    if (!downloaded.contains(summaryId)) {
      downloaded.add(summaryId);
      await _prefs?.setStringList(_downloadedKey, downloaded);
    }
  }

  Future<void> removeDownloaded(String summaryId) async {
    await init();
    List<String> downloaded = await getDownloadedIds();
    downloaded.remove(summaryId);
    await _prefs?.setStringList(_downloadedKey, downloaded);
  }

  // Sample data generation
  // Onboarding flag management
  Future<bool> getOnboardingSeen() async {
    await init();
    return _prefs?.getBool(_onboardingSeenKey) ?? false;
  }

  Future<void> setOnboardingSeen(bool value) async {
    await init();
    await _prefs?.setBool(_onboardingSeenKey, value);
  }

  // Sample data generation
  List<BookSummary> getSampleSummaries() {
    final imageUrls = [
      "https://pixabay.com/get/gd71a4b28907897741e3406341ea5625c30d556a20e21eebebf93c2f8212d8ac886eb32cc6f0be0c51706e56dc7703d81544ffa337f607b977e6ba799e9554d6c_1280.png",
      "https://pixabay.com/get/gf745da6aec3426a36a826aa10dfe4f7d46a6cebff0f4d0a3cdb464a7cbec135835e5ebf5527412036cc30d716f0c6be88a71484332eaffee9e399f2e2ebb2688_1280.png",
      "https://pixabay.com/get/gb91c943927435dfe0c664facfce78984c453347d66a7f96f74950a2cb1f010f50ee33ed8f277489895572e000543ffafb48422d3cc4f3d07ee9bef3a9c5d0b56_1280.png",
      "https://pixabay.com/get/gfe1c3596fac956b9ec19be5b8d250d13bed3b4c5e07f582ff35621e2f9e496b81c5b90de75e8c1d2a559be06a320b3db793728261e2de6455d46e96cd1fda4ca_1280.png",
      "https://pixabay.com/get/g8d0ff1b49398ffdea045cb478ce963291f36c27617a99b4d4a68b15c3859e33ecdc4d9df35d017613134c429909bcf183ab3b22c5fc25155e5226b697960605a_1280.png",
      "https://pixabay.com/get/gbb763fd15bbcaea7e9240096f5a503a46a9fd402a1513e224db2e12fd58b49f9c0f9231969aecb55c9a67809d9da0b30874c080d9f77edb9d5977469008cb4db_1280.png",
      "https://pixabay.com/get/g1e1e8defbbfb532c032d05016269bc19847cce9fbe09e05e1ac5e3c28f9e623e48d78da38d149207eb7e8df5a895ef5e43efbb0dba6773b237ea37b19016fb9b_1280.jpg",
      "https://pixabay.com/get/gb06378997e1ff3104b35ee16b36e6e9e455aaca8776490b62e96f7845eeccccd82b372599833638849c1be843bd7b85372edc028931a67dc3e45b239808aed07_1280.png",
      "https://pixabay.com/get/g808c6117fd8c2816f0dfaa068d96e1cf9367f51c783144d8b984f4038fdabf30af4b09140abffef6e0e16a6145895b5a11b9e3b3d714718110648a87940e55ad_1280.png",
      "https://pixabay.com/get/gb105cce96bd4640256d4b22f1967d1b6b522d4a378f4729784dbec58eaee28c52c9fbc5f70130e7a65fd07a9facd67a3c72a713f8adc1d0953c87a03b052af07_1280.png",
    ];

    return [
      BookSummary(
        id: '1',
        title: 'Thinking, Fast and Slow',
        author: 'Daniel Kahneman',
        aboutAuthor: 'Daniel Kahneman adalah seorang psikolog dan ekonom pemenang Nobel Prize yang dikenal karena karyanya dalam psikologi perilaku dan ekonomi perilaku. Dia adalah salah satu pendiri bidang ekonomi perilaku dan psikologi kognitif.',
        category: 'Psychology',
        coverImageUrl: imageUrls[0],
        textContent: '''Kahneman menjelaskan dua sistem berpikir manusia: Sistem 1 yang cepat dan intuitif, serta Sistem 2 yang lambat dan rasional. Sistem 1 beroperasi secara otomatis tanpa usaha sadar, sedangkan Sistem 2 memerlukan perhatian dan energi mental yang lebih besar.

Konsep utama meliputi bias kognitif, heuristik, dan bagaimana kedua sistem ini berinteraksi dalam pengambilan keputusan sehari-hari. Buku ini mengungkap bahwa manusia sering terlalu percaya diri pada intuisi mereka dan cenderung membuat kesalahan sistematis dalam penilaian.

Implikasi praktis mencakup pemahaman yang lebih baik tentang perilaku konsumen, investasi, dan pengambilan keputusan bisnis. Kahneman juga membahas konsep "loss aversion" - kecenderungan manusia untuk lebih merasakan kerugian dibandingkan keuntungan yang setara.''',
        audioUrl: 'https://www.soundjay.com/misc/sounds/bell-ringing-05.wav',
        readingTimeMinutes: 8,
        rating: 4.8,
        totalReviews: 1250,
        keyInsights: [
          'Manusia memiliki dua sistem berpikir yang berbeda',
          'Bias kognitif mempengaruhi keputusan harian kita',
          'Loss aversion lebih kuat daripada gain attraction',
        ],
        description: 'Eksplorasi mendalam tentang cara kerja pikiran manusia dan psikologi pengambilan keputusan.',
        publishedDate: DateTime(2023, 1, 15),
        isPremium: false,
      ),
      BookSummary(
        id: '2',
        title: 'Atomic Habits',
        author: 'James Clear',
        aboutAuthor: 'James Clear adalah seorang penulis, pembicara, dan ahli strategi yang terkenal karena karyanya tentang pembentukan kebiasaan, pengambilan keputusan, dan perbaikan berkelanjutan.',
        category: 'Self-Improvement',
        coverImageUrl: imageUrls[1],
        textContent: '''Clear menguraikan bagaimana perubahan kecil dapat menghasilkan hasil yang luar biasa melalui kekuatan kebiasaan. Konsep "1% better every day" menunjukkan bahwa perbaikan marginal yang konsisten dapat menghasilkan transformasi dramatis dalam jangka panjang.

Empat hukum perubahan perilaku: (1) Buat jelas, (2) Buat menarik, (3) Buat mudah, (4) Buat memuaskan. Framework ini membantu membangun kebiasaan baik dan menghilangkan kebiasaan buruk dengan sistematis.

Environment design berperan crucial dalam pembentukan kebiasaan. Dengan mengubah lingkungan fisik dan sosial, kita dapat membuat kebiasaan baik lebih mudah dan kebiasaan buruk lebih sulit dilakukan.

Identitas-based habits fokus pada menjadi tipe orang yang ingin kita jadi, bukan hanya pada hasil yang ingin dicapai.''',
        audioUrl: 'https://file-examples.com/storage/fe68c1f7d1b1b1c9e7b1b1c/2017/11/file_example_MP3_700KB.mp3',
        readingTimeMinutes: 7,
        rating: 4.9,
        totalReviews: 2100,
        keyInsights: [
          'Perubahan kecil menghasilkan dampak besar',
          'Empat hukum perubahan perilaku',
          'Environment design sangat penting',
        ],
        description: 'Panduan praktis untuk membangun kebiasaan baik dan menghilangkan kebiasaan buruk.',
        publishedDate: DateTime(2023, 2, 20),
        isPremium: true,
      ),
      BookSummary(
        id: '3',
        title: 'The 7 Habits of Highly Effective People',
        author: 'Stephen R. Covey',
        aboutAuthor: 'Stephen R. Covey adalah seorang educator, autor, dan ahli manajemen Amerika yang terkenal karena karyanya tentang kepemimpinan dan efektivitas pribadi.',
        category: 'Leadership',
        coverImageUrl: imageUrls[2],
        textContent: '''Covey menyajikan tujuh kebiasaan yang membedakan individu yang sangat efektif: (1) Be Proactive - mengambil inisiatif dan bertanggung jawab atas hidup sendiri, (2) Begin with the End in Mind - memiliki visi dan tujuan yang jelas, (3) Put First Things First - memprioritaskan hal-hal penting.

Kebiasaan 4-6 fokus pada interdependensi: (4) Think Win-Win - mencari solusi yang menguntungkan semua pihak, (5) Seek First to Understand, Then to be Understood - mendengarkan dengan empati sebelum berusaha dipahami, (6) Synergize - bekerja sama untuk mencapai hasil yang lebih baik.

Kebiasaan ketujuh, Sharpen the Saw, menekankan pentingnya self-renewal dalam empat dimensi: fisik, mental, spiritual, dan sosial-emosional. Ini memastikan sustainability dan pertumbuhan berkelanjutan.''',
        audioUrl: 'https://file-examples.com/storage/fe68c1f7d1b1b1c9e7b1b1c/2017/11/file_example_MP3_1MG.mp3',
        readingTimeMinutes: 9,
        rating: 4.7,
        totalReviews: 950,
        keyInsights: [
          'Proaktif adalah kunci efektivitas',
          'Mulailah dengan tujuan akhir dalam pikiran',
          'Sinergi menghasilkan hasil yang superior',
        ],
        description: 'Tujuh prinsip fundamental untuk mencapai efektivitas pribadi dan profesional.',
        publishedDate: DateTime(2023, 3, 10),
        isPremium: false,
      ),
      BookSummary(
        id: '4',
        title: 'Rich Dad Poor Dad',
        author: 'Robert T. Kiyosaki',
        aboutAuthor: 'Robert T. Kiyosaki adalah seorang pengusaha, investor, dan penulis Amerika yang terkenal karena buku-bukunya tentang pendidikan keuangan dan investasi.',
        category: 'Finance',
        coverImageUrl: imageUrls[3],
        textContent: '''Kiyosaki membandingkan pelajaran finansial dari dua figur ayah: ayah kandungnya (Poor Dad) yang berpendidikan tinggi namun bergumul secara finansial, dan ayah temannya (Rich Dad) yang tidak berpendidikan formal tapi kaya raya.

Perbedaan mindset utama: Poor Dad mengatakan "Aku tidak mampu membelinya", sedangkan Rich Dad bertanya "Bagaimana aku bisa membelinya?". Assets vs Liabilities menjadi konsep kunci - orang kaya membeli aset yang menghasilkan cash flow, orang miskin membeli liabilitas yang mereka kira aset.

Financial literacy mencakup pemahaman tentang income statement, balance sheet, dan cash flow statement. Pendidikan finansial lebih penting daripada pendidikan akademis tradisional untuk mencapai kemerdekaan finansial.

Entrepreneurship dan investasi adalah jalan menuju kebebasan finansial, bukan bekerja untuk orang lain selamanya.''',
        audioUrl: 'https://example.com/audio4.mp3',
        readingTimeMinutes: 8,
        rating: 4.6,
        totalReviews: 1800,
        keyInsights: [
          'Mindset kaya vs mindset miskin',
          'Bedakan antara aset dan liabilitas',
          'Financial literacy adalah kunci',
        ],
        description: 'Pelajaran tentang uang dan investasi dari perspektif yang berbeda.',
        publishedDate: DateTime(2023, 4, 5),
        isPremium: true,
      ),
      BookSummary(
        id: '5',
        title: 'The Power of Now',
        author: 'Eckhart Tolle',
        aboutAuthor: 'Eckhart Tolle adalah seorang spiritual teacher dan penulis yang lahir di Jerman. Dia dikenal karena ajaran spiritualnya tentang kesadaran dan mindfulness.',
        category: 'Philosophy',
        coverImageUrl: imageUrls[4],
        textContent: '''Tolle menjelaskan pentingnya hidup di masa sekarang dan melepaskan diri dari belenggu pikiran yang selalu terjebak di masa lalu atau khawatir tentang masa depan. Present moment adalah satu-satunya waktu yang benar-benar kita miliki.

Ego dan mind-identification adalah sumber utama penderitaan manusia. Dengan mengamati pikiran tanpa terjebak di dalamnya, kita dapat mencapai keadaan presence yang lebih dalam. Pain body - akumulasi emosi negatif dari masa lalu - dapat dilepaskan melalui awareness.

Praktik mindfulness dan meditation membantu mengembangkan kemampuan untuk tetap present. Acceptance terhadap situasi saat ini, tanpa resistance, adalah kunci untuk menemukan peace dan fulfillment.

Transformasi consciousness ini tidak hanya mengubah pengalaman personal, tetapi juga cara kita berinteraksi dengan dunia dan orang lain.''',
        audioUrl: 'https://example.com/audio5.mp3',
        readingTimeMinutes: 6,
        rating: 4.5,
        totalReviews: 720,
        keyInsights: [
          'Masa sekarang adalah satu-satunya realitas',
          'Ego adalah sumber penderitaan',
          'Acceptance membawa kedamaian',
        ],
        description: 'Panduan spiritual untuk mencapai pencerahan dan kedamaian batin.',
        publishedDate: DateTime(2023, 5, 18),
        isPremium: false,
      ),
      BookSummary(
        id: '6',
        title: 'The Lean Startup',
        author: 'Eric Ries',
        aboutAuthor: 'Eric Ries adalah seorang entrepreneur dan penulis Amerika yang dikenal karena metodologi Lean Startup yang revolusioner dalam dunia startup dan business development.',
        category: 'Business',
        coverImageUrl: imageUrls[5],
        textContent: '''Ries memperkenalkan metodologi untuk membangun startup yang sukses melalui pendekatan scientific yang disebut Build-Measure-Learn. Konsep MVP (Minimum Viable Product) memungkinkan entrepreneur untuk menguji hipothesis bisnis dengan investasi minimum.
        
Validated learning adalah proses untuk membuktikan bahwa kemajuan yang dibuat adalah benar-benar valuable bagi customer. Pivot adalah perubahan strategi yang dilakukan berdasarkan pembelajaran dari customer feedback tanpa mengubah visi keseluruhan.
        
Innovation accounting membantu startup mengukur progress, set up milestones, dan prioritize work. Sustainable growth dicapai melalui tiga growth engine: viral, sticky, atau paid growth model.''',
        audioUrl: 'https://example.com/audio6.mp3',
        readingTimeMinutes: 7,
        rating: 4.4,
        totalReviews: 890,
        keyInsights: [
          'Build-Measure-Learn feedback loop',
          'Minimum Viable Product concept',
          'Pivot vs persevere decisions',
        ],
        description: 'Metodologi modern untuk membangun startup yang sustainable dan customer-centric.',
        publishedDate: DateTime(2023, 6, 12),
        isPremium: true,
      ),
      BookSummary(
        id: '7',
        title: 'Sapiens',
        author: 'Yuval Noah Harari',
        aboutAuthor: 'Yuval Noah Harari adalah seorang historian Israel dan profesor di Hebrew University of Jerusalem. Dia dikenal karena karya-karyanya tentang sejarah dunia dan masa depan umat manusia.',
        category: 'History',
        coverImageUrl: imageUrls[6],
        textContent: '''Harari menceritakan sejarah umat manusia dari Homo sapiens yang tidak signifikan 70,000 tahun lalu menjadi penguasa planet ini. Tiga revolusi besar yang mengubah manusia: Cognitive Revolution (70,000 tahun lalu), Agricultural Revolution (12,000 tahun lalu), dan Scientific Revolution (500 tahun lalu).
        
Cognitive Revolution memungkinkan manusia bekerja sama dalam jumlah besar melalui kemampuan bercerita dan menciptakan "imagined realities" seperti agama, uang, dan negara. Agricultural Revolution mengubah manusia dari hunter-gatherers menjadi farmers, yang paradoksnya mengurangi kualitas hidup individual namun meningkatkan populasi.
        
Scientific Revolution dimulai dengan mengakui ignorance dan menggabungkan science dengan politics dan economics untuk menciptakan kemajuan teknologi yang revolusioner.''',
        audioUrl: 'https://example.com/audio7.mp3',
        readingTimeMinutes: 12,
        rating: 4.6,
        totalReviews: 1500,
        keyInsights: [
          'Tiga revolusi yang mengubah manusia',
          'Imagined realities menghubungkan kita',
          'Agriculture revolution adalah trap terbesar',
        ],
        description: 'Sejarah singkat umat manusia dari zaman batu hingga era modern.',
        publishedDate: DateTime(2023, 7, 8),
        isPremium: false,
      ),
      BookSummary(
        id: '8',
        title: 'The Psychology of Money',
        author: 'Morgan Housel',
        aboutAuthor: 'Morgan Housel adalah seorang partner di The Collaborative Fund dan penulis yang fokus pada topik keuangan dan ekonomi behavior. Dia adalah mantan kolumnis di The Motley Fool dan The Wall Street Journal.',
        category: 'Finance',
        coverImageUrl: imageUrls[7],
        textContent: '''Housel menjelaskan bahwa kesuksesan finansial lebih bergantung pada behavior daripada intelligence. Uang bukan hanya tentang matematis atau formula, tetapi tentang psychology dan bagaimana kita berperilaku terhadap uang.
        
Compound interest adalah salah satu kekuatan terbesar dalam keuangan, tetapi sulit dipahami karena tidak intuitif bagi otak manusia. Time horizon yang panjang adalah keunggulan competitive yang jarang dimiliki investor individual maupun institusi.
        
Wealth vs income berbeda - wealth adalah uang yang tidak kamu spending, sedangkan income adalah cash flow. Being reasonable lebih penting daripada being rational dalam keputusan finansial karena keputusan yang reasonable dapat dijalankan konsisten dalam jangka panjang.''',
        audioUrl: 'https://example.com/audio8.mp3',
        readingTimeMinutes: 9,
        rating: 4.7,
        totalReviews: 1100,
        keyInsights: [
          'Behavior beats intelligence in finance',
          'Compound interest needs time to work',
          'Wealth is what you don\'t spend',
        ],
        description: 'Psikologi di balik keputusan keuangan dan cara membangun kekayaan.',
        publishedDate: DateTime(2023, 8, 15),
        isPremium: true,
      ),
      BookSummary(
        id: '9',
        title: 'Mindset',
        author: 'Carol S. Dweck',
        aboutAuthor: 'Carol S. Dweck adalah seorang psikolog Stanford yang terkenal karena penelitiannya tentang motivation, personality, dan development. Dia adalah pionir dalam research tentang growth mindset.',
        category: 'Psychology',
        coverImageUrl: imageUrls[8],
        textContent: '''Dweck mengidentifikasi dua jenis mindset: Fixed Mindset (percaya bahwa kemampuan adalah tetap) dan Growth Mindset (percaya bahwa kemampuan dapat dikembangkan). Growth mindset mendorong learning, resilience, dan achievement yang lebih tinggi.
        
Fixed mindset membuat orang menghindari challenges, give up easily, dan melihat effort sebagai tanda kekurangan talent. Sebaliknya, growth mindset membuat orang embrace challenges, persist melalui obstacles, dan belajar dari criticism.
        
Praise yang fokus pada process dan effort lebih efektif daripada praise yang fokus pada talent atau intelligence. Ini berlaku dalam pendidikan, parenting, business leadership, dan relationships.
        
The power of "yet" - mengubah "I can't do this" menjadi "I can't do this yet" mengubah fixed mindset menjadi growth mindset.''',
        audioUrl: 'https://example.com/audio9.mp3',
        readingTimeMinutes: 8,
        rating: 4.5,
        totalReviews: 980,
        keyInsights: [
          'Growth vs fixed mindset paradigm',
          'Process praise beats talent praise',
          'The transformative power of "yet"',
        ],
        description: 'Bagaimana mindset mempengaruhi kesuksesan dan cara mengembangkan growth mindset.',
        publishedDate: DateTime(2023, 9, 3),
        isPremium: false,
      ),
      BookSummary(
        id: '10',
        title: 'Can\'t Hurt Me',
        author: 'David Goggins',
        aboutAuthor: 'David Goggins adalah seorang retired Navy SEAL, ultra-marathon runner, ultra-distance cyclist, triathlete, dan motivational speaker. Dia dikenal karena mental toughness dan extreme endurance challenges.',
        category: 'Self-Improvement',
        coverImageUrl: imageUrls[9],
        textContent: '''Goggins membagikan journey-nya dari obesity, poverty, dan prejudice menuju menjadi salah satu endurance athlete terkuat di dunia. Konsep "40% rule" - ketika mind mengatakan kita sudah selesai, kita baru menggunakan 40% dari kemampuan sebenarnya.
        
Accountability mirror adalah teknik brutal honesty dengan diri sendiri, menghadapi truth tentang siapa kita dan apa yang perlu diubah. Calloused mind dikembangkan melalui suffering dan hardship yang sengaja dicari untuk membangun mental toughness.
        
Cookie jar adalah koleksi mental dari pencapaian masa lalu yang bisa diakses saat menghadapi challenge. Visualization dan goal setting harus dikombinasikan dengan extreme work ethic dan willingness untuk suffer.
        
Taking souls adalah mentalitas untuk memberikan effort maksimal yang menginspirasi atau intimidate orang lain. Uncommon amongst uncommon - menjadi luar biasa di antara yang sudah luar biasa.''',
        audioUrl: 'https://example.com/audio10.mp3',
        readingTimeMinutes: 10,
        rating: 4.8,
        totalReviews: 1750,
        keyInsights: [
          '40% rule - masih ada 60% di dalam tangki',
          'Accountability mirror untuk brutal honesty',
          'Calloused mind melalui suffering',
        ],
        description: 'Kisah inspiratif tentang mengalahkan odds dan memaksimalkan potensi diri.',
        publishedDate: DateTime(2023, 10, 22),
        isPremium: true,
      ),
      BookSummary(
        id: '11',
        title: 'The Art of War',
        author: 'Sun Tzu',
        aboutAuthor: 'Sun Tzu adalah seorang jenderal, filsuf militer, dan penulis Tiongkok kuno yang hidup sekitar abad ke-6 SM. Dia dikenal sebagai penulis teks strategi militer klasik "The Art of War".',
        category: 'Strategy',
        coverImageUrl: imageUrls[0],
        textContent: '''Teks klasik tentang strategi militer yang telah diterapkan dalam business, politics, dan kehidupan. "Supreme excellence consists of breaking the enemy\'s resistance without fighting" - kemenangan terbaik adalah yang dicapai tanpa konfrontasi langsung.
        
Know yourself and know your enemy - self-awareness dan competitive intelligence adalah kunci strategic advantage. All warfare is based on deception - mengontrol informasi dan persepsi adalah crucial dalam strategy.
        
Speed is the essence of war - timing dan execution yang cepat seringkali lebih penting dari perfect planning. Flexibility dan adaptability lebih valuable dari rigid plans karena kondisi selalu berubah.''',
        audioUrl: 'https://example.com/audio11.mp3',
        readingTimeMinutes: 6,
        rating: 4.3,
        totalReviews: 650,
        keyInsights: [
          'Win without fighting is supreme',
          'Know yourself and your competition',
          'Speed and timing beat perfection',
        ],
        description: 'Strategi klasik yang relevan untuk business dan kehidupan modern.',
        publishedDate: DateTime(2023, 11, 5),
        isPremium: false,
      ),
      BookSummary(
        id: '12',
        title: 'Educated',
        author: 'Tara Westover',
        aboutAuthor: 'Tara Westover adalah seorang historian dan memoirist Amerika. Dia meraih gelar PhD dalam History dari Cambridge University setelah tidak pernah mengenyam pendidikan formal hingga usia 17 tahun.',
        category: 'Biography',
        coverImageUrl: imageUrls[1],
        textContent: '''Memoir powerful tentang education sebagai emancipation. Westover tumbuh di keluarga Mormon fundamentalis yang menolak formal education, medical care, dan government authority. Pendidikan menjadi jalan keluar dari toxic family environment.
        
Self-taught learning dari tidak tahu apa-apa tentang history, science, atau literature hingga meraih PhD dari Cambridge University. Power of education untuk mengubah identity dan membuka possibility yang tak terbayangkan sebelumnya.
        
Conflict antara loyalty terhadap family dan pursuit of truth melalui education. Trauma dan abuse bisa diatasi melalui education dan self-determination, meski dengan cost yang sangat personal.''',
        audioUrl: 'https://example.com/audio12.mp3',
        readingTimeMinutes: 9,
        rating: 4.6,
        totalReviews: 1320,
        keyInsights: [
          'Education sebagai liberation',
          'Self-directed learning bisa mengubah hidup',
          'Truth sometimes conflicts dengan loyalty',
        ],
        description: 'Memoir tentang kekuatan transformatif pendidikan dan pengetahuan.',
        publishedDate: DateTime(2023, 12, 18),
        isPremium: true,
      ),
      BookSummary(
        id: '13',
        title: 'Zero to One',
        author: 'Peter Thiel',
        aboutAuthor: 'Peter Thiel adalah seorang entrepreneur, investor, dan penulis Amerika. Dia adalah co-founder PayPal dan Palantir, serta investor awal Facebook. Saat ini dia menjalankan Founders Fund sebagai venture capital firm.',
        category: 'Business',
        coverImageUrl: imageUrls[2],
        textContent: '''Thiel membedakan antara horizontal progress (copying things that work, 1 to n) dan vertical progress (doing new things, 0 to 1). Monopoly business lebih valuable daripada competitive business karena dapat menentukan price dan focus pada innovation.
        
Competition is for losers - instead of competing in existing markets, create new markets. Definite optimism (specific plans untuk future yang better) lebih powerful daripada indefinite optimism (believing future akan better tanpa specific plans).
        
Seven questions every business must answer: engineering, timing, monopoly, people, distribution, durability, dan secret question. Last mover advantage lebih penting dari first mover advantage.''',
        audioUrl: 'https://example.com/audio13.mp3',
        readingTimeMinutes: 8,
        rating: 4.5,
        totalReviews: 890,
        keyInsights: [
          '0 to 1 beats 1 to n innovation',
          'Monopolies drive innovation',
          'Definite optimism dengan specific plans',
        ],
        description: 'Panduan untuk membangun startup yang menciptakan nilai baru.',
        publishedDate: DateTime(2024, 1, 10),
        isPremium: false,
      ),
      BookSummary(
        id: '14',
        title: 'The Subtle Art of Not Giving a F*ck',
        author: 'Mark Manson',
        aboutAuthor: 'Mark Manson adalah seorang penulis dan blogger Amerika yang terkenal karena pendekatan no-nonsense terhadap pengembangan diri. Blognya telah dibaca jutaan orang di seluruh dunia.',
        category: 'Self-Help',
        coverImageUrl: imageUrls[3],
        textContent: '''Manson mengajarkan bahwa happiness bukan goal yang harus dikejar, tapi by-product dari meaningful activities. Kita punya limited fucks to give, jadi harus pilih carefully apa yang benar-benar important.
        
Problems are inevitable - the key is choosing good problems to have. Values-based living lebih sustainable daripada feelings-based atau outcome-based living. Responsibility vs fault - kita tidak selalu at fault untuk apa yang terjadi, tapi kita selalu responsible untuk response kita.
        
Certainty is the enemy of growth - doubt dan uncertainty adalah natural dan healthy. Death reminder membantu prioritize what truly matters dan stop wasting time on trivial things.''',
        audioUrl: 'https://example.com/audio14.mp3',
        readingTimeMinutes: 7,
        rating: 4.4,
        totalReviews: 1200,
        keyInsights: [
          'Choose your problems wisely',
          'Values over feelings or outcomes',
          'Uncertainty drives growth',
        ],
        description: 'Pendekatan unconventional untuk hidup yang meaningful dan authentic.',
        publishedDate: DateTime(2024, 2, 14),
        isPremium: true,
      ),
      BookSummary(
        id: '15',
        title: 'Ikigai',
        author: 'Hector Garcia & Francesc Miralles',
        aboutAuthor: 'Hector Garcia adalah seorang penulis dan engineer Spanyol yang tinggal di Jepang. Francesc Miralles adalah seorang penulis dan jurnalis yang telah menulis lebih dari 20 buku tentang psychology dan spirituality.',
        category: 'Philosophy',
        coverImageUrl: imageUrls[4],
        textContent: '''Ikigai adalah Japanese concept untuk "reason for being" - intersection dari what you love, what you\'re good at, what the world needs, dan what you can be paid for. People di Okinawa yang memiliki strong ikigai cenderung hidup lebih lama dan bahagia.
        
Flow state dicapai ketika activity sesuai dengan skill level - too easy akan boring, too difficult akan anxiety. Moai adalah social support network yang memberikan sense of belonging dan shared purpose.
        
Hara hachi bu - eat until 80% full, adalah salah satu rahasia longevity. Stay active secara fisik dan mental, maintain social connections, dan have sense of purpose adalah kunci untuk centenarian lifestyle.''',
        audioUrl: 'https://example.com/audio15.mp3',
        readingTimeMinutes: 6,
        rating: 4.3,
        totalReviews: 850,
        keyInsights: [
          'Ikigai sebagai reason for being',
          'Flow state untuk optimal experience',
          'Community dan purpose untuk longevity',
        ],
        description: 'Rahasia panjang umur dan bahagia dari Jepang.',
        publishedDate: DateTime(2024, 3, 20),
        isPremium: false,
      ),
    ];
  }

  List<Achievement> getSampleAchievements() {
    return [
      Achievement(
        id: 'first_summary',
        title: 'First Steps',
        description: 'Baca summary pertama Anda',
        iconPath: 'assets/icons/first_book.png',
        type: AchievementType.summariesRead,
        targetValue: 1,
      ),
      Achievement(
        id: 'ten_summaries',
        title: 'Knowledge Seeker',
        description: 'Baca 10 summary',
        iconPath: 'assets/icons/knowledge.png',
        type: AchievementType.summariesRead,
        targetValue: 10,
      ),
      Achievement(
        id: 'fifty_summaries',
        title: 'Bookworm',
        description: 'Baca 50 summary',
        iconPath: 'assets/icons/bookworm.png',
        type: AchievementType.summariesRead,
        targetValue: 50,
      ),
      Achievement(
        id: 'seven_day_streak',
        title: 'Week Warrior',
        description: 'Baca setiap hari selama 7 hari',
        iconPath: 'assets/icons/streak.png',
        type: AchievementType.streak,
        targetValue: 7,
      ),
      Achievement(
        id: 'first_audio',
        title: 'Audio Explorer',
        description: 'Dengarkan summary audio pertama',
        iconPath: 'assets/icons/headphones.png',
        type: AchievementType.firstAudio,
        targetValue: 1,
      ),
      Achievement(
        id: 'category_explorer',
        title: 'Category Explorer',
        description: 'Jelajahi 5 kategori berbeda',
        iconPath: 'assets/icons/explore.png',
        type: AchievementType.categoryExplorer,
        targetValue: 5,
      ),
    ];
  }

  List<Quote> getSampleQuotes() {
    return [
      Quote(
        id: '1',
        text: 'Your mountain is the block between you and the life you want to live. Facing it is also the only path to your freedom and becoming.',
        author: 'Brianna Wiest',
        bookTitle: 'The Mountain Is You',
        imageUrl: 'https://images.unsplash.com/photo-1494790108755-2616c78bb3ed?w=150&h=150&fit=crop&crop=face',
      ),
      Quote(
        id: '2',
        text: 'The cave you fear to enter holds the treasure you seek.',
        author: 'Joseph Campbell',
        bookTitle: 'The Hero with a Thousand Faces',
        imageUrl: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=150&h=150&fit=crop&crop=face',
      ),
      Quote(
        id: '3',
        text: 'You are not stuck because you cannot change. You are stuck because you will not change.',
        author: 'Mel Robbins',
        bookTitle: 'The 5 Second Rule',
        imageUrl: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=150&h=150&fit=crop&crop=face',
      ),
      Quote(
        id: '4',
        text: 'The quality of your life is the quality of the questions you ask yourself.',
        author: 'Tony Robbins',
        bookTitle: 'Awaken the Giant Within',
        imageUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150&h=150&fit=crop&crop=face',
      ),
      Quote(
        id: '5',
        text: 'What we think, we become. What we feel, we attract. What we imagine, we create.',
        author: 'Buddha',
        bookTitle: 'The Dhammapada',
        imageUrl: 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=150&h=150&fit=crop&crop=face',
      ),
      Quote(
        id: '6',
        text: 'Success is not about being perfect. It is about being willing to be imperfect and still taking action.',
        author: 'Marie Forleo',
        bookTitle: 'Everything is Figureoutable',
        imageUrl: 'https://images.unsplash.com/photo-1489424731084-a5d8b219a5bb?w=150&h=150&fit=crop&crop=face',
      ),
      Quote(
        id: '7',
        text: 'You do not have to be great to get started, but you have to get started to be great.',
        author: 'Les Brown',
        bookTitle: 'Live Your Dreams',
        imageUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150&h=150&fit=crop&crop=face',
      ),
    ];
  }
}