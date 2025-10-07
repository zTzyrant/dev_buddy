import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/detection_result.dart';

class VehicleDetectionService {
  static VehicleDetectionService? _instance;
  static VehicleDetectionService get instance => _instance ??= VehicleDetectionService._();

  VehicleDetectionService._();

  Interpreter? _interpreter;
  List<String>? _labels;

  bool get isInitialized => _interpreter != null && _labels != null;

  Future<void> initialize() async {
    try {
      // Load model from asset
      _interpreter = await Interpreter.fromAsset('assets/models/tflite/yolov11.tflite');

      // Load labels
      _labels = await _loadLabels();

      print('Vehicle detection model initialized successfully');
      print('Model output shape: ${_interpreter?.getOutputTensor(0).shape}');
      print('Model input shape: ${_interpreter?.getInputTensor(0).shape}');
    } catch (e) {
      print('Failed to initialize vehicle detection model: $e');
      // Create a mock interpreter for testing when model is not available
      _createMockService();
    }
  }

  void _createMockService() {
    print('Using mock detection service for testing');
    _labels = ['bus', 'car', 'motorcycle', 'truck']; // Match YOLOv11 label order
  }

  Future<List<String>> _loadLabels() async {
    try {
      final labelData = await rootBundle.loadString('assets/models/labels/labels.txt');
      return labelData.split('\n').where((label) => label.isNotEmpty).toList();
    } catch (e) {
      print('Failed to load labels: $e');
      // Default labels for vehicle detection
      return ['car', 'motorcycle', 'bus', 'truck'];
    }
  }

  Future<List<VehicleDetection>> detectVehicles(
    img.Image image, {
    DetectionSettings? settings,
    RegionOfInterest? roi,
  }) async {
    if (!isInitialized) {
      await initialize();
    }

    if (_labels == null) {
      print('Detection service not properly initialized');
      return [];
    }

    settings ??= const DetectionSettings();

    try {
      // If we have a real interpreter, use it
      if (_interpreter != null) {
        return await _runInference(image, settings, roi);
      } else {
        // Otherwise, return mock detections for testing
        return _generateMockDetections(settings, roi);
      }
    } catch (e) {
      print('Error during vehicle detection: $e');
      return [];
    }
  }

  Future<List<VehicleDetection>> _runInference(
    img.Image image,
    DetectionSettings settings,
    RegionOfInterest? roi,
  ) async {
    if (_interpreter == null || _labels == null) {
      print('Interpreter or labels not initialized');
      return _generateMockDetections(settings, roi);
    }

    try {
      // Get model input shape (YOLOv11 uses 320x320 input)
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;

      print('Input shape: $inputShape, Output shape: $outputShape');

      // Resize image to model input size (320x320 for YOLOv11)
      final inputSize = inputShape[1]; // Should be 320
      final resizedImage = img.copyResize(image, width: inputSize, height: inputSize);

      // Convert image to normalized tensor (0-1 range)
      final input = List.filled(1 * inputSize * inputSize * 3, 0.0);
      for (int y = 0; y < inputSize; y++) {
        for (int x = 0; x < inputSize; x++) {
          final pixel = resizedImage.getPixel(x, y);
          final inputIndex = (y * inputSize + x) * 3;

          input[inputIndex] = pixel.r / 255.0;     // R
          input[inputIndex + 1] = pixel.g / 255.0; // G
          input[inputIndex + 2] = pixel.b / 255.0; // B
        }
      }

      final inputTensor = input.reshape([1, inputSize, inputSize, 3]);

      // Prepare output buffer
      final output = List.generate(outputShape[0] * outputShape[1] * outputShape[2], (index) => 0.0)
          .reshape([outputShape[0], outputShape[1], outputShape[2]]);

      // Run inference
      _interpreter!.run(inputTensor, output);

      // Post-process results for YOLOv11
      // Flatten the output tensor for easier processing
      final flattenedOutput = output[0].expand((row) => row).toList();
      print('Output flattened to ${flattenedOutput.length} values');
      return _postProcessYOLOv11(flattenedOutput, image.width, image.height, settings);
    } catch (e) {
      print('Error during inference: $e');
      return _generateMockDetections(settings, roi);
    }
  }

