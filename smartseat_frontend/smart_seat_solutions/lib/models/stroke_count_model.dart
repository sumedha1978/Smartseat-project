class StrokeComponent {
  final int userId;
  final String component;
  final int strokes;

  StrokeComponent({
    required this.userId,
    required this.component,
    required this.strokes,
  });

  factory StrokeComponent.fromJson(Map<String, dynamic> json) {
    return StrokeComponent(
      userId: json['userId'],
      component: json['component'],
      strokes: json['strokes'],
    );
  }
}
