import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:noxtune/models/song_model.dart';
import 'package:noxtune/services/api_service.dart';
import 'package:noxtune/providers/song_provider.dart';
import 'package:noxtune/pages/player_page.dart'; 

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  
  List<SongModel> _trendingSongs = [];
  List<SongModel> _recommendations = [];
  
  bool _isLoadingHome = true;

  @override
  void initState() {
    super.initState();
    _loadHomeContent();
  }

  Future<void> _loadHomeContent() async {
    setState(() => _isLoadingHome = true);
    try {
      final results1 = await ApiService.searchSongs("Hearts2Hearts");
      final results2 = await ApiService.searchSongs("Justin Bieber");
      final results3 = await ApiService.searchSongs("aespa");
      final results4 = await ApiService.searchSongs("billie eilish");

      setState(() {
        _trendingSongs = [...results1, ...results3]; 
        _recommendations = [...results2, ...results4, ...results1.reversed]; 
        _isLoadingHome = false;
      });
    } catch (e) {
      debugPrint("Gagal load home: $e");
      setState(() => _isLoadingHome = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final songProvider = Provider.of<SongProvider>(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: [
              RefreshIndicator(
                onRefresh: _loadHomeContent,
                color: Colors.pinkAccent,
                backgroundColor: const Color.fromRGBO(33, 33, 33, 1),
                child: _buildHomeDashboard(songProvider),
              ),
              _buildSearchInterface(songProvider),
              _buildLibraryInterface(songProvider), 
            ],
          ),
          if (songProvider.currentSong != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildMiniPlayer(songProvider),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHomeDashboard(SongProvider songProvider) {
    if (_isLoadingHome && _trendingSongs.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Colors.pinkAccent));
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverAppBar(
          backgroundColor: Colors.black,
          floating: true,
          title: const Text("Noxtune", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 26, color: Colors.pinkAccent)),
          actions: [
            IconButton(
              icon: const Icon(Icons.history, color: Colors.white), 
              onPressed: () => _showHistoryBottomSheet(context, songProvider),
            ),
            // REVISI: Menghubungkan button setting ke halaman SettingsPage baru
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: Colors.white), 
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsPage()),
                );
              },
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle("Baru Saja Dirilis"),
              _buildHorizontalGrid(_trendingSongs),
              const SizedBox(height: 20),
              _buildSectionTitle("Rekomendasi Untukmu"),
              _buildVerticalList(_recommendations), 
              const SizedBox(height: 120),
            ],
          ),
        ),
      ],
    );
  }

  void _showHistoryBottomSheet(BuildContext context, SongProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color.fromRGBO(24, 24, 24, 1),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final history = provider.historySongs;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Text(
                  "Baru-baru ini didengar",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(color: Colors.white10, height: 1),
              Expanded(
                child: history.isEmpty
                    ? const Center(
                        child: Text(
                          "Belum ada riwayat pemutaran.",
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        itemCount: history.length,
                        itemBuilder: (context, index) {
                          final song = history[index];
                          return ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                song.albumArtUrl,
                                width: 40,
                                height: 40,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Container(color: Colors.white10, width: 40, height: 40),
                              ),
                            ),
                            title: Text(song.title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(song.artist, style: const TextStyle(color: Colors.grey, fontSize: 12), maxLines: 1),
                            onTap: () {
                              Navigator.pop(context); 
                              provider.playSong(song, queueContext: history);
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const PlayerPage()),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHorizontalGrid(List<SongModel> songs) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final song = songs[index];
          return GestureDetector(
            onTap: () {
              context.read<SongProvider>().playSong(song, queueContext: songs);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PlayerPage()),
              );
            },
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.network(
                        song.albumArtUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(
                          color: const Color.fromRGBO(33, 33, 33, 1),
                          child: const Icon(Icons.music_note, color: Colors.white24),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      song.title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    song.artist,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                    maxLines: 1,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVerticalList(List<SongModel> songs) {
    return ListView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: songs.length,
      itemBuilder: (context, index) => _buildSongTile(songs[index], songs),
    );
  }

  Widget _buildLibraryInterface(SongProvider provider) {
    final favorites = provider.favoriteSongs;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Text(
              "Library Musik",
              style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: favorites.isEmpty
                ? const Center(
                    child: Text(
                      "Belum ada lagu favorit.",
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: favorites.length,
                    itemBuilder: (context, index) {
                      final song = favorites[index];
                      return Dismissible(
                        key: Key(song.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.redAccent,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (direction) {
                          provider.toggleFavorite(song);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("${song.title} dihapus dari favorit")),
                          );
                        },
                        child: _buildSongTile(song, favorites),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildSongTile(SongModel song, List<SongModel> contextList) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          song.albumArtUrl, 
          width: 50, 
          height: 50, 
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => Container(color: const Color.fromRGBO(33, 33, 33, 1), width: 50, height: 50),
        ),
      ),
      title: Text(song.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
      subtitle: Text(song.artist, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      onTap: () {
        context.read<SongProvider>().playSong(song, queueContext: contextList);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PlayerPage()),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildSearchInterface(SongProvider provider) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Cari lagu...",
                prefixIcon: const Icon(Icons.search, color: Colors.white),
                filled: true,
                fillColor: const Color.fromRGBO(33, 33, 33, 1),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
              onSubmitted: (q) => provider.search(q),
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
                : ListView.builder(
                    itemCount: provider.searchedSongs.length,
                    itemBuilder: (context, index) => _buildSongTile(provider.searchedSongs[index], provider.searchedSongs),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniPlayer(SongProvider provider) {
    final song = provider.currentSong!;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PlayerPage()),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(33, 33, 33, 1),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10)],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(song.albumArtUrl, width: 45, height: 45, fit: BoxFit.cover),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(song.artist, style: const TextStyle(color: Colors.grey, fontSize: 12), maxLines: 1),
                ],
              ),
            ),
            if (provider.isBuffering)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.pinkAccent)),
              )
            else
              IconButton(
                icon: Icon(provider.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white),
                onPressed: () => provider.togglePlay(),
              ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 20),
              onPressed: () => provider.stop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      backgroundColor: Colors.black,
      selectedItemColor: Colors.pinkAccent,
      unselectedItemColor: Colors.grey,
      onTap: (index) => setState(() => _currentIndex = index),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "Home"),
        BottomNavigationBarItem(icon: Icon(Icons.search), label: "Search"),
        BottomNavigationBarItem(icon: Icon(Icons.library_music), label: "Library"),
      ],
    );
  }
}

