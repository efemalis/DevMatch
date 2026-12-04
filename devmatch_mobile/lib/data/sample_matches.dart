import '../models/match_models.dart';

final List<MatchProfileItem> sampleCandidates = [
  MatchProfileItem(
    id: 'cand-1',
    name: 'Ahmet Yılmaz',
    role: 'Senior .NET Backend Engineer',
    location: 'İstanbul • Hibrit',
    langScore: 95,
    archScore: 90,
    actScore: 91,
    matchedCriteria: 6,
    totalCriteria: 7,
    topStack: ['C#', '.NET 8', 'PostgreSQL', 'Docker'],
    summary:
        '14 public repoda ASP.NET Core 8 ve EF Core bağımlılıkları doğrulandı. 4.000 RPS iddiası kapalı ortam gerektirdiği için doğrulanamaz işaretlendi.',
    claims: const [
      TruthClaimItem(
        claim: 'ASP.NET Core 8 & EF Core',
        cvQuote: 'ASP.NET Core 8 ve PostgreSQL ile yüksek kapasiteli cüzdan API geliştirildi.',
        state: VerificationState.verified,
        filePath: 'src/Ledgerly.Api/Ledgerly.Api.csproj (Satır 4-9)',
        explanation: 'TargetFramework net8.0 ve Npgsql paketi .csproj dosyasında doğrudan doğrulandı.',
      ),
      TruthClaimItem(
        claim: 'xUnit Birim Testleri',
        cvQuote: 'xUnit ve Moq ile test katmanı kuruldu.',
        state: VerificationState.partial,
        filePath: 'tests/Ledgerly.UnitTests/WalletTests.cs',
        explanation: 'Birim test projesi var ancak entegrasyon testi bulunamadı.',
      ),
      TruthClaimItem(
        claim: '4.000 RPS Canlı Trafik',
        cvQuote: 'Saniyede 4.000 işlem kapasiteli mimari.',
        state: VerificationState.unverifiable,
        explanation: 'Canlı sunucu yükü statik GitHub kodundan ölçülemez; mülakatta sorulmalıdır.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'cand-2',
    name: 'Elif Soylu',
    role: 'Full-Stack & Flutter Engineer',
    location: 'İstanbul • Uzaktan',
    langScore: 90,
    archScore: 84,
    actScore: 82,
    matchedCriteria: 5,
    totalCriteria: 6,
    topStack: ['TypeScript', 'React', 'Flutter', 'Dart'],
    summary:
        'React 18 ve Flutter projeleri package.json ve pubspec.yaml üzerinden kanıtlandı. GraphQL için public repolarda kanıt bulunamadı.',
    claims: const [
      TruthClaimItem(
        claim: 'React 18 & TypeScript',
        cvQuote: 'React 18 ve TypeScript ile B2B SaaS panelleri geliştirildi.',
        state: VerificationState.verified,
        filePath: 'TourDesk-Manager/package.json (Satır 12-19)',
        explanation: 'React 18.3 ve TypeScript 5.6 bağımlılıkları doğrulandı.',
      ),
      TruthClaimItem(
        claim: 'GraphQL & Apollo Client',
        cvQuote: 'GraphQL ile yüksek trafikli e-ticaret arayüzleri kodlandı.',
        state: VerificationState.noEvidence,
        explanation: 'Taranan 9 public reponun hiçbirinde graphql veya apollo paketi bulunamadı.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'cand-3',
    name: 'Zeynep Kaya',
    role: 'Mid Backend Developer',
    location: 'Ankara • Hibrit',
    langScore: 72,
    archScore: 56,
    actScore: 58,
    matchedCriteria: 4,
    totalCriteria: 7,
    topStack: ['C#', 'MS SQL', 'JWT'],
    summary:
        'Temel ASP.NET Core Web API ve SQL Server pratiği güçlü; ancak ilanda aranan Docker ve RabbitMQ için açık kaynak kanıtı yok.',
    claims: const [
      TruthClaimItem(
        claim: 'ASP.NET Core & MS SQL',
        cvQuote: 'ASP.NET Core Web API ve MS SQL Server ile stok takip servisleri yazıldı.',
        state: VerificationState.verified,
        filePath: 'Store.Api/Store.Api.csproj',
        explanation: 'Microsoft.EntityFrameworkCore.SqlServer paketi doğrulandı.',
      ),
      TruthClaimItem(
        claim: 'Docker & RabbitMQ',
        cvQuote: 'Konteyner ve mesaj kuyruğu mimarisi.',
        state: VerificationState.noEvidence,
        explanation: 'Public repolarda Dockerfile veya RabbitMQ istemcisi bulunamadı.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'cand-4',
    name: 'Mert Aydın',
    role: 'Cloud & Go Backend Engineer',
    location: 'İzmir • Uzaktan',
    langScore: 92,
    archScore: 88,
    actScore: 79,
    matchedCriteria: 6,
    totalCriteria: 6,
    topStack: ['Go', 'Docker', 'PostgreSQL', 'gRPC'],
    summary:
        'Go modülleri, gRPC proto tanımları ve çok aşamalı Dockerfile yapıları 11 repoda doğrulandı. Yüksek mimari disiplin.',
    claims: const [
      TruthClaimItem(
        claim: 'Go 1.22 & gRPC',
        cvQuote: 'Yüksek performanslı Go mikroservisleri ve gRPC haberleşmesi.',
        state: VerificationState.verified,
        filePath: 'payment-engine/go.mod (Satır 1-14)',
        explanation: 'google.golang.org/grpc ve protobuf tanımları doğrudan doğrulandı.',
      ),
      TruthClaimItem(
        claim: 'Docker & CI/CD',
        cvQuote: 'GitHub Actions ile otomatik container build hattı.',
        state: VerificationState.verified,
        filePath: '.github/workflows/build.yml',
        explanation: 'Multi-stage Dockerfile ve CI pipeline aktif.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'cand-5',
    name: 'Caner Demir',
    role: 'Full-Stack Developer',
    location: 'İstanbul • Ofiste',
    langScore: 42,
    archScore: 28,
    actScore: 24,
    matchedCriteria: 1,
    totalCriteria: 7,
    topStack: ['JavaScript', 'HTML', 'CSS'],
    summary:
        'Public repolarda yalnızca statik HTML/JS projeleri mevcut. CV’de belirtilen Kubernetes ve Go için açık kaynak kanıtı bulunamadı.',
    claims: const [
      TruthClaimItem(
        claim: 'Kubernetes & Go',
        cvQuote: 'Kubernetes üzerinde Go mikroservis mimarisi kuruldu.',
        state: VerificationState.noEvidence,
        explanation: '8 public reponun hiçbirinde go.mod veya k8s manifesti bulunamadı.',
      ),
      TruthClaimItem(
        claim: 'Kurumsal Private Projeler',
        cvQuote: 'Özel şirket içi yönetim panelleri geliştirildi.',
        state: VerificationState.unverifiable,
        explanation: 'Kapalı (private) repolar okunamadığı için mülakatta sözlü doğrulama gerekir.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'cand-6',
    name: 'Selin Arslan',
    role: 'Mobile Engineer (Flutter)',
    location: 'İstanbul • Hibrit',
    langScore: 88,
    archScore: 81,
    actScore: 85,
    matchedCriteria: 5,
    totalCriteria: 6,
    topStack: ['Flutter', 'Dart', 'Firebase', 'REST API'],
    summary:
        'Temiz BLoC/Provider state yönetimi ve Firebase entegrasyonları 7 repoda doğrulandı. Aktif commit geçmişi tutarlı.',
    claims: const [
      TruthClaimItem(
        claim: 'Flutter & Firebase',
        cvQuote: 'Flutter ve Firebase Auth/Firestore ile gerçek zamanlı mobil uygulama.',
        state: VerificationState.verified,
        filePath: 'pubspec.yaml (Satır 28-35)',
        explanation: 'firebase_core, cloud_firestore ve flutter_bloc paketleri doğrulandı.',
      ),
      TruthClaimItem(
        claim: 'Widget & Integration Tests',
        cvQuote: 'Otomatik arayüz testleri yazıldı.',
        state: VerificationState.partial,
        filePath: 'test/widget_test.dart',
        explanation: 'Temel widget testleri mevcut ancak uçtan uca entegrasyon testi yok.',
      ),
    ],
  ),
];

final List<MatchProfileItem> sampleJobs = [
  MatchProfileItem(
    id: 'job-1',
    name: 'TGS Teknoloji A.Ş.',
    role: 'Senior .NET Backend Developer',
    location: 'İstanbul (Hibrit) • 110.000₺+',
    langScore: 96,
    archScore: 92,
    actScore: 90,
    matchedCriteria: 6,
    totalCriteria: 6,
    topStack: ['C#', '.NET 8', 'SQL Server', 'Docker'],
    summary:
        'GitHub repolarınızdaki ASP.NET Core 8 ve EF Core mimarisi ilan kriterleriyle tam eşleşti. Teknik mülakata doğrudan geçiş hakkı.',
    claims: const [
      TruthClaimItem(
        claim: 'ASP.NET Core 8 & REST API',
        cvQuote: 'Zorunlu Kriter: Kurumsal C# ve .NET 8 ile yüksek erişilebilirlikli API.',
        state: VerificationState.verified,
        filePath: 'Eşleşen Reponuz: Ledgerly-Backend (.csproj)',
        explanation: 'Reponuzdaki net8.0 ve katmanlı mimari bu kriteri doğrudan kanıtlıyor.',
      ),
      TruthClaimItem(
        claim: 'İlişkisel Veritabanı (SQL / PG)',
        cvQuote: 'Zorunlu Kriter: MS SQL Server veya PostgreSQL sorgu optimizasyonu.',
        state: VerificationState.verified,
        filePath: 'Eşleşen Reponuz: AppDbContext.cs',
        explanation: 'EF Core indeksleme ve concurrency kontrolü repolarınızda doğrulandı.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'job-2',
    name: 'FinPay Teknoloji',
    role: 'Backend Engineer (FinTech)',
    location: 'İstanbul (Uzaktan) • 95.000₺+',
    langScore: 91,
    archScore: 86,
    actScore: 84,
    matchedCriteria: 5,
    totalCriteria: 6,
    topStack: ['C#', 'PostgreSQL', 'Redis', 'Docker'],
    summary:
        'Finansal cüzdan ve double-entry ledger projeleriniz FinPay ödeme altyapısı ekibiyle yüksek uyum gösteriyor.',
    claims: const [
      TruthClaimItem(
        claim: 'PostgreSQL & Docker Compose',
        cvQuote: 'Zorunlu Kriter: Konteynerize PostgreSQL geliştirme ortamı.',
        state: VerificationState.verified,
        filePath: 'Eşleşen Reponuz: docker-compose.yml',
        explanation: 'PostgreSQL servis tanımı ve idempotency yapısı doğrulandı.',
      ),
      TruthClaimItem(
        claim: 'Kafka / RabbitMQ',
        cvQuote: 'Tercihen: Asenkron mesaj kuyruğu deneyimi.',
        state: VerificationState.noEvidence,
        explanation: 'Public repolarınızda henüz mesaj kuyruğu paketi bulunamadı.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'job-3',
    name: 'PixelCraft Studio',
    role: 'Full-Stack & Mobile Engineer',
    location: 'Uzaktan • 85.000₺+',
    langScore: 88,
    archScore: 85,
    actScore: 80,
    matchedCriteria: 5,
    totalCriteria: 6,
    topStack: ['TypeScript', 'React', 'Flutter', 'Next.js'],
    summary:
        'Hem Next.js/React web projeleriniz hem de Flutter mobil uygulamanız pozisyonun hibrit beklentisini karşılıyor.',
    claims: const [
      TruthClaimItem(
        claim: 'React / Next.js & TypeScript',
        cvQuote: 'Zorunlu Kriter: Modern TypeScript web arayüzleri.',
        state: VerificationState.verified,
        filePath: 'Eşleşen Reponuz: TourDesk-App (package.json)',
        explanation: 'Next.js ve TypeScript bağımlılıkları doğrulandı.',
      ),
      TruthClaimItem(
        claim: 'Flutter Mobil Geliştirme',
        cvQuote: 'Zorunlu Kriter: Dart/Flutter ile çapraz platform geliştirme.',
        state: VerificationState.verified,
        filePath: 'Eşleşen Reponuz: devmatch_mobile (pubspec.yaml)',
        explanation: 'Flutter bileşen mimarisi ve Material 3 kullanımı doğrulandı.',
      ),
    ],
  ),
  MatchProfileItem(
    id: 'job-4',
    name: 'CloudScale AI',
    role: 'Junior / Mid Go Backend Dev',
    location: 'Ankara (Hibrit) • 75.000₺+',
    langScore: 68,
    archScore: 62,
    actScore: 70,
    matchedCriteria: 3,
    totalCriteria: 5,
    topStack: ['Go', 'Docker', 'PostgreSQL', 'gRPC'],
    summary:
        'Backend mimari temeliniz güçlü; Go dilinde birkaç public repo ekleyerek uyum skorunuzu %85 üzerine çıkarabilirsiniz.',
    claims: const [
      TruthClaimItem(
        claim: 'Go (Golang) Servisleri',
        cvQuote: 'Zorunlu Kriter: Go ile mikroservis geliştirme.',
        state: VerificationState.partial,
        explanation: 'Temel backend deneyiminiz var ancak Go dilinde henüz az sayıda public kanıt bulunuyor.',
      ),
    ],
  ),
];

final List<InterviewInvite> activeInvites = [
  InterviewInvite(
    id: 'inv-initial',
    companyName: 'TGS Teknoloji A.Ş.',
    candidateName: 'Ali Efe Malış',
    roleTitle: 'Senior .NET Backend Developer',
    availableSlots: const [
      '1 Aralık Salı • 14:00',
      '2 Aralık Çarşamba • 11:00',
      '3 Aralık Perşembe • 16:00',
    ],
  ),
];