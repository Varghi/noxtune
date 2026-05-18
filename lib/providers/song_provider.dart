import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:noxtune/models/song_model.dart';
import 'package:noxtune/services/api_service.dart';

class SongProvider with ChangeNotifier {
  // --- Mesin Audio ---
  final AudioPlayer _audioPlayer = AudioPlayer();

  // --- State Pencarian ---
  List<SongModel> _searchedSongs = <SongModel>[];
  bool _isLoading = false;
  String _errorMessage = '';

  // --- State Pemutar Musik Ala Spotify ---
  SongModel? _currentSong;
  List<SongModel> _manualQueue = []; 
  int _currentQueueIndex = -1; 
  
  bool _isPlaying = false;
  bool _isBuffering = false;

  // --- State Kontrol Player ---
  bool _isShuffleEnabled = false;
  bool _isRepeatEnabled = false;

  // --- State Lagu Favorit (Library) ---
  final List<SongModel> _favoriteSongs = <SongModel>[];

  // --- State Riwayat Lagu (History) ---
  final List<SongModel> _historySongs = <SongModel>[];

  // --- Getters ---
  List<SongModel> get searchedSongs => _searchedSongs;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;
  
  SongModel? get currentSong => _currentSong;
  List<SongModel> get manualQueue => _manualQueue;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  
  bool get isShuffleEnabled => _isShuffleEnabled;
  bool get isRepeatEnabled => _isRepeatEnabled;

  List<SongModel> get favoriteSongs => _favoriteSongs;
  List<SongModel> get historySongs => _historySongs;

  // --- Stream Getters untuk UI Progress Bar ---
  Stream<Duration> get positionStream => _audioPlayer.positionStream;
  Stream<Duration?> get durationStream => _audioPlayer.durationStream;
  Stream<Duration> get bufferedPositionStream => _audioPlayer.bufferedPositionStream;

