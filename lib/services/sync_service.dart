class SyncService {
  bool _isOnline = false;
  DateTime? _lastSyncAt;

  bool get isOnline => _isOnline;
  DateTime? get lastSyncAt => _lastSyncAt;

  void setOnlineStatus(bool online) {
    _isOnline = online;
  }

  Future<void> syncWhenOnline() async {
    if (!_isOnline) return;

    // Future: upload local changes and download cloud backup updates.
    _lastSyncAt = DateTime.now();
  }

  void resetSyncState() {
    _isOnline = false;
    _lastSyncAt = null;
  }
}