// --- REVISI NEW WIDGET: SETTINGS PAGE IMPLEMENTATION ---
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text("Pengaturan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<SongProvider>(
        builder: (context, provider, child) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const SizedBox(height: 10),
              _buildSectionHeader("Aktivitas & Riwayat"),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.clear_all, color: Colors.pinkAccent),
                title: const Text("Hapus Riwayat Putar", style: TextStyle(color: Colors.white)),
                subtitle: const Text("Membersihkan daftar 'Baru saja didengar'", style: TextStyle(color: Colors.grey, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.white30),
                onTap: () {
                  // Aksi untuk clear list history di dalam provider memory
                  provider.historySongs.clear();
                  // Trigger UI update secara manual karena list internal dibersihkan langsung
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Riwayat pemutaran berhasil dibersihkan!"),
                      backgroundColor: Color.fromRGBO(33, 33, 33, 1),
                    ),
                  );
                },
              ),
              const Divider(color: Colors.white10),
              
              _buildSectionHeader("Informasi Aplikasi"),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.library_music_outlined, color: Colors.pinkAccent),
                title: const Text("Total Koleksi Favorit", style: TextStyle(color: Colors.white)),
                trailing: Text(
                  "${provider.favoriteSongs.length} Lagu",
                  style: const TextStyle(color: Colors.pinkAccent, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.storage_outlined, color: Colors.pinkAccent),
                title: const Text("Audio Cache", style: TextStyle(color: Colors.white)),
                trailing: const Text("24.5 MB", style: TextStyle(color: Colors.grey)),
              ),
              const Divider(color: Colors.white10),

              _buildSectionHeader("Tentang Pengembang"),
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color.fromRGBO(18, 18, 18, 1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Noxtune v1.0.0",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Aplikasi pemutaran musik digital modern berbasis Flutter hybrid streaming architecture.",
                      style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.pinkAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            "Developer Mode",
                            style: TextStyle(color: Colors.pinkAccent, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        title,
        style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5),
      ),
    );
  }
}