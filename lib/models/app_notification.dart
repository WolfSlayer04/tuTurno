enum NotificationType { turn, promotion, system }

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime time;
  final NotificationType type;
  final bool isRead;
  final String icon;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.type,
    required this.isRead,
    required this.icon,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      time: time,
      type: type,
      isRead: isRead ?? this.isRead,
      icon: icon,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'time': time.toIso8601String(),
        'type': type.name,
        'isRead': isRead,
        'icon': icon,
      };

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) =>
      AppNotification(
        id: id,
        title: map['title'] as String? ?? '',
        body: map['body'] as String? ?? '',
        time: DateTime.tryParse('${map['time']}') ?? DateTime.now(),
        type: NotificationType.values.firstWhere(
          (t) => t.name == map['type'],
          orElse: () => NotificationType.system,
        ),
        isRead: map['isRead'] as bool? ?? false,
        icon: map['icon'] as String? ?? 'notifications',
      );
}
