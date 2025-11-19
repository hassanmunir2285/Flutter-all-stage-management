/// Cloudinary API Configuration
/// 
/// ⚠️ SECURITY NOTE: For production apps, consider using unsigned uploads
/// with an upload preset instead of exposing API secrets in client code.
/// 
/// To create an unsigned upload preset:
/// 1. Go to Cloudinary Dashboard > Settings > Upload
/// 2. Create a new upload preset
/// 3. Set it to "Unsigned"
/// 4. Use the preset name in uploads instead of API secret
class CloudinaryConfig {
  // Cloudinary credentials from your dashboard
  static const String cloudName = 'dcd4nkk33';
  static const String apiKey = '975353572647412';
  static const String apiSecret = 'C85ezxwtc8jgUCRsYO7vyi8ombk';

  // Base URL for Cloudinary API
  static const String baseUrl = 'https://api.cloudinary.com/v1_1';

  // Upload endpoint
  static String get uploadEndpoint => '$baseUrl/$cloudName/image/upload';

  // Resource endpoint for fetching uploaded images
  static String get resourceEndpoint => '$baseUrl/$cloudName/resources/image';

  // Upload preset name for unsigned uploads
  // Create one in Cloudinary Dashboard > Settings > Upload > Upload presets
  // Set it to "Unsigned" mode
  static const String uploadPreset = 'my app files'; // Your unsigned preset name

  // Full Cloudinary URL format
  static String getCloudinaryUrl(String publicId, {String? transformation}) {
    final transform = transformation != null ? '$transformation/' : '';
    return 'https://res.cloudinary.com/$cloudName/image/upload/$transform$publicId';
  }
}

