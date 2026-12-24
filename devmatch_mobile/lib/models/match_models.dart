enum VerificationState {
  verified,
  partial,
  noEvidence,
  unverifiable,
}

class TruthClaimItem {
  final String claim;
  final String cvQuote;
  final VerificationState state;
  final String? filePath;
  final String explanation;

  const TruthClaimItem({
    required this.claim,
    required this.cvQuote,
    required this.state,
    this.filePath,
    required this.explanation,
  });
}

class MatchProfileItem {
  final String id;
  final String name;
  final String role;
  final String location;
  final int langScore;
  final int archScore;
  final int actScore;
  final int matchedCriteria;
  final int totalCriteria;
  final List<String> topStack;
  final String summary;
  final List<TruthClaimItem> claims;
  bool shortlisted;

  MatchProfileItem({
    required this.id,
    required this.name,
    required this.role,
    required this.location,
    required this.langScore,
    required this.archScore,
    required this.actScore,
    required this.matchedCriteria,
    required this.totalCriteria,
    required this.topStack,
    required this.summary,
    required this.claims,
    this.shortlisted = false,
  });

  int get totalScore =>
      (langScore * 0.45 + archScore * 0.30 + actScore * 0.25).round();
}

class InterviewInvite {
  final String id;
  final String? developerId;
  final String companyName;
  final String candidateName;
  final String roleTitle;
  final List<String> availableSlots;
  String? selectedSlot; // null: Geliştirici seçimi bekliyor

  InterviewInvite({
    required this.id,
    this.developerId,
    required this.companyName,
    required this.candidateName,
    required this.roleTitle,
    required this.availableSlots,
    this.selectedSlot,
  });
}