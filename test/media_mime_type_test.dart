import 'package:flutter_test/flutter_test.dart';
import 'package:yakihonne/common/media_handler/media_mime_type.dart';

void main() {
  test('every media file gets a type the media server accepts', () {
    const expected = {
      'photo.JPG': 'image/jpeg',
      'photo.heic': 'image/heic',
      'photo.heif': 'image/heif',
      'clip.mov': 'video/quicktime',
      'clip.mkv': 'video/x-matroska',
      'clip.3gp': 'video/3gpp',
      'voice.m4a': 'audio/mp4',
      'voice.aac': 'audio/aac',
      'voice.ogg': 'audio/ogg',
      'notes.txt': 'application/octet-stream',
    };
    for (final entry in expected.entries) {
      expect(mediaMimeType('/tmp/a.b/${entry.key}'), entry.value);
    }
  });
}
