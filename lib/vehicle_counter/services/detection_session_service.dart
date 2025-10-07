import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/detection_result.dart';

class DetectionSessionService {
  static DetectionSessionService? _instance;
  static DetectionSessionService get instance => _instance ??= DetectionSessionService._();

  DetectionSessionService._();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'vehicle_detection.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE detection_sessions (
        id TEXT PRIMARY KEY,
        source TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT,
        video_path TEXT,
        settings TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE vehicle_detections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        class_name TEXT NOT NULL,
        confidence REAL NOT NULL,
        bounding_box TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (session_id) REFERENCES detection_sessions (id) ON DELETE CASCADE
      )
    ''');

    // Create indexes for better performance
    await db.execute('CREATE INDEX idx_session_detections ON vehicle_detections(session_id)');
    await db.execute('CREATE INDEX idx_session_start_time ON detection_sessions(start_time)');
  }

  Future<String> createSession({
    required DetectionSource source,
    required DetectionSettings settings,
    String? videoPath,
  }) async {
    final db = await database;
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();

    await db.insert(
      'detection_sessions',
      {
        'id': sessionId,
        'source': source.name,
        'start_time': DateTime.now().toIso8601String(),
        'end_time': null,
        'video_path': videoPath,
        'settings': jsonEncode(settings.toJson()),
        'created_at': DateTime.now().toIso8601String(),
      },
    );

    return sessionId;
  }

  Future<void> updateSessionEnd({
    required String sessionId,
    required DateTime endTime,
  }) async {
    final db = await database;
    await db.update(
      'detection_sessions',
      {'end_time': endTime.toIso8601String()},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> addDetections({
    required String sessionId,
    required List<VehicleDetection> detections,
  }) async {
    if (detections.isEmpty) return;

    final db = await database;
    final batch = db.batch();

    for (final detection in detections) {
      batch.insert(
        'vehicle_detections',
        {
          'session_id': sessionId,
          'class_name': detection.className,
          'confidence': detection.confidence,
          'bounding_box': jsonEncode({
            'left': detection.boundingBox.left,
            'top': detection.boundingBox.top,
            'right': detection.boundingBox.right,
            'bottom': detection.boundingBox.bottom,
          }),
          'timestamp': detection.timestamp.toIso8601String(),
        },
      );
    }

    await batch.commit();
  }

  Future<DetectionSession?> getSession(String sessionId) async {
    final db = await database;
    final sessionMaps = await db.query(
      'detection_sessions',
      where: 'id = ?',
      whereArgs: [sessionId],
    );

    if (sessionMaps.isEmpty) return null;

    final sessionMap = sessionMaps.first;
    final detections = await getDetectionsForSession(sessionId);

    return DetectionSession(
      id: sessionMap['id'] as String,
      source: DetectionSource.values.firstWhere(
        (e) => e.name == sessionMap['source'],
      ),
      startTime: DateTime.parse(sessionMap['start_time'] as String),
      endTime: sessionMap['end_time'] != null
          ? DateTime.parse(sessionMap['end_time'] as String)
          : null,
      detections: detections,
      videoPath: sessionMap['video_path'] as String?,
      settings: DetectionSettings.fromJson(
        jsonDecode(sessionMap['settings'] as String),
      ),
    );
  }

  Future<List<VehicleDetection>> getDetectionsForSession(String sessionId) async {
    final db = await database;
    final detectionMaps = await db.query(
      'vehicle_detections',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );

    return detectionMaps.map((map) {
      final bbox = jsonDecode(map['bounding_box'] as String);
      return VehicleDetection(
        className: map['class_name'] as String,
        confidence: map['confidence'] as double,
        boundingBox: Rect.fromLTRB(
          bbox['left'].toDouble(),
          bbox['top'].toDouble(),
          bbox['right'].toDouble(),
          bbox['bottom'].toDouble(),
        ),
        timestamp: DateTime.parse(map['timestamp'] as String),
      );
    }).toList();
  }

  Future<List<DetectionSession>> getAllSessions({
    int? limit,
    int? offset,
    DetectionSource? sourceFilter,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await database;

    String whereClause = '1=1';
    List<String> whereArgs = [];

    if (sourceFilter != null) {
      whereClause += ' AND source = ?';
      whereArgs.add(sourceFilter.name);
    }

    if (startDate != null) {
      whereClause += ' AND start_time >= ?';
      whereArgs.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      whereClause += ' AND start_time <= ?';
      whereArgs.add(endDate.toIso8601String());
    }

    final sessionMaps = await db.query(
      'detection_sessions',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'start_time DESC',
      limit: limit,
      offset: offset,
    );

    final sessions = <DetectionSession>[];
    for (final sessionMap in sessionMaps) {
      final sessionId = sessionMap['id'] as String;
      final detections = await getDetectionsForSession(sessionId);

      sessions.add(DetectionSession(
        id: sessionId,
        source: DetectionSource.values.firstWhere(
          (e) => e.name == sessionMap['source'],
        ),
        startTime: DateTime.parse(sessionMap['start_time'] as String),
        endTime: sessionMap['end_time'] != null
            ? DateTime.parse(sessionMap['end_time'] as String)
            : null,
        detections: detections,
        videoPath: sessionMap['video_path'] as String?,
        settings: DetectionSettings.fromJson(
          jsonDecode(sessionMap['settings'] as String),
        ),
      ));
    }

    return sessions;
  }

  Future<Map<String, dynamic>> getStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await database;

    String whereClause = '1=1';
    List<String> whereArgs = [];

    if (startDate != null) {
      whereClause += ' AND ds.start_time >= ?';
      whereArgs.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      whereClause += ' AND ds.start_time <= ?';
      whereArgs.add(endDate.toIso8601String());
    }

    final result = await db.rawQuery('''
      SELECT
        COUNT(*) as total_sessions,
        SUM(CASE WHEN ds.end_time IS NOT NULL THEN 1 ELSE 0 END) as completed_sessions,
        COUNT(vd.id) as total_detections,
        SUM(CASE WHEN vd.class_name = 'car' THEN 1 ELSE 0 END) as total_cars,
        SUM(CASE WHEN vd.class_name = 'motorcycle' THEN 1 ELSE 0 END) as total_motorcycles,
        SUM(CASE WHEN vd.class_name = 'bus' THEN 1 ELSE 0 END) as total_buses,
        SUM(CASE WHEN vd.class_name = 'truck' THEN 1 ELSE 0 END) as total_trucks,
        AVG(vd.confidence) as avg_confidence
      FROM detection_sessions ds
      LEFT JOIN vehicle_detections vd ON ds.id = vd.session_id
      WHERE $whereClause
    ''', whereArgs);

    final stats = result.first;
    return {
      'totalSessions': stats['total_sessions'] ?? 0,
      'completedSessions': stats['completed_sessions'] ?? 0,
      'totalDetections': stats['total_detections'] ?? 0,
      'totalCars': stats['total_cars'] ?? 0,
      'totalMotorcycles': stats['total_motorcycles'] ?? 0,
      'totalBuses': stats['total_buses'] ?? 0,
      'totalTrucks': stats['total_trucks'] ?? 0,
      'avgConfidence': stats['avg_confidence'] ?? 0.0,
    };
  }

  Future<void> deleteSession(String sessionId) async {
    final db = await database;
    await db.delete(
      'detection_sessions',
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> deleteAllSessions() async {
    final db = await database;
    await db.delete('vehicle_detections');
    await db.delete('detection_sessions');
  }

  Future<void> exportToCSV(String filePath) async {
    final sessions = await getAllSessions();
    final csvData = <List<String>>[];

    // Header
    csvData.add([
      'Session ID',
      'Source',
      'Start Time',
      'End Time',
      'Duration (minutes)',
      'Total Vehicles',
      'Cars',
      'Motorcycles',
      'Buses',
      'Trucks',
      'Average Confidence',
    ]);

    // Data rows
    for (final session in sessions) {
      csvData.add([
        session.id,
        session.source.name,
        session.startTime.toIso8601String(),
        session.endTime?.toIso8601String() ?? '',
        (session.duration.inMinutes).toString(),
        session.totalVehicles.toString(),
        session.totalCars.toString(),
        session.totalMotorcycles.toString(),
        session.detections.where((d) => d.className == 'bus').length.toString(),
        session.detections.where((d) => d.className == 'truck').length.toString(),
        session.averageConfidence.toStringAsFixed(3),
      ]);
    }

    final file = File(filePath);
    final csvContent = csvData.map((row) => row.join(',')).join('\n');
    await file.writeAsString(csvContent);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}