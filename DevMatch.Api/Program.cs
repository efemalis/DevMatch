using System.Text;
using DevMatch.Api.Data;
using DevMatch.Api.Services;
using DevMatch.Api.Services.Evidence;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);

// Bu bilgisayara özel ayarlar (ör. GitHub:Token). Dosya git dışında tutulur.
builder.Configuration.AddJsonFile("appsettings.Local.json", optional: true);

builder.Services.AddControllers();
builder.Services.AddHttpClient();
builder.Services.AddMemoryCache();
builder.Services.AddScoped<WebStateBuilder>();
builder.Services.AddSingleton<GitHubScanner>();
builder.Services.AddSingleton<EvidenceScanQueue>();
builder.Services.AddHostedService<EvidenceScanWorker>();
builder.Services.AddSingleton<AnalysisQueue>();
builder.Services.AddHostedService<AnalysisBackgroundWorker>();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.SwaggerDoc("v1", new OpenApiInfo { Title = "DevMatch API", Version = "v1" });
    c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header,
        Description = "JWT token değerini girin."
    });
    c.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" }
            },
            Array.Empty<string>()
        }
    });
});

// SQL Server Bağlantısı
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("DefaultConnection")));

// JWT Authentication & Authorization
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = builder.Configuration["Jwt:Issuer"],
            ValidAudience = builder.Configuration["Jwt:Audience"],
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(builder.Configuration["Jwt:Key"]!))
        };
    });
builder.Services.AddAuthorization();

builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowAll", p =>
        p.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader());
});

var app = builder.Build();

await DbSeeder.SeedAsync(app.Services);

app.UseCors("AllowAll");
app.UseSwagger();
app.UseSwaggerUI();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapGet("/api/health", () => new { status = "DevMatch API ve SQL Server ayakta!" });

// Yerelde varsayılan adres localhost:5000. Azure gibi barındırma ortamları
// (ASPNETCORE_URLS / ASPNETCORE_HTTP_PORTS) veya --urls ile verilen adres önceliklidir.
var hostedUrls = builder.Configuration["urls"]
    ?? builder.Configuration["http_ports"]
    ?? Environment.GetEnvironmentVariable("ASPNETCORE_URLS")
    ?? Environment.GetEnvironmentVariable("ASPNETCORE_HTTP_PORTS");

if (string.IsNullOrWhiteSpace(hostedUrls))
    app.Run("http://localhost:5000");
else
    app.Run();