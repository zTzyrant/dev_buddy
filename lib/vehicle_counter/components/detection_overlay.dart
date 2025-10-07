import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../models/detection_result.dart';

class DetectionOverlay extends StatelessWidget {
  final List<VehicleDetection> detections;
  final Size previewSize;

  const DetectionOverlay({
    Key? key,
    required this.detections,
    required this.previewSize,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: DetectionOverlayPainter(
        detections: detections,
        previewSize: previewSize,
      ),
      child: Container(),
    );
  }
}

class DetectionOverlayPainter extends CustomPainter {
  final List<VehicleDetection> detections;
  final Size previewSize;

  DetectionOverlayPainter({
    required this.detections,
    required this.previewSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (detections.isEmpty) return;

    // Calculate scale factor to map preview size to screen size
    final scaleX = size.width / previewSize.height;
    final scaleY = size.height / previewSize.width;

    final detectionPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final labelPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (final detection in detections) {
      // Map bounding box coordinates
      final mappedRect = Rect.fromLTRB(
        detection.boundingBox.left * scaleX,
        detection.boundingBox.top * scaleY,
        detection.boundingBox.right * scaleX,
        detection.boundingBox.bottom * scaleY,
      );

      // Set color based on vehicle type
      detectionPaint.color = _getVehicleColor(detection.className);

      // Draw bounding box
      canvas.drawRect(mappedRect, detectionPaint);

      // Draw label background
      final label = _getVehicleLabel(detection);
      final labelSize = _calculateLabelSize(label);
      final labelRect = Rect.fromLTRB(
        mappedRect.left,
        mappedRect.top - labelSize.height - 4,
        mappedRect.left + labelSize.width + 8,
        mappedRect.top,
      );

      final labelBackgroundPaint = Paint()
        ..color = _getVehicleColor(detection.className)
        ..style = PaintingStyle.fill;

      canvas.drawRRect(
        RRect.fromRectAndRadius(labelRect, const Radius.circular(4)),
        labelBackgroundPaint,
      );

      // Draw label text
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          labelRect.left + 4,
          labelRect.top + 2,
        ),
      );

      // Draw confidence indicator
      _drawConfidenceIndicator(canvas, mappedRect, detection.confidence);
    }
  }

  Color _getVehicleColor(String className) {
    switch (className.toLowerCase()) {
      case 'car':
        return Colors.blue;
      case 'motorcycle':
        return Colors.green;
      case 'bus':
        return Colors.orange;
      case 'truck':
        return Colors.red;
      default:
        return Colors.purple;
    }
  }

  String _getVehicleLabel(VehicleDetection detection) {
    final confidence = (detection.confidence * 100).toStringAsFixed(0);
    return '${detection.className.toUpperCase()} $confidence%';
  }

  Size _calculateLabelSize(String text) {
    // This is a simplified calculation
    // In a real app, you might want to use TextPainter to get exact dimensions
    final approximateWidth = text.length * 7.0;
    return Size(approximateWidth, 16);
  }

  void _drawConfidenceIndicator(Canvas canvas, Rect boundingBox, double confidence) {
    // Draw a small confidence indicator at the bottom-right corner of the bounding box
    final indicatorSize = 8.0;
    final indicatorOffset = 4.0;

    final indicatorRect = Rect.fromLTRB(
      boundingBox.right - indicatorSize - indicatorOffset,
      boundingBox.bottom - indicatorSize - indicatorOffset,
      boundingBox.right - indicatorOffset,
      boundingBox.bottom - indicatorOffset,
    );

    final indicatorPaint = Paint()
      ..color = confidence > 0.7 ? Colors.green : confidence > 0.5 ? Colors.orange : Colors.red
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(
        indicatorRect.center.dx,
        indicatorRect.center.dy,
      ),
      indicatorSize / 2,
      indicatorPaint,
    );
  }

  @override
  bool shouldRepaint(covariant DetectionOverlayPainter oldDelegate) {
    return oldDelegate.detections != detections || oldDelegate.previewSize != previewSize;
  }
}

class DetectionStatsPanel extends StatelessWidget {
  final List<VehicleDetection> detections;
  final DateTime? startTime;
  final bool isDetecting;

  const DetectionStatsPanel({
    Key? key,
    required this.detections,
    this.startTime,
    required this.isDetecting,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final totalCars = detections.where((d) => d.className == 'car').length;
    final totalMotorcycles = detections.where((d) => d.className == 'motorcycle').length;
    final totalBuses = detections.where((d) => d.className == 'bus').length;
    final totalTrucks = detections.where((d) => d.className == 'truck').length;
    final totalVehicles = detections.length;

    final duration = startTime != null ? DateTime.now().difference(startTime!) : Duration.zero;
    final durationText = _formatDuration(duration);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDetecting ? Colors.red : Colors.green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  isDetecting ? Icons.circle : Icons.check,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDetecting ? 'Detecting...' : 'Detection Stopped',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Duration: $durationText',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (totalVehicles > 0) ...[
            const SizedBox(height: 16),
            const Divider(color: Colors.white30),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Cars', totalCars, Colors.blue),
                _buildStatItem('Motorcycles', totalMotorcycles, Colors.green),
                _buildStatItem('Buses', totalBuses, Colors.orange),
                _buildStatItem('Trucks', totalTrucks, Colors.red),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Total: $totalVehicles vehicles',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }
}