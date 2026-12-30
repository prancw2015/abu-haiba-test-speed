enum ExperienceRating {
  excellent,
  good,
  fair,
  poor;

  static ExperienceRating fromName(String? value) {
    return ExperienceRating.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ExperienceRating.good,
    );
  }
}

class ExperienceScore {
  const ExperienceScore({
    required this.gamingScore,
    required this.gamingRating,
    required this.videoCallScore,
    required this.videoCallRating,
    required this.streamingScore,
    required this.streamingRating,
    required this.max4kStreams,
    required this.max1080pStreams,
    required this.overallScore,
  });

  final int gamingScore;
  final ExperienceRating gamingRating;
  final int videoCallScore;
  final ExperienceRating videoCallRating;
  final int streamingScore;
  final ExperienceRating streamingRating;
  final int max4kStreams;
  final int max1080pStreams;
  final int overallScore;

  Map<String, dynamic> toJson() {
    return {
      'gamingScore': gamingScore,
      'gamingRating': gamingRating.name,
      'videoCallScore': videoCallScore,
      'videoCallRating': videoCallRating.name,
      'streamingScore': streamingScore,
      'streamingRating': streamingRating.name,
      'max4kStreams': max4kStreams,
      'max1080pStreams': max1080pStreams,
      'overallScore': overallScore,
    };
  }

  factory ExperienceScore.fromJson(Map<String, dynamic> json) {
    return ExperienceScore(
      gamingScore: (json['gamingScore'] as num?)?.toInt() ?? 0,
      gamingRating:
          ExperienceRating.fromName(json['gamingRating'] as String?),
      videoCallScore: (json['videoCallScore'] as num?)?.toInt() ?? 0,
      videoCallRating:
          ExperienceRating.fromName(json['videoCallRating'] as String?),
      streamingScore: (json['streamingScore'] as num?)?.toInt() ?? 0,
      streamingRating:
          ExperienceRating.fromName(json['streamingRating'] as String?),
      max4kStreams: (json['max4kStreams'] as num?)?.toInt() ?? 0,
      max1080pStreams: (json['max1080pStreams'] as num?)?.toInt() ?? 0,
      overallScore: (json['overallScore'] as num?)?.toInt() ?? 0,
    );
  }
}
