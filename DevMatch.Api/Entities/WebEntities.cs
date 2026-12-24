using System.ComponentModel.DataAnnotations;

namespace DevMatch.Api.Entities;

// Web sitesinin ek kayıtları. Kullanıcı, ilan, başvuru, mülakat daveti ve kısa
// liste mobil uygulamayla ortak tablolardadır; burada yalnızca onların web'e
// özgü ayrıntıları durur. Zamanlar Unix milisaniyesidir.

/// <summary>İlanın web formundaki ayrıntıları ve değerlendirme ağırlıkları.</summary>
public class WebJobDetail
{
    [Key] public Guid JobPostingId { get; set; }
    public string DetailsJson { get; set; } = "{}";
    public int LangWeight { get; set; } = 45;
    public int ArchWeight { get; set; } = 30;
    public int ActWeight { get; set; } = 25;
}

/// <summary>Geliştiricinin son tamamlanmış kanıt taraması.</summary>
public class WebEvidence
{
    [Key] public Guid UserId { get; set; }
    [MaxLength(60)] public string GitHub { get; set; } = string.Empty;
    [MaxLength(200)] public string CvName { get; set; } = string.Empty;
    public string ReportJson { get; set; } = "{}";
    public string LogJson { get; set; } = "[]";
    public long StartedAt { get; set; }
    /// <summary>Açıkça izin verilmedikçe rapor girişsiz açılamaz.</summary>
    public bool IsPublic { get; set; }
}

/// <summary>Süren veya hata almış tarama; bitince silinir, sonucu WebEvidence'a yazılır.</summary>
public class WebScan
{
    [Key] public Guid UserId { get; set; }
    [MaxLength(60)] public string GitHub { get; set; } = string.Empty;
    [MaxLength(200)] public string CvName { get; set; } = string.Empty;
    public string ClaimsJson { get; set; } = "[]";
    public long StartedAt { get; set; }
    [MaxLength(20)] public string Stage { get; set; } = "queued";
    public int Percent { get; set; }
    public string LogJson { get; set; } = "[]";
    [MaxLength(20)] public string? Error { get; set; }
    public long? ResetAt { get; set; }
}

/// <summary>
/// Başvurunun mülakat daveti. Mobilin de gördüğü InterviewInvite kaydına bağlıdır;
/// aday saati hangi uygulamadan seçerse seçsin iki tarafta da görünür.
/// </summary>
public class WebInterview
{
    [Key] public Guid ApplicationId { get; set; }
    public Guid? InviteId { get; set; }
    public List<long> Slots { get; set; } = new();
    [MaxLength(1000)] public string Note { get; set; } = string.Empty;
    public bool Declined { get; set; }
    /// <summary>Şirkete bildirilmiş kesin saat.</summary>
    public long? Confirmed { get; set; }
}

/// <summary>Şirketin aday hakkındaki iç notu; aday görmez.</summary>
public class WebNote
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CompanyId { get; set; }
    public Guid CandidateId { get; set; }
    [MaxLength(2000)] public string Text { get; set; } = string.Empty;
    public long At { get; set; }
}

public class WebMessage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ApplicationId { get; set; }
    public bool FromCompany { get; set; }
    [MaxLength(4000)] public string Text { get; set; } = string.Empty;
    public long At { get; set; }
    public bool Read { get; set; }
}

public class WebNotice
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    [MaxLength(20)] public string Kind { get; set; } = string.Empty;
    public Guid? CandidateId { get; set; }
    public Guid? JobId { get; set; }
    [MaxLength(20)] public string? Stage { get; set; }
    public long? Slot { get; set; }
    public long At { get; set; }
    public bool Read { get; set; }
}
