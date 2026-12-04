using DevMatch.Api.Entities;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Data;

public static class DbSeeder
{
    public static async Task SeedAsync(IServiceProvider services)
    {
        using var scope = services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();

        await db.Database.MigrateAsync();

        if (await db.Users.AnyAsync()) return;

        var company = new User
        {
            FullName = "DevMatch Kurumsal İK",
            Email = "ik@devmatch.io",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("123456"),
            Role = UserRole.Company,
            RoleTitle = "Teknik İşe Alım & İK",
            Location = "İstanbul, TR",
            GitHubUsername = "devmatch.io",
            Summary = "GitHub kanıt matrisi ile doğrulanmış yazılım mühendislerini işe alıyoruz."
        };

        var dev1 = new User
        {
            FullName = "Ali Efe Malış",
            Email = "dev@devmatch.io",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("123456"),
            Role = UserRole.Developer,
            RoleTitle = "Full-Stack Software Engineer",
            Location = "İstanbul, TR",
            GitHubUsername = "efemalis",
            LangScore = 91,
            ArchScore = 88,
            ActScore = 94,
            TopStack = new List<string> { "C#", ".NET 8", "Flutter", "SQL Server", "Next.js" },
            Summary = "ASP.NET Core, Flutter ve SQL Server ile uçtan uca ölçeklenebilir uygulamalar geliştiriyorum."
        };

        var dev2 = new User
        {
            FullName = "Zeynep Kaya",
            Email = "zeynep@devmatch.io",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("123456"),
            Role = UserRole.Developer,
            RoleTitle = "Backend & Cloud Engineer",
            Location = "Ankara, TR",
            GitHubUsername = "zeynepkaya-dev",
            LangScore = 87,
            ArchScore = 90,
            ActScore = 82,
            TopStack = new List<string> { "Go", "PostgreSQL", "Docker", "Kubernetes" },
            Summary = "Yüksek trafikli mikroservisler ve dağıtık sistemler üzerine çalışıyorum."
        };

        var dev3 = new User
        {
            FullName = "Mert Demir",
            Email = "mert@devmatch.io",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("123456"),
            Role = UserRole.Developer,
            RoleTitle = "Mobile Application Developer",
            Location = "İzmir, TR",
            GitHubUsername = "mertdemir-mobile",
            LangScore = 84,
            ArchScore = 79,
            ActScore = 88,
            TopStack = new List<string> { "Flutter", "Dart", "Firebase", "REST API" },
            Summary = "Cross-platform mobil uygulamalar ve akıcı kullanıcı arayüzleri geliştiriyorum."
        };

        db.Users.AddRange(company, dev1, dev2, dev3);
        await db.SaveChangesAsync();

        db.TruthClaims.AddRange(
            new TruthClaim
            {
                UserId = dev1.Id,
                Claim = "ASP.NET Core & SQL Server API deneyimi",
                CvQuote = "Entity Framework Core ve JWT ile REST API geliştirdim.",
                State = VerificationState.Verified,
                FilePath = "github.com/efemalis/DevMatch.Api",
                Explanation = "AuthController ve AppDbContext sınıflarında doğrulandı."
            },
            new TruthClaim
            {
                UserId = dev1.Id,
                Claim = "Flutter cross-platform geliştirme",
                CvQuote = "Mobil ve masaüstü için Flutter uygulaması yazdım.",
                State = VerificationState.Verified,
                FilePath = "github.com/efemalis/devmatch_mobile",
                Explanation = "Dart/Flutter proje yapısı ve HTTP servisleri doğrulandı."
            },
            new TruthClaim
            {
                UserId = dev2.Id,
                Claim = "Go ile mikroservis mimarisi",
                CvQuote = "Go ve Docker ile dağıtık servisler kurdum.",
                State = VerificationState.Verified,
                FilePath = "github.com/zeynepkaya-dev/go-mesh",
                Explanation = "Dockerfile ve Go modülleri public repoda doğrulandı."
            },
            new TruthClaim
            {
                UserId = dev3.Id,
                Claim = "Flutter state management",
                CvQuote = "Büyük ölçekli Flutter projelerinde durum yönetimi yaptım.",
                State = VerificationState.Partial,
                FilePath = "github.com/mertdemir-mobile/shop-app",
                Explanation = "Temel Flutter repoları mevcut, kapsamlı test dosyası sınırlı."
            }
        );

        db.JobPostings.AddRange(
            new JobPosting
            {
                CompanyId = company.Id,
                CompanyName = company.FullName,
                Title = "Senior .NET Backend Developer",
                Location = "İstanbul / Hibrit",
                Summary = "ASP.NET Core, SQL Server ve yüksek performanslı API geliştirme.",
                RequiredStack = new List<string> { "C#", ".NET 8", "SQL Server", "Docker" }
            },
            new JobPosting
            {
                CompanyId = company.Id,
                CompanyName = company.FullName,
                Title = "Flutter Mobile Engineer",
                Location = "Uzaktan / Tam Zamanlı",
                Summary = "Modern arayüzlü, REST API entegreli Flutter uygulamaları geliştirme.",
                RequiredStack = new List<string> { "Flutter", "Dart", "REST API" }
            },
            new JobPosting
            {
                CompanyId = company.Id,
                CompanyName = company.FullName,
                Title = "Go Distributed Systems Engineer",
                Location = "Ankara / Hibrit",
                Summary = "Mikroservis, PostgreSQL ve konteyner orkestrasyonu.",
                RequiredStack = new List<string> { "Go", "PostgreSQL", "Docker" }
            }
        );

        await db.SaveChangesAsync();
    }
}