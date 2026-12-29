"""Encode p23_reels / p23_road --shots=<dir> --record, or the p22 sample recording."""
import argparse
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / 'game/audio'
SOURCE = ROOT / 'game/art/story/script.gd'
TAKES = [('adopt', 18, 'town', 'sea'), ('eclipse', 19, 'boss', None), ('letters', 21, 'wild', 'wood')]


def encode(engine, frames, prefix):
    # Only mix the actual project tracks and the cues used by the in-game player.
    cues = SOURCE.read_text(encoding='utf-8').split('const CUES :=', 1)[1].strip()
    cues = json.loads(re.sub(r',\s*([}\]])', r'\1', cues))
    total = sum(row[1] for row in TAKES)
    if not all((frames / f'{i:05d}.jpg').is_file() for i in range(total * 30)):
        raise ValueError('Expected 1740 recorded game frames')
    args = [str(engine), '-hide_banner', '-loglevel', 'error', '-y', '-framerate', '30',
            '-start_number', '0', '-i', str(frames / '%05d.jpg')]
    filters, streams = [], []
    start = 0
    for key, seconds, theme, bed in TAKES:
        mixes = [(theme+'.ogg', 0, .55)]
        if bed:
            mixes.append((bed+'.ogg', 0, .41))
        for time, sound in cues[key]:
            mixes.append((sound+'.wav', time, .66))
        for file, time, volume in mixes:
            n = len(streams)+1
            if file.endswith('.ogg'):
                args += ['-stream_loop', '-1']
            args += ['-i', str(AUDIO/file)]
            chain = (f'[{n}:a]atrim=duration={seconds-time},asetpts=PTS-STARTPTS,'
                     f'aresample=48000,aformat=channel_layouts=stereo,volume={volume}')
            if file.endswith('.ogg'):
                chain += f',afade=t=in:d=0.3,afade=t=out:st={seconds-.32}:d=0.32'
                if key == 'eclipse':
                    chain += r",volume='if(lt(t,9.1),1,if(lt(t,9.6),(9.6-t)*2,if(lt(t,10.5),0,min(1,(t-10.5)*2))))':eval=frame"
            chain += f',adelay={round((start+time)*1000)}:all=1[a{n}]'
            filters.append(chain)
            streams.append(f'[a{n}]')
        start += seconds
    filters.append(''.join(streams) + f'amix=inputs={len(streams)}:normalize=0,alimiter=limit=0.93:level=false:latency=true[mix]')
    movie = str(prefix)+'-story.mp4'
    args += ['-filter_complex', ';'.join(filters), '-map', '0:v', '-map', '[mix]',
             '-force_key_frames', '0,18,37', '-t', str(total), '-c:v', 'libx264', '-preset', 'fast',
             '-pix_fmt', 'yuv420p', '-crf', '16', '-movflags', '+faststart', '-c:a', 'aac', '-b:a', '192k', movie]
    subprocess.run(args, check=True)
    start = 0
    for key, seconds, *_ in TAKES:
        subprocess.run([str(engine), '-loglevel', 'error', '-y', '-ss', str(start), '-i', movie, '-t',
                        str(seconds), '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-preset', 'fast', '-crf', '16',
                        '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', f'{prefix}-{key}.mp4'], check=True)
        start += seconds


