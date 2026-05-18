// SongModel - represents a song from Verome/YouTube Music API
// Updated to match the specific JSON structure from verome-api.varghi.deno.net

class SongModel {
  final String id;
  final String title;
  final String artist;
  final String albumArtUrl;
  final String downloadUrl;
  final String? lyrics;

  const SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.albumArtUrl,
    required this.downloadUrl,
    this.lyrics,
  });

  factory SongModel.fromJson(Map<String, dynamic> json) {
    // 1. Extract ID: prioritaskan videoId (untuk lagu)
    final vid = json['videoId']?.toString();
    String id = (vid != null && vid.isNotEmpty) 
        ? vid 
        : _extractIdFromUrl((json['browseId'] ?? '').toString());

    // 2. Extract Title
    final title = (json['title'] ?? 'Unknown Title').toString();

    // 3. Extract Artist: Server Verome mengirim list dalam key 'artists'
    String artistName = 'Unknown Artist';
    if (json['artists'] is List && (json['artists'] as List).isNotEmpty) {
      // Ambil nama dari artis pertama di list
      artistName = (json['artists'][0]['name'] ?? 'Unknown Artist').toString();
    } else if (json['subtitle'] != null) {
      // Fallback ke subtitle jika list artists kosong (biasanya berisi "Artist • View Count")
      artistName = json['subtitle'].toString().split(' • ').first;
    }

    // 4. Extract Thumbnails: Server menggunakan 'thumbnails' (List)
    String albumArtUrl = '';
    final thumbs = json['thumbnails'];
    if (thumbs is List && thumbs.isNotEmpty) {
      String rawUrl = (thumbs.last['url'] ?? '').toString();
      
      if (rawUrl.isNotEmpty) {
        // Cek jika URL berasal dari domain gambar internal youtube/ytimg
        if (rawUrl.contains('googleusercontent.com') || rawUrl.contains('ggpht.com')) {
          // Ganti ukuran resolusi usercontent menjadi 500x500 piksel (Sangat Tajam)
          albumArtUrl = rawUrl
              .replaceAll(RegExp(r'=w\d+-h\d+'), '=w500-h500')
              .replaceAll(RegExp(r'=s\d+'), '=s500');
        } else if (rawUrl.contains('i.ytimg.com') || rawUrl.contains('img.youtube.com')) {
          // Solusi Jitu untuk ytimg: Ekstrak Video ID-nya lalu bangun ulang link ke versi hqdefault resmi
          // hqdefault (480x360) dijamin 100% selalu ada di setiap video youtube dan sangat tajam di HP
          try {
            final uri = Uri.parse(rawUrl);
            final pathSegments = uri.pathSegments;
            String videoId = id; // Fallback ke ID lagu utama jika gagal parse
            
            // Mencari segmen ID video di dalam path URL (biasanya setelah '/vi/')
            final viIndex = pathSegments.indexOf('vi');
            if (viIndex != -1 && pathSegments.length > viIndex + 1) {
              videoId = pathSegments[viIndex + 1];
            }
            
            albumArtUrl = 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
          } catch (_) {
            // Jika crash saat parsing Uri, fallback aman ke hqdefault memakai ID lagu utama
            albumArtUrl = 'https://img.youtube.com/vi/$id/hqdefault.jpg';
          }
        } else {
          // Jika tidak terdeteksi domain di atas, pakai URL asli bawaan API
          albumArtUrl = rawUrl;
        }
      }
    }

    // downloadUrl dikosongkan karena biasanya memerlukan request terpisah ke /api/stream
    const String downloadUrl = '';
    const String? lyrics = null;

    return SongModel(
      id: id,
      title: title,
      artist: artistName,
      albumArtUrl: albumArtUrl,
      downloadUrl: downloadUrl,
      lyrics: lyrics,
    );
  }

  static String _extractIdFromUrl(String url) {
    if (url.isEmpty) return '';
    try {
      if (url.contains('=')) {
        return url.split('=').last.split('&').first;
      }
      final parts = url.split('/').where((s) => s.isNotEmpty).toList();
      return parts.isNotEmpty ? parts.last : url;
    } catch (_) {
      return url;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'albumArtUrl': albumArtUrl,
      'downloadUrl': downloadUrl,
      'lyrics': lyrics,
    };
  }
}