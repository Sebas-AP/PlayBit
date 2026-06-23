import '../models/song_model.dart';

final List<SongModel> kMockOnlineSongs = [
  SongModel(
    id: 'online_1',
    title: 'Cyberpunk Grid',
    artist: 'Vector Runner',
    album: 'Retro Future',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    isLocal: false,
    durationMs: 372000,
    albumArtUrl: 'https://images.unsplash.com/photo-1508700115892-45ecd05ae2ad?w=400',
    lyrics: '''[00:00] (Synth Intro)
[00:15] Driving down the neon highway
[00:23] Grid lines glowing in the night
[00:30] Chrome exhaust and laser lasers
[00:38] Everything is looking bright
[00:45] We are vectors in the darkness
[00:52] Running code inside the line
[01:00] Digital horizon awaits us
[01:08] Outrun time!''',
  ),
  SongModel(
    id: 'online_2',
    title: 'Chiptune Mayhem',
    artist: 'Pixel Wizard',
    album: 'Level 1-1',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    isLocal: false,
    durationMs: 423000,
    albumArtUrl: 'https://images.unsplash.com/photo-1511512578047-dfb367046420?w=400',
    lyrics: '''[00:00] (8-Bit Intro)
[00:20] Jump the pits and collect the coins
[00:30] Watch the fireballs from below
[00:40] Grab the mushroom, feel the power
[00:50] Speed up now, here we go!
[01:05] Pixel wizard casting spells
[01:15] Square waves echoing in the hall
[01:25] Save the princess, beat the boss
[01:35] Game over!''',
  ),
  SongModel(
    id: 'online_3',
    title: 'Neon Horizon',
    artist: 'LaserHawk',
    album: 'Synthwave Sunset',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
    isLocal: false,
    durationMs: 344000,
    albumArtUrl: 'https://images.unsplash.com/photo-1550745165-9bc0b252726f?w=400',
    lyrics: '''[00:00] (Ambient Waves)
[00:18] Neon horizon fading fast
[00:28] Retro engines start to hum
[00:38] Summer breeze from the past
[00:48] Beat of the analog drum
[01:08] Ride into the purple sunset
[01:18] Hologram skies overhead
[01:28] A memory we won't forget
[01:38] Golden light on the dashboard spread''',
  ),
  SongModel(
    id: 'online_4',
    title: '8-Bit Dreams',
    artist: 'Gameboy Symphony',
    album: 'Retroactive',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
    isLocal: false,
    durationMs: 302000,
    albumArtUrl: 'https://images.unsplash.com/photo-1542751371-adc38448a05e?w=400',
    lyrics: '''[00:00] (Chiptune Arpeggio)
[00:10] Small screen green, pixels bright
[00:20] Cartridge dust we blow away
[00:30] Sitting under bedroom light
[00:40] Gaming all the night and day
[00:55] 8-bit dreams in stereo sound
[01:05] Retro rhythms spinning round''',
  ),
];

final List<SongModel> kMockLocalSongs = [
  SongModel(
    id: 'local_1',
    title: 'Outrun the Grid',
    artist: 'LaserHawk',
    album: 'Neon Nights',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
    isLocal: true,
    durationMs: 362000,
    albumArtUrl: 'https://images.unsplash.com/photo-1515462277126-270d878326e5?w=400',
    lyrics: '''[00:00] (Beat starts)
[00:12] Midnight street lights passing by
[00:24] Turn the volume all the way high
[00:36] Outrun the grid, break the code
[00:48] We are riding a lonely road
[01:10] Synthesizers screaming loud
[01:22] Lost inside a retro cloud''',
  ),
  SongModel(
    id: 'local_2',
    title: 'VHS Memories',
    artist: 'Tape Delay',
    album: 'Analog Dreams',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-6.mp3',
    isLocal: true,
    durationMs: 388000,
    albumArtUrl: 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?w=400',
    lyrics: '''[00:00] (Static tape hiss)
[00:15] Rewind the tape, watch the lines
[00:30] Static noise on the television
[00:45] Tracking signals out of time
[01:00] Blurred colors in our vision
[01:15] VHS memories decay
[01:30] Captured moments fade away''',
  ),
];
