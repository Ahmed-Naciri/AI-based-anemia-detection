import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tflite/flutter_tflite.dart';
import 'dart:developer' as devtools;
import '../services/camera_service.dart';
import '../services/segmentation_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  File? _segmentedImage;
  bool _loading = false;
  bool _isCameraInitialized = false;

  String? _label;
  double? _confidence;

  static const double _frameSize = 600;

  @override
  void initState() {
    super.initState();
    _initialize();
    _loadModel();
  }

  Future<void> _loadModel() async {
    await Tflite.loadModel(
      model: "assets/my_model.tflite",
      labels: "assets/labels.txt",
      numThreads: 1, // defaults to 1
      isAsset: true, // defaults to true, set to false to load resources outside assets
      useGpuDelegate: false 
    );
  }

  Future<void> _initialize() async {
    _controller = await CameraService.initCamera();
    setState(() {
      _isCameraInitialized = true;
    });
  }

  Future<void> _setFlashMode(bool on) async {
    try {
      await _controller.setFlashMode(on ? FlashMode.torch : FlashMode.off);
    } catch (e) {
      print("Erreur flash : $e");
    }
  }

  Future<bool> _checkAndApplyFlash() async {
    try {
      final xfile = await _controller.takePicture();
      final bytes = await File(xfile.path).readAsBytes();
      final image = await decodeImageFromList(bytes);
      final avgBrightness = await _calculateBrightness(image);

      if (avgBrightness < 80) {
        await _setFlashMode(true);
        await Future.delayed(const Duration(milliseconds: 500));
        return true;
      } else {
        await _setFlashMode(false);
        return false;
      }
    } catch (e) {
      print("Erreur analyse lumière : $e");
      return false;
    }
  }

  Future<double> _calculateBrightness(ui.Image image) async {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) return 255;

    double totalBrightness = 0;
    final pixels = byteData.buffer.asUint8List();

    for (int i = 0; i < pixels.length; i += 4000) {
      final r = pixels[i];
      final g = pixels[i + 1];
      final b = pixels[i + 2];
      totalBrightness += (r + g + b) / 3;
    }

    return totalBrightness / (pixels.length / 4000);
  }

Future<void> _captureAndSegment() async {
  setState(() {
    _loading = true;
    _segmentedImage = null;
  });

  try {
    final bool flashOn = await _checkAndApplyFlash();

    final xfile = await CameraService.captureImage(_controller);
    final originalFile = File(xfile.path);

    // Copie le fichier avec un nom unique
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final uniquePath = '${originalFile.parent.path}/seg_$timestamp.jpg';
    final uniqueFile = await originalFile.copy(uniquePath);

    final segmented = await SegmentationService.segmentHand(
      uniqueFile,
      width: _frameSize.toInt(),
      height: _frameSize.toInt(),
    );

    final recognitions = await Tflite.runModelOnImage(
      path: segmented.path,
      imageMean: 0.0,
      imageStd: 255.0,
      numResults: 2,
      threshold: 0.2,
      asynch: true,
    );

    if (recognitions != null && recognitions.isNotEmpty) {
      devtools.log(recognitions.toString());
      setState(() {
        _segmentedImage = segmented;
        _label = recognitions[0]['label'];
        _confidence = recognitions[0]['confidence'] * 100;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('tests').add({
          'uid': user.uid,
          'label': _label,
          'confidence': _confidence,
          'timestamp': Timestamp.now(),
        });
      }
    } else {
      devtools.log("Aucune reconnaissance trouvée");
      setState(() {
        _segmentedImage = segmented;
        _label = "Aucune prédiction";
        _confidence = 0.0;
      });
    }

    if (flashOn) {
      await _setFlashMode(false);
    }
  } catch (e) {
    setState(() {
      _loading = false;
    });
    print("Erreur capture/segmentation : $e");
  }
}


  void _reset() {
    setState(() {
      _segmentedImage = null;
      _label = null;
      _confidence = null;
      _loading = false;
      
    });
    
  }
  void dispose() {
    super.dispose();
    Tflite.close();
  }



  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Palm picture")),
      body: _segmentedImage != null
    ? SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              SizedBox(
                width: _frameSize,
                height: _frameSize,
                child: Image.file(
                 _segmentedImage!,
                  key: ValueKey(_segmentedImage!.path), //  pour forcer le rechargement
                ),

              ),
              if (_label != null)
                Column(
                  children: [
                    const SizedBox(height: 10),
                    Text("Result : $_label", style: Theme.of(context).textTheme.titleLarge),
                    Text("Trust : ${_confidence?.toStringAsFixed(2)}%", style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.refresh),
                label: const Text("take another photo"),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      )

          : Stack(
              children: [
                Positioned.fill(child: CameraPreview(_controller)),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 150),
                    child: SizedBox(
                      width: _frameSize,
                      height: _frameSize,
                      child: Image.asset(
                        'assets/hand_overlay.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                if (_loading)
                  const Center(child: CircularProgressIndicator()),
              ],
            ),
      floatingActionButton: _segmentedImage == null
          ? FloatingActionButton(
              onPressed: _captureAndSegment,
              child: const Icon(Icons.camera_alt),
            )
          : null,
    );
  }
}
