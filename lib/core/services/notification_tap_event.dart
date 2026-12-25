/// A notification tap persisted by Android until Flutter acknowledges it.
class NotificationTapEvent {
  const NotificationTapEvent({required this.id, required this.payload});

  final String id;
  final String payload;
}
