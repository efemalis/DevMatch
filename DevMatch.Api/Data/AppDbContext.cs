using DevMatch.Api.Entities;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<User> Users => Set<User>();
    public DbSet<TruthClaim> TruthClaims => Set<TruthClaim>();
    public DbSet<JobPosting> JobPostings => Set<JobPosting>();
    public DbSet<InterviewInvite> InterviewInvites => Set<InterviewInvite>();
    public DbSet<AnalysisJob> AnalysisJobs => Set<AnalysisJob>();
    public DbSet<ShortlistEntry> ShortlistEntries => Set<ShortlistEntry>();
    public DbSet<JobApplication> JobApplications => Set<JobApplication>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.Entity<User>()
            .HasIndex(u => u.Email)
            .IsUnique();

modelBuilder.Entity<JobApplication>()
    .HasIndex(a => new { a.DeveloperId, a.JobPostingId })
    .IsUnique();

        modelBuilder.Entity<User>()
            .HasMany(u => u.Claims)
            .WithOne()
            .HasForeignKey(c => c.UserId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}