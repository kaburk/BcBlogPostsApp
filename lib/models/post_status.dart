enum PostStatus {
  draft('下書き'),
  published('公開'),
  scheduled('予約');

  const PostStatus(this.label);

  final String label;
}
