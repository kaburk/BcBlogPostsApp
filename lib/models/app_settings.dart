class AppSettings {
  const AppSettings({
    required this.baseUrl,
    this.selectedBlogContentId,
  });

  final String baseUrl;
  final int? selectedBlogContentId;

  AppSettings copyWith({
    String? baseUrl,
    int? selectedBlogContentId,
    bool clearSelectedBlogContentId = false,
  }) {
    return AppSettings(
      baseUrl: baseUrl ?? this.baseUrl,
      selectedBlogContentId: clearSelectedBlogContentId
          ? null
          : (selectedBlogContentId ?? this.selectedBlogContentId),
    );
  }
}
