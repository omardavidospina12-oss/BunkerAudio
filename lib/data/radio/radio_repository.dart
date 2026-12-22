import 'dart:async';

import 'package:sqflite/sqflite.dart';

import 'radio_station.dart';

/// Emisoras favoritas y escuchadas hace poco (tabla radio_stations).
class RadioRepository {
  RadioRepository(this._db);

  final Database _db;
  final _favorites = <String>{};
  final _changes = StreamController<int>.broadcast();
  int _revision = 0;

  Stream<int> get changes => _changes.stream;
  int get revision => _revision;

  Future<void> load() async {
    final rows = await _db.query('radio_stations', columns: ['uuid'], where: 'favorite = 1');
    _favorites
      ..clear()
      ..addAll(rows.map((r) => r['uuid'] as String));
    _changes.add(++_revision);
  }

  bool isFavorite(String uuid) => _favorites.contains(uuid);

  Future<void> _save(RadioStation s) =>
      _db.insert('radio_stations', s.toRow(), conflictAlgorithm: ConflictAlgorithm.ignore).then((_) =>
          _db.update('radio_stations', s.toRow(), where: 'uuid = ?', whereArgs: [s.uuid]));

  Future<bool> toggleFavorite(RadioStation s) async {
    await _save(s);
    final fav = !isFavorite(s.uuid);
    await _db.update(
      'radio_stations',
      {'favorite': fav ? 1 : 0, 'favorite_at': fav ? DateTime.now().millisecondsSinceEpoch : null},
      where: 'uuid = ?',
      whereArgs: [s.uuid],
    );
    fav ? _favorites.add(s.uuid) : _favorites.remove(s.uuid);
    _changes.add(++_revision);
    return fav;
  }

  Future<void> markPlayed(RadioStation s) async {
    await _save(s);
    await _db.update('radio_stations', {'last_played_at': DateTime.now().millisecondsSinceEpoch},
        where: 'uuid = ?', whereArgs: [s.uuid]);
    _changes.add(++_revision);
  }

  Future<List<RadioStation>> favorites() async => [
        for (final r in await _db.query('radio_stations', where: 'favorite = 1', orderBy: 'favorite_at DESC'))
          RadioStation.fromRow(r),
      ];

  Future<List<RadioStation>> recent({int limit = 10}) async => [
        for (final r in await _db.query('radio_stations',
            where: 'last_played_at IS NOT NULL', orderBy: 'last_played_at DESC', limit: limit))
          RadioStation.fromRow(r),
      ];
}