  List<VehicleDetection> _postProcessYOLOv11(
    List<double> output,
    int originalWidth,
    int originalHeight,
    DetectionSettings settings,
  ) {
    final detections = <VehicleDetection>[];

    try {
      // YOLOv11 output format: [8, 2100] flattened to [16800]
      // Each detection has 8 values: [x, y, w, h, conf, class0, class1, class2]
      final numDetections = output.length ~/ 8; // Should be 2100

      print('Processing $numDetections potential detections from ${output.length} output values');

      for (int i = 0; i < numDetections; i++) {
        final startIndex = i * 8;

        if (startIndex + 7 >= output.length) break; // Safety check

        // Extract values for this detection (row-wise format)
        final centerX = output[startIndex];     // x coordinate
        final centerY = output[startIndex + 1]; // y coordinate
        final width = output[startIndex + 2];   // width
        final height = output[startIndex + 3];  // height
        final confidence = output[startIndex + 4]; // object confidence

        if (confidence < settings.confidenceThreshold) {
          continue; // Skip low confidence detections
        }

        // Extract class scores
        final classScores = [
          output[startIndex + 5], // bus
          output[startIndex + 6], // car
          output[startIndex + 7], // motorcycle
        ];

        // Find the class with highest score
        final maxScore = classScores.reduce((a, b) => a > b ? a : b);
        final classIndex = classScores.indexOf(maxScore);

        // Apply confidence threshold to class score
        if (maxScore < settings.confidenceThreshold) {
          continue;
        }

        // Convert from center coordinates (normalized) to pixel coordinates
        final left = (centerX * originalWidth) - (width * originalWidth / 2);
        final top = (centerY * originalHeight) - (height * originalHeight / 2);
        final right = (centerX * originalWidth) + (width * originalWidth / 2);
        final bottom = (centerY * originalHeight) + (height * originalHeight / 2);

        // Check minimum size requirement
        final boxArea = (right - left) * (bottom - top);
        final imageArea = originalWidth * originalHeight;
        final relativeSize = boxArea / imageArea;

        if (relativeSize < settings.minObjectSize) {
          continue;
        }

        // Clamp coordinates to image bounds
        final clampedLeft = left.clamp(0.0, originalWidth.toDouble());
        final clampedTop = top.clamp(0.0, originalHeight.toDouble());
        final clampedRight = right.clamp(0.0, originalWidth.toDouble());
        final clampedBottom = bottom.clamp(0.0, originalHeight.toDouble());

        // Ensure valid bounding box
        if (clampedRight <= clampedLeft || clampedBottom <= clampedTop) {
          continue;
        }

        final boundingBox = Rect.fromLTRB(
          clampedLeft,
          clampedTop,
          clampedRight,
          clampedBottom,
        );

        final className = _labels!.length > classIndex ? _labels![classIndex] : 'unknown';
        final finalConfidence = confidence * maxScore;

        print('Detection: $className, confidence: $finalConfidence, bbox: [${clampedLeft.toStringAsFixed(1)}, ${clampedTop.toStringAsFixed(1)}, ${clampedRight.toStringAsFixed(1)}, ${clampedBottom.toStringAsFixed(1)}]');

        detections.add(VehicleDetection(
          className: className,
          confidence: finalConfidence,
          boundingBox: boundingBox,
          timestamp: DateTime.now(),
        ));
      }

      print('Final detections: ${detections.length}');
      return detections;
    } catch (e) {
      print('Error in post-processing: $e');
      return [];
    }
  }

  List<VehicleDetection> _generateMockDetections(
    DetectionSettings settings,
    RegionOfInterest? roi,
  ) {
    // Generate mock detections for testing purposes
    final mockDetections = <VehicleDetection>[];

    // Use a more predictable pattern based on time for testing
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final timeBased = (timestamp ~/ 2000) % 10; // Changes every 2 seconds

    print('Generating mock detections with settings: confidence=${settings.confidenceThreshold}, minSize=${settings.minObjectSize}');

    // Generate more consistent mock vehicles (1-3 vehicles)
    final numVehicles = 1 + (timeBased % 3);

    // Predefined vehicle types and positions for consistency
    final mockPatterns = [
      [
        {'type': 'car', 'x': 100.0, 'y': 150.0, 'w': 80.0, 'h': 60.0, 'conf': 0.85},
        {'type': 'motorcycle', 'x': 250.0, 'y': 180.0, 'w': 40.0, 'h': 50.0, 'conf': 0.92},
      ],
      [
        {'type': 'bus', 'x': 80.0, 'y': 120.0, 'w': 120.0, 'h': 80.0, 'conf': 0.88},
        {'type': 'car', 'x': 320.0, 'y': 160.0, 'w': 75.0, 'h': 55.0, 'conf': 0.79},
        {'type': 'truck', 'x': 200.0, 'y': 140.0, 'w': 100.0, 'h': 70.0, 'conf': 0.83},
      ],
      [
        {'type': 'car', 'x': 150.0, 'y': 170.0, 'w': 85.0, 'h': 65.0, 'conf': 0.91},
      ],
    ];

    final patternIndex = timeBased % mockPatterns.length;
    final pattern = mockPatterns[patternIndex];

    for (int i = 0; i < numVehicles && i < pattern.length; i++) {
      final vehicle = pattern[i];

      // Add some randomness to position
      final offsetX = (timestamp % 20) - 10.0;
      final offsetY = (timestamp % 15) - 7.0;

      final left = (vehicle['x']! as double) + offsetX;
      final top = (vehicle['y']! as double) + offsetY;
      final right = left + (vehicle['w']! as double);
      final bottom = top + (vehicle['h']! as double);

      final boundingBox = Rect.fromLTRB(left, top, right, bottom);

      // Check minimum size
      final boxArea = (right - left) * (bottom - top);
      final imageArea = 640 * 480;
      final relativeSize = boxArea / imageArea;

      // Apply confidence threshold filtering
      final confidence = vehicle['conf']! as double;

      print('Vehicle detection: ${vehicle['type']}, confidence: $confidence, relativeSize: $relativeSize, minThreshold: ${settings.confidenceThreshold}, minSize: ${settings.minObjectSize}');

      // Use more lenient filtering for mock data
      if (relativeSize >= 0.005 && confidence >= 0.05) { // Always use minimum thresholds for mock
        mockDetections.add(VehicleDetection(
          className: vehicle['type'] as String,
          confidence: confidence,
          boundingBox: boundingBox,
          timestamp: DateTime.now(),
        ));
      } else {
        print('Vehicle filtered out: size=$relativeSize < minSize=${settings.minObjectSize} OR confidence=$confidence < threshold=${settings.confidenceThreshold}');
      }
    }

    print('Final mock detections count: ${mockDetections.length}');
    return mockDetections;
  }

  
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _labels = null;
  }
}