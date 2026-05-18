import 'package:audio_video_progress_bar/audio_video_progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:noxtune/providers/song_provider.dart';
import 'package:noxtune/models/song_model.dart'; // Tetap biarkan ini ada

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final songProvider = context.watch<SongProvider>();
    // Menambahkan tipe data SongModel? secara eksplisit agar import tidak dianggap "unused"
    final SongModel? song = songProvider.currentSong;

    if (song == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0E0A),
        body: Center(child: Text("No Song Selected", style: TextStyle(color: Colors.white))),
      );
    }

    // Memantau status shuffle dan repeat dari Provider (jika ada di model logic lo)
    final bool isShuffle = songProvider.isShuffleEnabled; 
    final bool isRepeat = songProvider.isRepeatEnabled; // atau kustomisasi sesuai properti loop lo

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E0A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, size: 30, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "PLAYING FROM YOUR LIBRARY", 
              style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: Colors.white70)
            ),
            Text(
              "Liked Songs", 
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white), 
            onPressed: () {}
          )
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView( // Mencegah overflow vertikal di layar HP yang lebih kecil
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
            child: Column(
              children: [
                const SizedBox(height: 20), // Disesuaikan agar space tidak terlalu kaku
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      image: DecorationImage(
                        image: NetworkImage(song.albumArtUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            style: const TextStyle(
                              color: Colors.white, 
                              fontSize: 22, 
                              fontWeight: FontWeight.bold
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            song.artist,
                            style: TextStyle(color: Colors.grey[400], fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Love / Favorite button: gunakan provider untuk toggle dan state
                    IconButton(
                      iconSize: 28,
                      onPressed: () {
                        context.read<SongProvider>().toggleFavorite(song);
                      },
                      icon: Icon(
                        context.watch<SongProvider>().isFavorite(song) ? Icons.favorite : Icons.favorite_border,
                        color: context.watch<SongProvider>().isFavorite(song) ? Colors.pinkAccent : Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                // Progress Bar Stream
                StreamBuilder<Duration>(
                  stream: songProvider.positionStream,
                  builder: (context, snapshot) {
                    final position = snapshot.data ?? Duration.zero;
                    return StreamBuilder<Duration?>(
                      stream: songProvider.durationStream,
                      builder: (context, snapshot2) {
                        final duration = snapshot2.data ?? Duration.zero;
                        return ProgressBar(
                          progress: position,
                          total: duration,
                          buffered: Duration.zero,
                          onSeek: (duration) => songProvider.seek(duration),
                          baseBarColor: Colors.white24,
                          progressBarColor: Colors.white,
                          thumbColor: Colors.white,
                          barHeight: 4.0,
                          thumbRadius: 6.0,
                          timeLabelTextStyle: const TextStyle(color: Colors.grey, fontSize: 12),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 20),
                // REVISI UTAMA: Menggunakan spaceEvenly dan Flexible agar kontrol tidak overflow ke kanan
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // BUTTON SHUFFLE
                    Flexible(
                      child: IconButton(
                        icon: Icon(
                          Icons.shuffle, 
                          color: isShuffle ? Colors.green : Colors.grey
                        ), 
                        onPressed: () {
                          songProvider.toggleShuffle();
                        },
                      ),
                    ),
                    
                    // BUTTON PREVIOUS
                    Flexible(
                      child: IconButton(
                        icon: const Icon(Icons.skip_previous, size: 35, color: Colors.white), 
                        onPressed: () {
                          songProvider.skipToPrevious();
                        },
                      ),
                    ),
                    
                    // BUTTON PLAY / PAUSE
                    GestureDetector(
                      onTap: () => songProvider.togglePlay(),
                      child: Container(
                        height: 65,
                        width: 65,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Icon(
                          songProvider.isPlaying ? Icons.pause : Icons.play_arrow,
                          size: 35,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    
                    // BUTTON NEXT
                    Flexible(
                      child: IconButton(
                        icon: const Icon(Icons.skip_next, size: 35, color: Colors.white), 
                        onPressed: () {
                          songProvider.skipToNext();
                        },
                      ),
                    ),
                    
                    // BUTTON REPEAT
                    Flexible(
                      child: IconButton(
                        icon: Icon(
                          Icons.repeat, 
                          color: isRepeat ? Colors.green : Colors.grey
                        ), 
                        onPressed: () {
                          songProvider.toggleRepeat();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}