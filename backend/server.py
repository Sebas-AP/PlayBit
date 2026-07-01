import os
import sys
import json
import tempfile
import urllib.parse
from http.server import HTTPServer, BaseHTTPRequestHandler
from pathlib import Path
import yt_dlp

# Import the converter from mp3converter.py
from mp3converter import YouTubeSoundCloudToMP3Converter

class ApiRequestHandler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        # Suppress request logs to keep terminal clean
        pass

    def do_GET(self):
        parsed_url = urllib.parse.urlparse(self.path)
        path = parsed_url.path
        query = urllib.parse.parse_qs(parsed_url.query)

        if path == "/search":
            self.handle_search(query)
        elif path == "/stream":
            self.handle_stream(query)
        elif path == "/download":
            self.handle_download(query)
        else:
            self.send_response(404)
            self.end_headers()
            self.wfile.write(b"Not Found")

    def handle_search(self, query):
        q = query.get("q", [""])[0]
        if not q:
            self.send_json([])
            return

        results = []
        ydl_opts = {
            'quiet': True,
            'extract_flat': True,
            'skip_download': True,
            'nocheckcertificate': True,
        }

        # Check for cookies.txt
        cookies_path = Path(__file__).parent / "cookies.txt"
        if cookies_path.exists():
            ydl_opts['cookiefile'] = str(cookies_path)

        # 1. Search YouTube
        try:
            with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                yt_info = ydl.extract_info(f"ytsearch10:{q}", download=False)
                if yt_info and 'entries' in yt_info:
                    for entry in yt_info['entries']:
                        if not entry:
                            continue
                        song_id = f"youtube_{entry.get('id')}"
                        duration_s = entry.get('duration') or 0
                        results.append({
                            'id': song_id,
                            'title': entry.get('title') or 'Unknown YouTube Title',
                            'artist': entry.get('uploader') or 'Unknown YouTube Channel',
                            'album': 'YouTube Video',
                            'url': f"https://www.youtube.com/watch?v={entry.get('id')}",
                            'isLocal': False,
                            'durationMs': int(duration_s * 1000),
                            'albumArtUrl': entry.get('thumbnail') or f"https://img.youtube.com/vi/{entry.get('id')}/mqdefault.jpg",
                            'lyrics': f"YouTube Video URL: https://www.youtube.com/watch?v={entry.get('id')}"
                        })
        except Exception as e:
            print(f"Error searching YouTube: {e}", file=sys.stderr)

        # 2. Search SoundCloud
        try:
            with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                sc_info = ydl.extract_info(f"scsearch10:{q}", download=False)
                if sc_info and 'entries' in sc_info:
                    for entry in sc_info['entries']:
                        if not entry:
                            continue
                        # SoundCloud entry urls are direct webpage urls
                        url = entry.get('url') or entry.get('webpage_url')
                        if not url:
                            continue
                        song_id = f"soundcloud_{entry.get('id')}"
                        duration_s = entry.get('duration') or 0
                        results.append({
                            'id': song_id,
                            'title': entry.get('title') or 'Unknown SoundCloud Track',
                            'artist': entry.get('uploader') or 'Unknown SoundCloud Uploader',
                            'album': 'SoundCloud Track',
                            'url': url,
                            'isLocal': False,
                            'durationMs': int(duration_s * 1000),
                            'albumArtUrl': entry.get('thumbnail') or entry.get('artwork_url'),
                            'lyrics': f"SoundCloud Track URL: {url}"
                        })
        except Exception as e:
            print(f"Error searching SoundCloud: {e}", file=sys.stderr)

        self.send_json(results)

    def handle_stream(self, query):
        url = query.get("url", [""])[0]
        if not url:
            self.send_response(400)
            self.end_headers()
            self.wfile.write(b"Missing 'url' parameter")
            return

        ydl_opts = {
            'format': 'bestaudio/best',
            'quiet': True,
            'nocheckcertificate': True,
        }

        # Check for cookies.txt
        cookies_path = Path(__file__).parent / "cookies.txt"
        if cookies_path.exists():
            ydl_opts['cookiefile'] = str(cookies_path)

        try:
            with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                info = ydl.extract_info(url, download=False)
                stream_url = info.get('url')
                if stream_url:
                    # Redirect to direct audio streaming URL
                    self.send_response(302)
                    self.send_header('Location', stream_url)
                    self.end_headers()
                else:
                    self.send_response(500)
                    self.end_headers()
                    self.wfile.write(b"Could not extract streaming URL")
        except Exception as e:
            self.send_response(500)
            self.end_headers()
            self.wfile.write(f"Error: {e}".encode())

    def handle_download(self, query):
        url = query.get("url", [""])[0]
        if not url:
            self.send_response(400)
            self.end_headers()
            self.wfile.write(b"Missing 'url' parameter")
            return

        # Create a temporary directory for the download process
        with tempfile.TemporaryDirectory() as temp_dir:
            print(f"Downloading/converting in temp dir: {temp_dir}")
            converter = YouTubeSoundCloudToMP3Converter(output_dir=temp_dir)
            success = converter.download_and_convert(url)
            
            if success:
                # Find the created MP3 file in temp_dir
                mp3_files = list(Path(temp_dir).glob("*.mp3"))
                if mp3_files:
                    mp3_path = mp3_files[0]
                    self.send_response(200)
                    self.send_header('Content-Type', 'audio/mpeg')
                    self.send_header('Content-Length', str(mp3_path.stat().st_size))
                    self.send_header('Content-Disposition', f'attachment; filename="{urllib.parse.quote(mp3_path.name)}"')
                    self.end_headers()
                    
                    with open(mp3_path, 'rb') as f:
                        self.wfile.write(f.read())
                    return
            
            self.send_response(500)
            self.end_headers()
            self.wfile.write(b"Download/conversion failed")

    def send_json(self, data):
        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.end_headers()
        self.wfile.write(json.dumps(data).encode('utf-8'))

def run(port=8080):
    server_address = ('', port)
    httpd = HTTPServer(server_address, ApiRequestHandler)
    print(f"🚀 Python Music Search & Download Server running on port {port}")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()

if __name__ == '__main__':
    run()
