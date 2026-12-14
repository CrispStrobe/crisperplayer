# HLS fixtures

`packages/crisper_audio/test/fixtures/stereo_lc.aac` (synthetic, CC0-1.0) cut
into HLS segments by FFmpeg, as MPEG-TS and as fragmented MP4, without
re-encoding:

```
ffmpeg -i stereo_lc.aac -c copy -map_metadata -1 -f hls -hls_time 2 \
  -hls_list_size 0 -hls_segment_filename 'ts%d.ts' ts.m3u8
ffmpeg -i stereo_lc.aac -c copy -bsf:a aac_adtstoasc -map_metadata -1 -f hls \
  -hls_time 2 -hls_list_size 0 -hls_segment_type fmp4 \
  -hls_fmp4_init_filename init.mp4 -hls_segment_filename 'mp4%d.m4s' mp4.m3u8
```
