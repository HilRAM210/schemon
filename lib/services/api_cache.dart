/// Cache respons GET untuk mode offline. Implementasi utama memakai SQLite
/// lewat [DbService]; test memakai versi in-memory.
library;

abstract class ApiCache {
  Future<String?> read(String key);
  Future<void> write(String key, String payload);
  Future<void> clear();
}
