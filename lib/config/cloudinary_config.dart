import 'app_env.dart';

class CloudinaryConfig {
  static String get cloudName => AppEnv.require('CLOUDINARY_CLOUD_NAME');
  static String get uploadPreset => AppEnv.require('CLOUDINARY_UPLOAD_PRESET');
}
