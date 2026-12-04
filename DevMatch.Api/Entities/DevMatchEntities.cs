namespace DevMatch.Api.Entities;

public enum UserRole
{
    Company = 0,
    Developer = 1
}

public enum VerificationState
{
    Verified = 0,
    Partial = 1,
    NoEvidence = 2,
    Unverifiable = 3
}

public enum JobStatus
{
    Queued = 0,
    Fetching = 1,
    Extracting = 2,
    Scoring = 3,
    Done = 4,
    Failed = 5
}

public enum ApplicationStatus
{
    Applied = 0,
    UnderReview = 1,
    Interview = 2,
    Offer = 3,
    Rejected = 4
}

public class User
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public UserRole Role { get; set; } = UserRole.Developer;

    public string? RoleTitle { get; set; }
    public string? Location { get; set; }
    public string? GitHubUsername { get; set; }
    public string? Summary { get; set; }

    public int LangScore { get; set; }
    public int ArchScore { get; set; }
    public int ActScore { get; set; }

    public List<string> TopStack { get; set; } = new();
    public List<TruthClaim> Claims { get; set; } = new();

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class TruthClaim
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string Claim { get; set; } = string.Empty;
    public string CvQuote { get; set; } = string.Empty;
    public VerificationState State { get; set; } = VerificationState.Unverifiable;
    public string? FilePath { get; set; }
    public string Explanation { get; set; } = string.Empty;
}

public class JobPosting
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CompanyId { get; set; }
    public string CompanyName { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Location { get; set; } = string.Empty;
    public string Summary { get; set; } = string.Empty;
    public List<string> RequiredStack { get; set; } = new();
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class InterviewInvite
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CompanyId { get; set; }
    public Guid DeveloperId { get; set; }
    public string CompanyName { get; set; } = string.Empty;
    public string CandidateName { get; set; } = string.Empty;
    public string RoleTitle { get; set; } = string.Empty;
    public List<string> AvailableSlots { get; set; } = new();
    public string? SelectedSlot { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class AnalysisJob
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string GitHubUsername { get; set; } = string.Empty;
    public string CvText { get; set; } = string.Empty;

    public JobStatus Status { get; set; } = JobStatus.Queued;
    public string? ResultJson { get; set; }
    public string? ErrorMessage { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? CompletedAt { get; set; }
}

public class ShortlistEntry
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string TargetId { get; set; } = string.Empty;
    public string TargetName { get; set; } = string.Empty;
    public string TargetRole { get; set; } = string.Empty;
    public bool IsCompanyAction { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class JobApplication
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid JobPostingId { get; set; }
    public Guid DeveloperId { get; set; }
    public Guid CompanyId { get; set; }

    public string CompanyName { get; set; } = string.Empty;
    public string JobTitle { get; set; } = string.Empty;
    public string DeveloperName { get; set; } = string.Empty;

    public ApplicationStatus Status { get; set; } = ApplicationStatus.Applied;
    public int MatchScore { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}