def compile_story(engine, frames, prefix):
    """Encode the game's timing sheet and local audio, with seekable MP4 chapters."""
    takes = json.loads((frames / 'takes.json').read_text(encoding='utf-8'))
    returning = (len(takes)>2 and [t['id'] for t in takes[-2:]] == ['ninth', 'bread'])
    if (not returning and len(takes) not in (12, 24)) or len({take['id'] for take in takes}) != len(takes):
        raise ValueError('Expected a complete sequence of 12 films or 24 map events')
    cursor = 0
    for take in takes:
        take['start'] = cursor
        cursor += int(take['seconds'])
    if not all((frames / f'{i:05d}.jpg').is_file() for i in range(cursor * 30)):
        raise ValueError(f'Missing frames in {frames}, expected {cursor * 30}')
    base = [str(engine), '-hide_banner', '-loglevel', 'error', '-y']
    # One short audio pass per location keeps Windows command lines small.
    # Continue matching background tracks across adjacent stops.
    offsets = {}
    for take in takes:
        duration, key = int(take['seconds']), take['id']
        inputs, filters, streams = [], [], []
        music = {name: offsets.get(name, 0) for name in take['tracks'] if name}
        sounds = [(name, 0, vol, True)
                  for name, vol in zip(take['tracks'], (.55, .41)) if name]
        sounds += [(s, t, .66, False) for t, s in take['cues']]
        for n, (name, time, volume, loop) in enumerate(sounds):
            if loop:
                inputs += ['-stream_loop', '-1']
            inputs += ['-i', str(AUDIO / (name + ('.ogg' if loop else '.wav')))]
            chain = (f'[{n}:a]atrim=start={music.get(name, 0)}:duration={duration-time},asetpts=PTS-STARTPTS,'
                     f'aresample=48000,aformat=channel_layouts=stereo,volume={volume}')
            if loop:
                chain += f',afade=t=in:d=0.18,afade=t=out:st={duration-.25}:d=0.25'
                if key == 'eclipse':
                    chain += ",volume='if(lt(t,9.1),1,if(lt(t,9.6),(9.6-t)*2,if(lt(t,10.5),0,min(1,(t-10.5)*2))))':eval=frame"
            filters.append(chain + f',adelay={round(time*1000)}:all=1[a{n}]')
            streams.append(f'[a{n}]')
        offsets = {name: off + duration for name, off in music.items()}
        filters.append(''.join(streams) + f'amix=inputs={len(streams)}:normalize=0,'
                       'alimiter=limit=0.93:level=false:latency=true,apad[mix]')
        subprocess.run(base + inputs + ['-filter_complex', ';'.join(filters), '-map', '[mix]',
                       '-t', str(duration), '-ar', '48000', '-ac', '2', '-c:a', 'pcm_s16le',
                       str(frames / (key+'.wav'))], check=True)

    def mux(playlist, suffix):
        position = 0
        chapters = [';FFMETADATA1']
        sounds, keys, select = [], [], []
        for take in playlist:
            start, length = take['start'], int(take['seconds'])
            select.append(f'between(n,{start*30},{(start+length)*30-1})')
            keys.append(str(position))
            sounds.append("file '" + take['id'] + ".wav'")
            chapters += ['[CHAPTER]', 'TIMEBASE=1/1000', f'START={position*1000}',
                         f'END={(position+length)*1000}', 'title='+take['title']]
            position += length
        meta, mix = frames/'chapter.txt', frames/'mix.ffconcat'
        meta.write_text('\n'.join(chapters)+'\n', encoding='utf-8')
        mix.write_text('\n'.join(sounds)+'\n', encoding='utf-8')
        video = ['-framerate', '30', '-start_number', '0', '-i', str(frames/'%05d.jpg'),
                 '-f', 'concat', '-safe', '0', '-i', str(mix), '-f', 'ffmetadata', '-i', str(meta),
                 '-map', '0:v', '-map', '1:a', '-map_chapters', '2']
        if position != cursor:
            video += ['-vf', "select='"+'+'.join(select)+"',setpts=N/(30*TB)"]
        output = str(prefix)+suffix+'.mp4'
        subprocess.run(base + video + ['-force_key_frames', ','.join(keys), '-t', str(position),
                       '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-preset', 'fast', '-crf', '16',
                       '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', output], check=True)
        print(f'{output}: {len(playlist)} chapters, {position}s')

    if returning:
        mux(takes[:-2], '-preview')
        mux(takes[-2:], '-stories')
    elif len(takes) == 12:
        mux(takes, '-full')
        mux([row for row in takes if row['id'] not in {clip[0] for clip in TAKES}], '-new')
    else:
        mux(takes, '-road')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('frames', type=Path)
    cli.add_argument('--ffmpeg', default='ffmpeg')
    cli.add_argument('--prefix', type=Path, default=ROOT/'build'/'Hailing-v0.2.15')
    options = cli.parse_args()
    func = compile_story if (options.frames / 'takes.json').exists() else encode
    func(options.ffmpeg, options.frames, options.prefix)
