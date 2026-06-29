class TimeUtil {
  static String formatTimeAgo(String isoString) {
    try {
      final DateTime date = DateTime.parse(isoString);
      final Duration diff = DateTime.now().difference(date);

      if (diff.inSeconds < 60) {
        return 'now';
      } else if (diff.inMinutes < 60) {
        return '${diff.inMinutes}m';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h';
      } else if (diff.inDays < 7) {
        return '${diff.inDays}d';
      } else {

        return '${date.day}/${date.month}/${date.year % 100}';
      }
    } catch (e) {
      return '';
    }
  }

  static String formatViews(int views) {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)}M';
    } else if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(1)}K';
    } else {
      return views.toString();
    }
  }
}
