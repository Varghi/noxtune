import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:noxtune/models/song_model.dart';

class ApiService {
  // Domain Deno Deploy milik lo untuk pencarian metadata
  static const String _baseUrl = 'https://verome-api.varghi.deno.net/api/search';

  /// SEARCH ENGINE: Mengambil semua data realtime dari API Deno secara utuh (Tanpa Filter Ketat Whitelist)
  static Future<List<SongModel>> searchSongs(String query) async {
    final encodedQuery = Uri.encodeComponent(query);
    final url = '$_baseUrl?q=$encodedQuery';

    debugPrint('[ApiService] Verome Searching via Self-Host Deno: $query');
    
    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        debugPrint('[ApiService] Server Deno merespons dengan status: ${response.statusCode}');
        return []; 
      }

      final decoded = json.decode(response.body);
      List<dynamic> items = [];
      
      if (decoded is Map && decoded['results'] is List) {
        items = decoded['results'] as List<dynamic>;
      } else if (decoded is List) {
        items = decoded;
      }

      final allSongs = <SongModel>[];
      
      for (final it in items) {
        if (it is Map<String, dynamic>) {
          final type = it['resultType']?.toString().toLowerCase();
          
          // Meloloskan semua tipe lagu dan video ke UI Home & Search Page
          if (type == 'song' || type == 'video') {
            final song = SongModel.fromJson(it);
            allSongs.add(song);
          }
        }
      }

