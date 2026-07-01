"""
YouTube, YouTube Music & SoundCloud to MP3 Converter
Downloads YouTube videos, YouTube Music tracks, and SoundCloud tracks, converting them to high-quality MP3 files (320kbps)
while preserving metadata such as title, artist, album, thumbnail, etc.
"""

import os
import sys
import re
from pathlib import Path
import yt_dlp
from mutagen.id3 import ID3, TIT2, TPE1, TALB, TDRC, APIC, error
from mutagen.mp3 import MP3
import requests
from urllib.parse import urlparse


class YouTubeSoundCloudToMP3Converter:
    def __init__(self, output_dir=None):
        """
        Initialize the converter
        
        Args:
            output_dir (str): Directory to save downloaded files. If None, uses Windows Music folder.
        """
        if output_dir is None:
            # Use Windows default Music folder
            music_folder = Path.home() / "Music"
        else:
            music_folder = Path(output_dir)
        
        self.output_dir = music_folder
        self.output_dir.mkdir(parents=True, exist_ok=True)
        print(f"📁 Output directory: {self.output_dir}")
        
    def is_valid_url(self, url):
        """
        Validate if the URL is a valid YouTube, YouTube Music, or SoundCloud URL
        
        Args:
            url (str): URL to validate
            
        Returns:
            bool: True if valid YouTube, YouTube Music, or SoundCloud URL, False otherwise
        """
        # YouTube URL patterns (including youtube.com, youtu.be, and music.youtube.com)
        youtube_regex = re.compile(
            r'(https?://)?(www\.)?(youtube|youtu|youtube-nocookie)\.(com|be)/'
            r'(watch\?v=|embed/|v/|.+\?v=)?([^&=%\?]{11})'
        )
        
        # YouTube Music URL patterns
        youtube_music_regex = re.compile(
            r'(https?://)?(www\.)?music\.youtube\.com/'
            r'(watch\?v=|playlist\?list=|channel/|browse/|.+\?v=)?([^&=%\?]{11}|[^&=%\?\/]+)'
        )
        
        # SoundCloud URL patterns
        soundcloud_regex = re.compile(
            r'(https?://)?(www\.)?soundcloud\.com/[\w\-\.]+'
        )
        
        return (youtube_regex.match(url) is not None or 
                youtube_music_regex.match(url) is not None or 
                soundcloud_regex.match(url) is not None)
    
    def sanitize_filename(self, filename):
        """
        Remove invalid characters from filename
        
        Args:
            filename (str): Original filename
            
        Returns:
            str: Sanitized filename
        """
        # Remove invalid characters for Windows/Unix filesystems
        invalid_chars = '<>:"/\\|?*'
        for char in invalid_chars:
            filename = filename.replace(char, '')
        
        # Remove extra spaces and limit length
        filename = re.sub(r'\s+', ' ', filename).strip()
        return filename[:200]  # Limit to 200 characters
    
    def download_thumbnail(self, thumbnail_url, output_path):
        """
        Download video thumbnail
        
        Args:
            thumbnail_url (str): URL of the thumbnail
            output_path (str): Path to save the thumbnail
            
        Returns:
            bytes: Thumbnail data or None if failed
        """
        try:
            response = requests.get(thumbnail_url, timeout=10)
            response.raise_for_status()
            return response.content
        except Exception as e:
            print(f"Warning: Could not download thumbnail: {e}")
            return None
    
    def add_metadata(self, mp3_path, video_info, thumbnail_data=None):
        """
        Add metadata to MP3 file
        
        Args:
            mp3_path (str): Path to the MP3 file
            video_info (dict): Video/track information from yt-dlp
            thumbnail_data (bytes): Thumbnail image data
        """
        try:
            # Load the MP3 file
            audio_file = MP3(mp3_path)
            
            # Add ID3 tags if they don't exist
            if audio_file.tags is None:
                audio_file.add_tags()
            
            # Add basic metadata - handle both YouTube and SoundCloud
            title = video_info.get('title', 'Unknown Title')
            artist = video_info.get('artist') or video_info.get('uploader', 'Unknown Artist')
            
            audio_file.tags.add(TIT2(encoding=3, text=title))
            audio_file.tags.add(TPE1(encoding=3, text=artist))
            
            # For SoundCloud, try to get album info, otherwise use song title
            album = video_info.get('album')
            if not album:
                if 'soundcloud.com' in video_info.get('webpage_url', ''):
                    album = title
                else:
                    album = title
            audio_file.tags.add(TALB(encoding=3, text=album))
            
            # Add upload date if available
            upload_date = video_info.get('upload_date')
            if upload_date:
                year = upload_date[:4]
                audio_file.tags.add(TDRC(encoding=3, text=year))
            
            # Add thumbnail as album art
            if thumbnail_data:
                audio_file.tags.add(
                    APIC(
                        encoding=3,  # UTF-8
                        mime='image/jpeg',  # JPEG image
                        type=3,  # Cover (front)
                        desc='Cover',
                        data=thumbnail_data
                    )
                )
            
            # Save the metadata
            audio_file.save()
            print("✓ Metadata added successfully")
            
        except Exception as e:
            print(f"Warning: Could not add metadata: {e}")
    
    def download_and_convert(self, url):
        """
        Download YouTube video or SoundCloud track and convert to MP3
        
        Args:
            url (str): YouTube or SoundCloud URL
            
        Returns:
            bool: True if successful, False otherwise
        """
        try:
            # Get the cookies.txt file path (same directory as this script)
            cookies_path = Path(__file__).parent / "cookies.txt"
            
            # For YouTube Music, try converting to regular YouTube URL first
            if 'music.youtube.com' in url:
                print("🎵 YouTube Music URL detected, attempting conversion...")
                # Extract video ID and convert to regular YouTube URL
                import urllib.parse as urlparse
                parsed_url = urlparse.urlparse(url)
                query_params = urlparse.parse_qs(parsed_url.query)
                
                if 'v' in query_params:
                    video_id = query_params['v'][0]
                    fallback_url = f"https://www.youtube.com/watch?v={video_id}"
                    print(f"🔄 Fallback URL: {fallback_url}")
                    # Try with regular YouTube URL first
                    result = self._attempt_download(fallback_url, cookies_path, use_fallback=True)
                    if result:
                        return result
                    print("🔄 Fallback failed, trying original URL with enhanced settings...")
            
            # Try with original URL
            return self._attempt_download(url, cookies_path, use_fallback=False)
                
        except Exception as e:
            print(f"❌ Error during download/conversion: {e}")
            return False

    def _attempt_download(self, url, cookies_path, use_fallback=False):
        """
        Attempt to download with specific configuration
        
        Args:
            url (str): URL to download
            cookies_path (Path): Path to cookies file
            use_fallback (bool): Whether to use fallback configuration
            
        Returns:
            bool: True if successful, False otherwise
        """
        try:
            # Configure yt-dlp options
            if use_fallback:
                # Simpler configuration for fallback
                ydl_opts = {
                    'format': 'bestaudio/best',
                    'outtmpl': str(self.output_dir / '%(title)s.%(ext)s'),
                    'postprocessors': [{
                        'key': 'FFmpegExtractAudio',
                        'preferredcodec': 'mp3',
                        'preferredquality': '320',
                    }],
                    'writeinfojson': False,
                    'writethumbnail': False,
                    'nocheckcertificate': True,
                }
            else:
                # Enhanced configuration for YouTube Music
                ydl_opts = {
                    'format': 'bestaudio/best',
                    'outtmpl': str(self.output_dir / '%(title)s.%(ext)s'),
                    'postprocessors': [{
                        'key': 'FFmpegExtractAudio',
                        'preferredcodec': 'mp3',
                        'preferredquality': '320',
                    }],
                    'writeinfojson': False,
                    'writethumbnail': False,
                    # Updated configuration for YouTube and YouTube Music
                    'extractor_args': {
                        'youtube': {
                            'player_client': ['web', 'ios', 'android_music'],
                            'player_skip': ['webpage'],
                            # Allow missing PO Token formats to avoid 403 errors
                            'formats': ['missing_pot'],
                            # Skip android client when cookies are present
                            'skip': ['dash', 'hls'] if cookies_path.exists() else [],
                        }
                    },
                    # Ignore SSL certificate errors
                    'nocheckcertificate': True,
                    # Use an updated user agent
                    'http_headers': {
                        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
                    },
                    # Additional options to handle YouTube Music
                    'age_limit': 99,
                    'youtube_include_dash_manifest': False,
                }

            # Add cookies if the file exists and we're not using fallback
            if cookies_path.exists() and not use_fallback:
                ydl_opts['cookiefile'] = str(cookies_path)
                print(f"🍪 Using cookies from: {cookies_path}")
            elif cookies_path.exists() and use_fallback:
                # For fallback, try without cookies first, then with cookies if needed
                print("🔄 Trying without cookies for better compatibility")
            else:
                print("⚠️  No cookies.txt found - age-restricted videos may not work")
            
            print("🔍 Extracting track information...")
            
            # Get video/track info first
            with yt_dlp.YoutubeDL({**ydl_opts, 'quiet': True}) as ydl:
                video_info = ydl.extract_info(url, download=False)
            
            print(f"🎵 Title: {video_info.get('title', 'Unknown')}")
            print(f"👤 Artist/Uploader: {video_info.get('uploader', 'Unknown')}")
            
            # Display duration if available
            duration = video_info.get('duration_string') or video_info.get('duration')
            if duration:
                if isinstance(duration, int):
                    mins, secs = divmod(duration, 60)
                    duration = f"{mins}:{secs:02d}"
                print(f"⏱️  Duration: {duration}")
            
            # Sanitize the filename
            title = self.sanitize_filename(video_info.get('title', 'Unknown'))
            mp3_filename = f"{title}.mp3"
            mp3_path = self.output_dir / mp3_filename
            
            # Download thumbnail
            thumbnail_data = None
            thumbnail_url = video_info.get('thumbnail')
            if thumbnail_url:
                print("🖼️  Downloading thumbnail...")
                thumbnail_data = self.download_thumbnail(thumbnail_url, None)
            
            print("⬬ Downloading audio...")
            
            # Download and convert with retry logic
            max_retries = 2
            for attempt in range(max_retries):
                try:
                    with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                        ydl.download([url])
                    break  # Success, exit retry loop
                except Exception as download_error:
                    if attempt < max_retries - 1:
                        print(f"⚠️  Download attempt {attempt + 1} failed: {download_error}")
                        print("🔄 Retrying with modified settings...")
                        # For retry, remove some problematic options
                        ydl_opts.pop('extractor_args', None)
                        if 'cookiefile' in ydl_opts:
                            ydl_opts.pop('cookiefile', None)
                            print("🔄 Retrying without cookies...")
                    else:
                        raise download_error
            
            # Find the downloaded MP3 file (yt-dlp might change the filename)
            possible_paths = list(self.output_dir.glob(f"{title}*.mp3"))
            if not possible_paths:
                # Try to find any recently created MP3 file
                possible_paths = list(self.output_dir.glob("*.mp3"))
                possible_paths.sort(key=lambda x: x.stat().st_mtime, reverse=True)
            
            if possible_paths:
                actual_mp3_path = possible_paths[0]
                print(f"🎵 Audio downloaded: {actual_mp3_path.name}")
                
                # Add metadata
                print("📝 Adding metadata...")
                self.add_metadata(str(actual_mp3_path), video_info, thumbnail_data)
                
                print(f"✅ Successfully converted to MP3: {actual_mp3_path}")
                return True
            else:
                print("❌ Error: Could not find the downloaded MP3 file")
                return False
                
        except Exception as e:
            if not use_fallback:
                print(f"⚠️  Error with enhanced settings: {e}")
            return False


