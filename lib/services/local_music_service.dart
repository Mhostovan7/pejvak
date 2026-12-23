import '../models/music_model.dart';

class LocalMusicService {
  Future<bool> requestPermission() async => true;
  Future<List<MusicModel>> fetchDeviceMusics() async => [];
}
