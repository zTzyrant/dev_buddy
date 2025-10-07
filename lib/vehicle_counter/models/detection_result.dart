import 'dart:ui' show Rect;
import 'package:flutter/material.dart' show Offset;

class VehicleDetection {
  final String className;
  final double confidence;
  final Rect boundingBox;
  final DateTime timestamp;

  VehicleDetection({
    required this.className,
    required this.confidence,
    required this.boundingBox,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'className': className,
      'confidence': confidence,
      'boundingBox': {
        'left': boundingBox.left,
        'top': boundingBox.top,
        'right': boundingBox.right,
        'bottom': boundingBox.bottom,
      },
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory VehicleDetection.fromJson(Map<String, dynamic> json) {
    return VehicleDetection(
      className: json['className'],
      confidence: json['confidence'].toDouble(),
      boundingBox: Rect.fromLTRB(
        json['boundingBox']['left'].toDouble(),
        json['boundingBox']['top'].toDouble(),
        json['boundingBox']['right'].toDouble(),
        json['boundingBox']['bottom'].toDouble(),
      ),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class DetectionSession {
  final String id;
  final DetectionSource source;
  final DateTime startTime;
  final DateTime? endTime;
  final List<VehicleDetection> detections;
  final String? videoPath;
  final DetectionSettings settings;

  DetectionSession({
    required this.id,
    required this.source,
    required this.startTime,
    this.endTime,
    required this.detections,
    this.videoPath,
    required this.settings,
  });

  Duration get duration => endTime?.difference(startTime) ?? DateTime.now().difference(startTime);

  int get totalCars => detections.where((d) => d.className == 'car').length;
  int get totalMotorcycles => detections.where((d) => d.className == 'motorcycle').length;
  int get totalVehicles => detections.length;

  double get averageConfidence {
    if (detections.isEmpty) return 0.0;
    return detections.map((d) => d.confidence).reduce((a, b) => a + b) / detections.length;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'source': source.name,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'detections': detections.map((d) => d.toJson()).toList(),
      'videoPath': videoPath,
      'settings': settings.toJson(),
    };
  }

  factory DetectionSession.fromJson(Map<String, dynamic> json) {
    return DetectionSession(
      id: json['id'],
      source: DetectionSource.values.firstWhere((e) => e.name == json['source']),
      startTime: DateTime.parse(json['startTime']),
      endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
      detections: (json['detections'] as List).map((d) => VehicleDetection.fromJson(d)).toList(),
      videoPath: json['videoPath'],
      settings: DetectionSettings.fromJson(json['settings']),
    );
  }
}

enum DetectionSource {
  camera,
  videoFile,
}

class DetectionSettings {
  final double confidenceThreshold;
  final double minObjectSize;
  final DetectionQuality quality;
  final int frameRate;

  const DetectionSettings({
    this.confidenceThreshold = 0.05, // Ultra low threshold for maximum detection
    this.minObjectSize = 0.01, // Very low to detect small objects
    this.quality = DetectionQuality.medium,
    this.frameRate = 8, // Even slower for stability
  });

  Map<String, dynamic> toJson() {
    return {
      'confidenceThreshold': confidenceThreshold,
      'minObjectSize': minObjectSize,
      'quality': quality.name,
      'frameRate': frameRate,
    };
  }

  factory DetectionSettings.fromJson(Map<String, dynamic> json) {
    return DetectionSettings(
      confidenceThreshold: json['confidenceThreshold'].toDouble(),
      minObjectSize: json['minObjectSize'].toDouble(),
      quality: DetectionQuality.values.firstWhere((e) => e.name == json['quality']),
      frameRate: json['frameRate'],
    );
  }

  DetectionSettings copyWith({
    double? confidenceThreshold,
    double? minObjectSize,
    DetectionQuality? quality,
    int? frameRate,
  }) {
    return DetectionSettings(
      confidenceThreshold: confidenceThreshold ?? this.confidenceThreshold,
      minObjectSize: minObjectSize ?? this.minObjectSize,
      quality: quality ?? this.quality,
      frameRate: frameRate ?? this.frameRate,
    );
  }
}

enum DetectionQuality {
  low,
  medium,
  high,
}

class RegionOfInterest {
  final Rect rect;
  final bool isEnabled;

  const RegionOfInterest({
    required this.rect,
    this.isEnabled = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'rect': {
        'left': rect.left,
        'top': rect.top,
        'right': rect.right,
        'bottom': rect.bottom,
      },
      'isEnabled': isEnabled,
    };
  }

  factory RegionOfInterest.fromJson(Map<String, dynamic> json) {
    return RegionOfInterest(
      rect: Rect.fromLTRB(
        json['rect']['left'].toDouble(),
        json['rect']['top'].toDouble(),
        json['rect']['right'].toDouble(),
        json['rect']['bottom'].toDouble(),
      ),
      isEnabled: json['isEnabled'],
    );
  }
}