def check_dependencies():
    """
    Check if required dependencies are installed
    """
    print("🔧 Checking dependencies...")
    
    # Check yt-dlp
    try:
        import yt_dlp
        print("✓ yt-dlp is installed")
    except ImportError:
        print("❌ yt-dlp not found. Install it with: pip install yt-dlp")
        return False
    
    # Check mutagen
    try:
        import mutagen
        print("✓ mutagen is installed")
    except ImportError:
        print("❌ mutagen not found. Install it with: pip install mutagen")
        return False
    
    # Check requests
    try:
        import requests
        print("✓ requests is installed")
    except ImportError:
        print("❌ requests not found. Install it with: pip install requests")
        return False
    
    # Check ffmpeg (yt-dlp will use it for conversion)
    import subprocess
    try:
        subprocess.run(['ffmpeg', '-version'], capture_output=True, check=True)
        print("✓ ffmpeg is available")
    except (subprocess.CalledProcessError, FileNotFoundError):
        print("⚠️  ffmpeg not found. Some features may not work.")
        print("   Download from: https://ffmpeg.org/download.html")
    
    return True


def main():
    """
    Main function to run the YouTube & SoundCloud to MP3 converter
    """
    print("🎵 YouTube, YouTube Music & SoundCloud to MP3 Converter (320kbps with metadata)")
    print("=" * 60)
    
    # Check dependencies
    if not check_dependencies():
        print("\n❌ Please install missing dependencies and try again.")
        return
    
    print()
    
    # Initialize converter
    converter = YouTubeSoundCloudToMP3Converter()
    
    while True:
        try:
            # Get URL from user
            url = input("🔗 Enter YouTube, YouTube Music, or SoundCloud URL (or 'quit' to exit): ").strip()
            
            if url.lower() in ['quit', 'exit', 'q']:
                print("👋 Goodbye!")
                break
            
            if not url:
                print("❌ Please enter a valid URL")
                continue
            
            # Validate URL
            if not converter.is_valid_url(url):
                print("❌ Invalid YouTube, YouTube Music, or SoundCloud URL. Please try again.")
                continue
            
            print(f"\n🚀 Processing: {url}")
            print("-" * 40)
            
            # Download and convert
            success = converter.download_and_convert(url)
            
            if success:
                print("🎉 Conversion completed successfully!")
            else:
                print("😞 Conversion failed. Please try again.")
            
            print("\n" + "=" * 60)
            
        except KeyboardInterrupt:
            print("\n\n⏹️  Process interrupted by user. Goodbye!")
            break
        except Exception as e:
            print(f"\n❌ Unexpected error: {e}")
            print("Please try again.\n")


if __name__ == "__main__":
    main()