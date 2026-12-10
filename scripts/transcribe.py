import sys
from faster_whisper import WhisperModel

model = WhisperModel(
    "base.en",
    device="cpu",
    compute_type="int8",
    local_files_only=True
)

audio_path = sys.argv[1]

segments, info = model.transcribe(
    audio_path,
    language="en",
    beam_size=5,
    vad_filter=True,
    vad_parameters=dict(
        threshold=0.6,
        min_speech_duration_ms=300,
        min_silence_duration_ms=500
    ),
    no_speech_threshold=0.5,
    condition_on_previous_text=False
)

text = " ".join(
    segment.text.strip()
    for segment in segments
    if segment.no_speech_prob < 0.5
)

print(text)