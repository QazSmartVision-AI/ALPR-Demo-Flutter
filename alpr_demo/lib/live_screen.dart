import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qsvalpr/qsvalpr.dart';

import 'alpr_engine.dart';
import 'app_settings.dart';
import 'brand.dart';
import 'box_overlay.dart';
import 'details.dart';
import 'settings_screen.dart';

/// Live camera, in landscape: the preview is shown as it is, and frames go to the recognizer one at a time.
/// Frames that arrive while a frame is being recognized are dropped, so the boxes stay current.
class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  CameraController? _controller;
  Alpr? _alpr;
  AppSettings _settings = AppSettings();
  AlprResult? _result;
  String _status = 'Starting camera…';
  String? _unavailable;
  int _rotation = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    _start();
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _unavailable = 'The camera is not available on this device.');
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isIOS ? ImageFormatGroup.bgra8888 : ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      if (Platform.isIOS) await controller.lockCaptureOrientation(DeviceOrientation.landscapeLeft);
      // Android delivers frames in the sensor's orientation; the back sensor is 90 degrees, so landscape
      // needs the frame turned back by 90 degrees. iOS frames are already upright (capture locked above).
      _rotation = Platform.isAndroid ? (camera.sensorOrientation - 90 + 360) % 360 : 0;
      _settings = await AppSettings.load();
      _alpr = await AlprEngine.get();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _controller = controller;
      await controller.startImageStream(_onFrame);
      if (mounted) setState(() => _status = 'Point the camera at a vehicle or license plate.');
    } on AlprLicenseException catch (e) {
      if (mounted) setState(() => _status = 'License: ${e.message}');
    } on CameraException catch (e) {
      if (mounted) setState(() => _unavailable = e.description ?? 'The camera is not available on this device.');
    } catch (e) {
      if (mounted) setState(() => _status = 'Error: $e');
    }
  }

  void _onFrame(CameraImage frame) {
    final alpr = _alpr;
    if (_busy || alpr == null) return;
    _busy = true;
    final started = DateTime.now();
    alpr
        .recognizeFrame(
          format: Platform.isIOS ? 'bgra8888' : 'yuv420',
          width: frame.width,
          height: frame.height,
          planes: [
            for (final p in frame.planes)
              AlprPlane(bytes: p.bytes, bytesPerRow: p.bytesPerRow, bytesPerPixel: p.bytesPerPixel ?? 1),
          ],
          rotation: _rotation,
          options: _settings.options,
          thresholds: _settings.thresholds,
        )
        .then((found) {
      if (!mounted) return;
      final ms = DateTime.now().difference(started).inMilliseconds;
      setState(() {
        _result = found;
        _status = _statusText(found, ms);
      });
    }).catchError((Object e) {
      if (mounted) setState(() => _status = 'Error: $e');
    }).whenComplete(() => _busy = false);
  }

  static String _statusText(AlprResult result, int ms) {
    final lines = [
      '${result.width}x${result.height}  ·  ${result.vehicles.length} vehicles, ${result.plates.length} plates  ($ms ms)',
      if (result.vehicles.isNotEmpty) vehicleTitle(result.vehicles.first),
      if (result.plates.isNotEmpty) plateLine(result.plates.first),
    ];
    return lines.join('\n');
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    final loaded = await AppSettings.load();
    if (mounted) setState(() => _settings = loaded);
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      if (controller.value.isStreamingImages) controller.stopImageStream();
      controller.dispose();
    }
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          TitleBar(title: 'Live camera', onSettings: _openSettings),
          Expanded(
            child: ClipRect(
              child: Stack(
                children: [
                  if (_unavailable != null)
                    Center(
                      child: Text(_unavailable!, style: const TextStyle(color: Colors.white)),
                    )
                  else if (controller != null && controller.value.isInitialized) ...[
                    Positioned.fill(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: 1000,
                          height: 1000 / controller.value.aspectRatio,
                          child: CameraPreview(controller),
                        ),
                      ),
                    ),
                    if (_result != null)
                      Positioned.fill(child: CustomPaint(painter: BoxOverlay(result: _result!, fill: true))),
                  ],
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.6),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Text(
                        _unavailable ?? _status,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
