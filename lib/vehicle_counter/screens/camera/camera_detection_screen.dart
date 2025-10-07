import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:permission_handler/permission_handler.dart';
import '../../models/detection_result.dart';
import '../../services/vehicle_detection_service.dart';
import '../../services/detection_session_service.dart';
import '../../components/detection_overlay.dart';

class CameraDetectionScreen extends StatefulWidget {
  const CameraDetectionScreen({Key? key}) : super(key: key);

  @override
  State<CameraDetectionScreen> createState() => _CameraDetectionScreenState();
}

class _CameraDetectionScreenState extends State<CameraDetectionScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isDetecting = false;
  bool _isCapturing = false; // Add flag to prevent multiple captures
  List<VehicleDetection> _currentDetections = [];
  List<VehicleDetection> _sessionDetections = [];
  Timer? _detectionTimer;
  String? _sessionId;
  DateTime? _sessionStartTime;
  DetectionSettings _settings = const DetectionSettings();

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    _cameraController?.dispose();
    _stopDetection();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      // Request camera permission
      final cameraPermission = await Permission.camera.request();
      if (cameraPermission != PermissionStatus.granted) {
        _showPermissionDeniedDialog();
        return;
      }

      // Get available cameras
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        _showNoCameraDialog();
        return;
      }

      // Initialize camera (use back camera by default)
      final backCamera = _cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      print('Error initializing camera: $e');
      _showErrorDialog('Failed to initialize camera: $e');
    }
  }

  Future<void> _startDetection() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    // Initialize ML model
    if (!VehicleDetectionService.instance.isInitialized) {
      try {
        await VehicleDetectionService.instance.initialize();
      } catch (e) {
        _showErrorDialog('Failed to initialize detection model: $e');
        return;
      }
    }

    // Create detection session
    _sessionId = await DetectionSessionService.instance.createSession(
      source: DetectionSource.camera,
      settings: _settings,
    );

    setState(() {
      _isDetecting = true;
      _sessionStartTime = DateTime.now();
      _sessionDetections.clear();
    });

    // Start periodic detection (use slower interval for camera)
    final intervalMs = (1000 ~/ _settings.frameRate).clamp(250, 2000); // Min 250ms, Max 2000ms
    _detectionTimer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => _performDetection(),
    );
  }

  Future<void> _performDetection() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        !_isDetecting ||
        _isCapturing) {
      return;
    }

    _isCapturing = true;

    try {
      // Capture frame
      final image = await _cameraController!.takePicture();
      final imageBytes = await File(image.path).readAsBytes();
      final decodedImage = img.decodeImage(imageBytes);

      if (decodedImage != null) {
        // Perform detection
        final detections = await VehicleDetectionService.instance.detectVehicles(
          decodedImage,
          settings: _settings,
        );

        if (mounted) {
          setState(() {
            _currentDetections = detections;
            _sessionDetections.addAll(detections);
          });
        }

        // Save detections periodically (every 10 detections)
        if (_sessionDetections.length % 10 == 0 && _sessionId != null) {
          await DetectionSessionService.instance.addDetections(
            sessionId: _sessionId!,
            detections: detections,
          );
        }
      }

      // Clean up temporary image file
      await File(image.path).delete();
    } catch (e) {
      print('Error during detection: $e');
    } finally {
      _isCapturing = false;
    }
  }

  Future<void> _stopDetection() async {
    _detectionTimer?.cancel();

    if (_sessionId != null && _sessionStartTime != null) {
      // Update session end time
      await DetectionSessionService.instance.updateSessionEnd(
        sessionId: _sessionId!,
        endTime: DateTime.now(),
      );

      // Save remaining detections
      if (_sessionDetections.isNotEmpty) {
        await DetectionSessionService.instance.addDetections(
          sessionId: _sessionId!,
          detections: _sessionDetections,
        );
      }
    }

    setState(() {
      _isDetecting = false;
      _isCapturing = false;
      _currentDetections.clear();
    });
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DetectionSettingsSheet(
        settings: _settings,
        onSettingsChanged: (newSettings) {
          setState(() {
            _settings = newSettings;
          });
        },
      ),
    );
  }

  void _showSessionResults() {
    if (_sessionId == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SessionResultsModal(
        sessionId: _sessionId!,
        detections: _sessionDetections,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Detection'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _showSettings,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBody() {
    if (!_isCameraInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Initializing camera...'),
          ],
        ),
      );
    }

    return Stack(
      children: [
        // Camera preview
        SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _cameraController!.value.previewSize!.height,
              height: _cameraController!.value.previewSize!.width,
              child: CameraPreview(_cameraController!),
            ),
          ),
        ),

        // Detection overlay
        if (_isDetecting && _currentDetections.isNotEmpty)
          DetectionOverlay(
            detections: _currentDetections,
            previewSize: _cameraController!.value.previewSize!,
          ),

        // Stats panel
        if (_isDetecting)
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: DetectionStatsPanel(
              detections: _sessionDetections,
              startTime: _sessionStartTime,
              isDetecting: _isDetecting,
            ),
          ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.8),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _isDetecting ? _stopDetection : _startDetection,
                  icon: Icon(_isDetecting ? Icons.stop : Icons.play_arrow),
                  label: Text(_isDetecting ? 'Stop' : 'Start'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isDetecting ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
                if (_sessionId != null)
                  ElevatedButton.icon(
                    onPressed: _showSessionResults,
                    icon: const Icon(Icons.analytics),
                    label: const Text('Results'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
              ],
            ),
            if (_isDetecting) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.camera_alt, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Detecting at ${_settings.frameRate} FPS',
                    style: const TextStyle(color: Colors.white),
                  ),
                  const Spacer(),
                  Text(
                    'Confidence: ${(_settings.confidenceThreshold * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Camera Permission Required'),
        content: const Text('Please grant camera permission to use this feature.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }

  void _showNoCameraDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('No Camera Found'),
        content: const Text('No camera is available on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class DetectionSettingsSheet extends StatefulWidget {
  final DetectionSettings settings;
  final Function(DetectionSettings) onSettingsChanged;

  const DetectionSettingsSheet({
    Key? key,
    required this.settings,
    required this.onSettingsChanged,
  }) : super(key: key);

  @override
  State<DetectionSettingsSheet> createState() => _DetectionSettingsSheetState();
}

class _DetectionSettingsSheetState extends State<DetectionSettingsSheet> {
  late double _confidenceThreshold;
  late double _minObjectSize;
  late DetectionQuality _quality;
  late int _frameRate;

  @override
  void initState() {
    super.initState();
    _confidenceThreshold = widget.settings.confidenceThreshold;
    _minObjectSize = widget.settings.minObjectSize;
    _quality = widget.settings.quality;
    _frameRate = widget.settings.frameRate;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      builder: (context, scrollController) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Detection Settings',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSliderSetting(
                      'Confidence Threshold',
                      _confidenceThreshold,
                      0.05,
                      1.0,
                      (value) {
                        setState(() {
                          _confidenceThreshold = value;
                        });
                        _updateSettings();
                      },
                      '${(_confidenceThreshold * 100).toStringAsFixed(0)}%',
                    ),
                    _buildSliderSetting(
                      'Minimum Object Size',
                      _minObjectSize,
                      0.01,
                      0.5,
                      (value) {
                        setState(() {
                          _minObjectSize = value;
                        });
                        _updateSettings();
                      },
                      '${(_minObjectSize * 100).toStringAsFixed(1)}%',
                    ),
                    _buildQualitySetting(),
                    _buildFrameRateSetting(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderSetting(
    String title,
    double value,
    double min,
    double max,
    Function(double) onChanged,
    String displayValue,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              displayValue,
              style: TextStyle(
                fontSize: 16,
                color: Colors.blue[600],
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: 10,
          onChanged: onChanged,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildQualitySetting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Detection Quality',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: DetectionQuality.values.map((quality) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _quality = quality;
                    });
                    _updateSettings();
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _quality == quality ? Colors.blue : Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      quality.name.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _quality == quality ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildFrameRateSetting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Frame Rate (FPS)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [5, 10, 15, 20, 30].map((fps) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _frameRate = fps;
                    });
                    _updateSettings();
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _frameRate == fps ? Colors.blue : Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$fps',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _frameRate == fps ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _updateSettings() {
    final newSettings = DetectionSettings(
      confidenceThreshold: _confidenceThreshold,
      minObjectSize: _minObjectSize,
      quality: _quality,
      frameRate: _frameRate,
    );
    widget.onSettingsChanged(newSettings);
  }
}

class SessionResultsModal extends StatelessWidget {
  final String sessionId;
  final List<VehicleDetection> detections;

  const SessionResultsModal({
    Key? key,
    required this.sessionId,
    required this.detections,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final totalCars = detections.where((d) => d.className == 'car').length;
    final totalMotorcycles = detections.where((d) => d.className == 'motorcycle').length;
    final totalBuses = detections.where((d) => d.className == 'bus').length;
    final totalTrucks = detections.where((d) => d.className == 'truck').length;

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Session Results',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _buildResultCard('Cars', totalCars, Colors.blue),
                const SizedBox(width: 12),
                _buildResultCard('Motorcycles', totalMotorcycles, Colors.green),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildResultCard('Buses', totalBuses, Colors.orange),
                const SizedBox(width: 12),
                _buildResultCard('Trucks', totalTrucks, Colors.red),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Total Detections',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${detections.length} vehicles detected',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            const Text(
              'Average Confidence',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              detections.isEmpty
                  ? '0%'
                  : '${((detections.map((d) => d.confidence).reduce((a, b) => a + b) / detections.length) * 100).toStringAsFixed(1)}%',
              style: const TextStyle(fontSize: 16),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}