import 'package:camera/camera.dart';

class CameraService {
  static Future<CameraController> initCamera() async {
    final cameras = await availableCameras();
    final back = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      back,
      ResolutionPreset.high, 
      enableAudio: false,
    );

    await controller.initialize();
    return controller;
  }

  static Future<XFile> captureImage(CameraController controller) async {
    return await controller.takePicture();
  }
}
