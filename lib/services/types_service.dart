/// Layanan tipe jadwal (kategori): CRUD dan toggle aktif.
library;

import '../models/inputs.dart';
import '../models/schedule_type.dart';
import 'api_client.dart';

class TypesService {
  TypesService(this._api);

  final ApiClient _api;

  Future<List<ScheduleType>> fetchAll() async {
    final data = await _api.get('/v1/types');
    return ((data as Map)['types'] as List)
        .map((e) => ScheduleType.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ScheduleType> create(TypeInput input) async {
    final data = await _api.post('/v1/types', body: input.toJson());
    return ScheduleType.fromJson((data as Map)['type'] as Map<String, dynamic>);
  }

  Future<ScheduleType> fetch(String id) async {
    final data = await _api.get('/v1/types/$id');
    return ScheduleType.fromJson((data as Map)['type'] as Map<String, dynamic>);
  }

  Future<ScheduleType> update(String id, TypeUpdate update) async {
    final data = await _api.patch('/v1/types/$id', body: update.toJson());
    return ScheduleType.fromJson((data as Map)['type'] as Map<String, dynamic>);
  }

  Future<void> remove(String id) => _api.delete('/v1/types/$id');

  Future<ScheduleType> setActive(String id, bool active) async {
    final data = await _api.patch(
      '/v1/types/$id/active',
      body: {'active': active},
    );
    return ScheduleType.fromJson((data as Map)['type'] as Map<String, dynamic>);
  }
}