      debugPrint('[ApiService] Berhasil mem-parsing ${allSongs.length} lagu asli dari API Deno.');
      return allSongs;
    } catch (e) {
      debugPrint('[ApiService] Search Mismatch/Connection Error: $e');
      return [];
    }
  }

  /// STREAM ENGINE: Memetakan request secara eksak ke file lokal dengan Dynamic Fallback per Artis jika aset absen
  static Future<String?> getStreamUrl(String videoId, String artistName, String songTitle) async {
    final artist = artistName.toLowerCase().trim();
    final title = songTitle.toLowerCase().trim();
    final random = Random();
    
    debugPrint('[ApiService] Request Player -> Artis: "$artistName" | Judul: "$songTitle"');

    // ─── 1. KELOMPOK: AESPA ──────────────────────────────────────────────────
    if (artist.contains('aespa')) {
      if (title.contains('armageddon')) return 'asset:lib/assets/songs/aespa_armageddon.mp3';
      if (title.contains('drama')) return 'asset:lib/assets/songs/aespa_drama.mp3';
      if (title.contains('rich man')) return 'asset:lib/assets/songs/aespa_rich_man.mp3';
      if (title.contains('supernova')) return 'asset:lib/assets/songs/aespa_supernova.mp3';
      if (title.contains('wda') || title.contains('we go')) return 'asset:lib/assets/songs/aespa_wda.mp3';
      
      final aespaSongs = [
        'asset:lib/assets/songs/aespa_armageddon.mp3',
        'asset:lib/assets/songs/aespa_drama.mp3',
        'asset:lib/assets/songs/aespa_rich_man.mp3',
        'asset:lib/assets/songs/aespa_supernova.mp3',
        'asset:lib/assets/songs/aespa_wda.mp3'
      ];
      debugPrint('[ApiService] Judul aespa tidak cocok di lokal. Memutar fallback random aespa.');
      return aespaSongs[random.nextInt(aespaSongs.length)];
    }

    // ─── 2. KELOMPOK: BOYZ II MEN (B2MEN) ────────────────────────────────────
    if (artist.contains('boyz ii men') || artist.contains('b2men')) {
      if (title.contains('road') || title.contains('end of the')) return 'asset:lib/assets/songs/b2men_end_of_the_road.mp3';
      if (title.contains('knee') || title.contains('bended')) return 'asset:lib/assets/songs/b2men_on_bended_knee.mp3';
      
      final b2menSongs = [
        'asset:lib/assets/songs/b2men_end_of_the_road.mp3',
        'asset:lib/assets/songs/b2men_on_bended_knee.mp3'
      ];
      debugPrint('[ApiService] Judul Boyz II Men tidak cocok di lokal. Memutar fallback random B2Men.');
      return b2menSongs[random.nextInt(b2menSongs.length)];
    }

    // ─── 3. KELOMPOK: BILLIE EILISH ──────────────────────────────────────────
    if (artist.contains('billie eilish') || artist.contains('billie')) {
      if (title.contains('bad guy')) return 'asset:lib/assets/songs/billie_bad_guy.mp3';
      if (title.contains('feather') || title.contains('birds')) return 'asset:lib/assets/songs/billie_birds_of_a_feather.mp3';
      if (title.contains('happier than ever')) return 'asset:lib/assets/songs/billie_happier_then_ever.mp3';
      if (title.contains('lovely')) return 'asset:lib/assets/songs/billie_lovely.mp3';
      if (title.contains('wildflower')) return 'asset:lib/assets/songs/billie_wildflower.mp3';
      
      final billieSongs = [
        'asset:lib/assets/songs/billie_bad_guy.mp3',
        'asset:lib/assets/songs/billie_birds_of_a_feather.mp3',
        'asset:lib/assets/songs/billie_happier_then_ever.mp3',
        'asset:lib/assets/songs/billie_lovely.mp3',
        'asset:lib/assets/songs/billie_wildflower.mp3'
      ];
      debugPrint('[ApiService] Judul Billie Eilish tidak cocok di lokal. Memutar fallback random Billie.');
      return billieSongs[random.nextInt(billieSongs.length)];
    }

    // ─── 4. KELOMPOK: HEARTS2HEARTS (H2H) ────────────────────────────────────
    if (artist.contains('hearts2hearts') || artist.contains('hearts 2 hearts') || artist.contains('h2h')) {
      if (title.contains('the chase') || title.contains('chase')) return 'asset:lib/assets/songs/h2h_the_chase.mp3';
      if (title.contains('pretty please') || title.contains('pretty')) return 'asset:lib/assets/songs/h2h_pretty_please.mp3';
      if (title.contains('apple pie') || title.contains('apple')) return 'asset:lib/assets/songs/h2h_apple_pie.mp3';
      if (title.contains('rude')) return 'asset:lib/assets/songs/h2h_rude.mp3';
      if (title.contains('style')) return 'asset:lib/assets/songs/h2h_style.mp3';
      if (title.contains('focus')) return 'asset:lib/assets/songs/h2h_focus.mp3';
      
      final h2hSongs = [
        'asset:lib/assets/songs/h2h_the_chase.mp3',
        'asset:lib/assets/songs/h2h_pretty_please.mp3',
        'asset:lib/assets/songs/h2h_apple_pie.mp3',
        'asset:lib/assets/songs/h2h_rude.mp3',
        'asset:lib/assets/songs/h2h_style.mp3',
        'asset:lib/assets/songs/h2h_focus.mp3'
      ];
      debugPrint('[ApiService] Lagu H2H tidak spesifik di lokal. Memutar fallback acak dari album H2H.');
      return h2hSongs[random.nextInt(h2hSongs.length)];
    }

    // ─── 5. KELOMPOK: JUSTIN BIEBER (JB) ─────────────────────────────────────
    if (artist.contains('justin bieber') || artist.contains('bieber') || artist.contains('jb')) {
      if (title.contains('beauty and a beat') || title.contains('beauty')) return 'asset:lib/assets/songs/jb_beauty_and_a_beat.mp3';
      if (title.contains('favorite girl') || title.contains('favorite')) return 'asset:lib/assets/songs/jb_favorite_girl.mp3';
      if (title.contains('one less lonely girl') || title.contains('lonely')) return 'asset:lib/assets/songs/jb_one_less_lonely_girl.mp3';
      if (title.contains('one time')) return 'asset:lib/assets/songs/jb_one_time.mp3';
      if (title.contains('sorry')) return 'asset:lib/assets/songs/jb_sorry.mp3';
      
      final jbSongs = [
        'asset:lib/assets/songs/jb_beauty_and_a_beat.mp3',
        'asset:lib/assets/songs/jb_favorite_girl.mp3',
        'asset:lib/assets/songs/jb_one_less_lonely_girl.mp3',
        'asset:lib/assets/songs/jb_one_time.mp3',
        'asset:lib/assets/songs/jb_sorry.mp3'
      ];
      debugPrint('[ApiService] Lagu JB tidak ditemukan di lokal. Mengalihkan ke lagu JB acak yang tersedia.');
      return jbSongs[random.nextInt(jbSongs.length)];
    }

    // ─── GLOBAL FALLBACK SAFETY NET ──────────────────────────────────────────
    debugPrint('[ApiService] Artis/Lagu benar-benar asing di aset lokal. Memicu Global Safety Fallback.');
    return 'asset:lib/assets/songs/jb_sorry.mp3';
  }
}