  SongProvider() {
    _audioPlayer.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      final processingState = state.processingState;
      
      _isBuffering = processingState == ProcessingState.buffering ||
                     processingState == ProcessingState.loading;
      
      if (processingState == ProcessingState.completed) {
        if (_isRepeatEnabled && _currentSong != null) {
          _audioPlayer.seek(Duration.zero);
          _audioPlayer.play();
        } else {
          skipToNext();
        }
      }
      notifyListeners();
    }, onError: (Object e) {
      debugPrint('[SongProvider] Stream Error: $e');
    });
  }

  // --- Fungsi Manajemen Favorit ---
  void toggleFavorite(SongModel song) {
    final index = _favoriteSongs.indexWhere((element) => element.id == song.id);
    if (index >= 0) {
      _favoriteSongs.removeAt(index);
      debugPrint('[SongProvider] Dihapus dari favorit: ${song.title}');
    } else {
      _favoriteSongs.add(song);
      debugPrint('[SongProvider] Ditambahkan ke favorit: ${song.title}');
    }
    notifyListeners();
  }

  bool isFavorite(SongModel song) {
    return _favoriteSongs.any((element) => element.id == song.id);
  }

  // --- Fungsi Pemutar Musik ---
  Future<void> playSong(SongModel song, {List<SongModel>? queueContext}) async {
    if (_currentSong?.id == song.id) {
      togglePlay();
      return;
    }

    _isBuffering = true;
    _errorMessage = '';
    _currentSong = song;
    
    if (queueContext != null && queueContext.isNotEmpty) {
      _manualQueue = List<SongModel>.from(queueContext);
      _currentQueueIndex = _manualQueue.indexWhere((element) => element.id == song.id);
      if (_currentQueueIndex == -1) {
        _manualQueue.insert(0, song);
        _currentQueueIndex = 0;
      }
    } else {
      _manualQueue = [song];
      _currentQueueIndex = 0;
    }
    
    notifyListeners();
    await _executePlay(song);
  }

  void addToQueue(SongModel song) {
    _manualQueue.add(song);
    notifyListeners();
  }

  Future<void> skipToNext() async {
    if (_manualQueue.isEmpty) {
      debugPrint('[SongProvider] Antrean kosong.');
      return;
    }

    if (_isShuffleEnabled) {
      final javaRandom = DateTime.now().millisecondsSinceEpoch;
      final randomIndex = (javaRandom % _manualQueue.length).abs();
      _currentQueueIndex = randomIndex;
    } else {
      if (_currentQueueIndex >= _manualQueue.length - 1) {
        debugPrint('[SongProvider] Antrean manual habis.');
        await _audioPlayer.stop();
        _isPlaying = false;
        notifyListeners();
        return;
      }
      _currentQueueIndex++;
    }

    _currentSong = _manualQueue[_currentQueueIndex];
    _isBuffering = true;
    notifyListeners();

    try {
      await _executePlay(_currentSong!);
    } catch (e) {
      skipToNext();
    }
  }

  Future<void> skipToPrevious() async {
    if (_audioPlayer.position.inSeconds > 3) {
      await _audioPlayer.seek(Duration.zero);
      return;
    }

    if (_manualQueue.isEmpty || _currentQueueIndex <= 0) {
      debugPrint('[SongProvider] Tidak ada lagu sebelumnya di dalam antrean.');
      return;
    }

    _currentQueueIndex--;
    _currentSong = _manualQueue[_currentQueueIndex];
    _isBuffering = true;
    notifyListeners();

    try {
      await _executePlay(_currentSong!);
    } catch (e) {
      skipToPrevious();
    }
  }

  void toggleShuffle() {
    _isShuffleEnabled = !_isShuffleEnabled;
    notifyListeners();
  }

  void toggleRepeat() {
    _isRepeatEnabled = !_isRepeatEnabled;
    notifyListeners();
  }

  Future<void> _executePlay(SongModel song) async {
    try {
      _historySongs.removeWhere((element) => element.id == song.id);
      _historySongs.insert(0, song);
      notifyListeners();

      final dynamic rawSong = song;
      String artistName = 'Unknown Artist';

      try {
        if (rawSong.artist != null) {
          artistName = rawSong.artist.toString();
        } else if (rawSong.artists != null) {
          final dynamic artistsData = rawSong.artists;
          if (artistsData is List && artistsData.isNotEmpty) {
            final firstArtist = artistsData.first;
            if (firstArtist is Map) {
              artistName = firstArtist['name']?.toString() ?? 'Unknown Artist';
            } else {
              artistName = firstArtist.name?.toString() ?? firstArtist.toString();
            }
          } else {
            artistName = artistsData.toString();
          }
        }
      } catch (innerError) {
        debugPrint('[SongProvider] Gagal memparsing field artis: $innerError');
      }
          
      final String songTitle = song.title;
      
      // Memanggil ApiService untuk mendapatkan URL streaming asset lokal / fallback hybrid
      final streamUrl = await ApiService.getStreamUrl(song.id, artistName, songTitle);

      if (streamUrl != null && streamUrl.isNotEmpty) {
        if (streamUrl.startsWith('asset:///') || streamUrl.startsWith('asset:')) {
          String cleanAssetPath = streamUrl.replaceFirst('asset:///', '').replaceFirst('asset:', '');
          await _audioPlayer.setAudioSource(AudioSource.asset(cleanAssetPath));
        } else {
          await _audioPlayer.setAudioSource(
            AudioSource.uri(
              Uri.parse(streamUrl.trim()),
              headers: {
                'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
                'Accept': '*/*',
                'Connection': 'keep-alive',
              },
            ),
          );
        }
        await _audioPlayer.play();
      } else {
        throw Exception("Gagal mengekstrak URL streaming yang valid.");
      }
    } catch (e) {
      _isBuffering = false;
      _isPlaying = false;
      notifyListeners();
      rethrow;
    }
  }

  void seek(Duration position) => _audioPlayer.seek(position);

  void togglePlay() {
    if (_audioPlayer.playing) {
      _audioPlayer.pause();
    } else {
      _audioPlayer.play();
    }
  }

  void stop() {
    _audioPlayer.stop();
    _currentSong = null;
    _manualQueue.clear();
    _currentQueueIndex = -1;
    notifyListeners();
  }

  Future<void> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      _searchedSongs = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _searchedSongs = await ApiService.searchSongs(q);
    } catch (e) {
      _errorMessage = "Pencarian gagal, periksa koneksi internet.";
      _searchedSongs = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose(); 
    super.dispose();
  }
}