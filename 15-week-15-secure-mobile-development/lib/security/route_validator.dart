/// Validator allowlist untuk mencegah open-redirect dan deep link berbahaya dari push payload.
class RouteValidator {
  static final RegExp _announcementPattern = RegExp(r'^/pengumuman/\d+$');
  static const Set<String> _staticAllowedRoutes = {'/', '/notes', '/login'};

  /// Mengembalikan route aman jika lolos allowlist; fallback ke '/' bila mencurigakan.
  static String sanitizeRoute(Map<String, dynamic> payload) {
    final raw = payload['route'];
    if (raw is! String || raw.trim().isEmpty) {
      return '/';
    }
    final trimmed = raw.trim();

    // Tolak skema eksternal (http:, https:, javascript:, intent:) dan path traversal
    if (trimmed.contains('://') ||
        trimmed.contains(':') ||
        trimmed.contains('..') ||
        trimmed.contains('\\')) {
      return '/';
    }

    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    if (_staticAllowedRoutes.contains(normalized) ||
        _announcementPattern.hasMatch(normalized)) {
      return normalized;
    }

    return '/';
  }
}

