/// Session-owned route/action intent carried by native notification PendingIntents.
class SessionNotificationPayload {
  const SessionNotificationPayload({
    required this.type,
    required this.sessionId,
    this.action,
  });

  final String type;
  final String sessionId;
  final String? action;

  static const supportedTypes = <String>{
    'spend_session',
    'chess_session',
    'skill_session',
  };

  static const supportedActions = <String>{'open', 'pause', 'resume', 'finish'};

  static SessionNotificationPayload? tryParse(String payload) {
    final separator = payload.indexOf('|');
    if (separator <= 0 || separator == payload.length - 1) return null;
    final type = payload.substring(0, separator);
    if (!supportedTypes.contains(type)) return null;

    var sessionPart = payload.substring(separator + 1);
    String? action;
    const marker = '|!action=';
    final actionSeparator = sessionPart.lastIndexOf(marker);
    if (actionSeparator >= 0) {
      final rawAction = sessionPart.substring(actionSeparator + marker.length);
      if (!supportedActions.contains(rawAction)) return null;
      action = rawAction;
      sessionPart = sessionPart.substring(0, actionSeparator);
      try {
        // Action payloads URI-encode IDs so the reserved suffix cannot collide
        // with a legitimate session ID containing delimiter characters.
        sessionPart = Uri.decodeComponent(sessionPart);
      } on FormatException {
        return null;
      } on ArgumentError {
        // Uri.decodeComponent can also report malformed percent escapes as an
        // ArgumentError (for example, a truncated `%` sequence).
        return null;
      }
    }

    final sessionId = sessionPart.trim();
    if (sessionId.isEmpty) return null;
    return SessionNotificationPayload(
      type: type,
      sessionId: sessionId,
      action: action,
    );
  }
}
