import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:image_picker/image_picker.dart';

/// Unsigned image uploads to Cloudinary.
class CloudinaryService {
  // TODO: put your cloud name here (shown on the Cloudinary dashboard).
  static const _cloudName = 'pdcjg21t';
  static const _uploadPreset = 'repairlink';

  final _cloudinary =
      CloudinaryPublic(_cloudName, _uploadPreset, cache: false);

  /// Uploads the picked photo and returns its https URL.
  Future<String> uploadImage(XFile image) async {
    // Bytes instead of a file path, so it also works on web.
    final response = await _cloudinary.uploadFile(
      CloudinaryFile.fromBytesData(
        await image.readAsBytes(),
        identifier: image.name,
        resourceType: CloudinaryResourceType.Image,
      ),
    );
    return response.secureUrl;
  }
}