class WidgetItem {
  final String text;
  final String imageUrl;

  WidgetItem({required this.text, required this.imageUrl});

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'imageUrl': imageUrl,
    };
  }

  factory WidgetItem.fromJson(Map<String, dynamic> json) {
    return WidgetItem(
      text: json['text'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
    );
  }
}
