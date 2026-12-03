extends RefCounted
## Original synthesized sounds. Build short mono PCM streams once per scene,
## so round updates never synthesize samples on the frame a cue is played.

const SAMPLE_RATE := 16000
const BEAT_SECONDS := 0.375
const MELODY := [74, -1, 69, 72, 74, -1, 77, -1, 72, -1, 67, 69, 72, -1, 69, -1]
const BASS := [50, 53, 48, 45]

var music: AudioStreamWAV
var move: AudioStreamWAV
var ticks: Array[AudioStreamWAV] = []
var success: AudioStreamWAV
var failure: AudioStreamWAV


func _init() -> void:
	music = _make_music()
	move = _make_phrase([62, 69], 0.09)
	# Index zero represents one second left. The final tick is higher.
	ticks = [_make_phrase([84], 0.10), _make_phrase([79], 0.08),
		_make_phrase([76], 0.08)]
	success = _make_phrase([67, 71, 74], 0.105)
	failure = _make_phrase([62, 57], 0.16)


func _make_music() -> AudioStreamWAV:
	var beat_frames := roundi(BEAT_SECONDS * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(beat_frames * MELODY.size())
	for beat in MELODY.size():
		var note: int = MELODY[beat]
		if note >= 0:
			_mix_note(samples, beat * beat_frames, beat_frames, note, 0.34)
		if beat % 4 == 0:
			var bass_note: int = BASS[beat >> 2]
			_mix_note(samples, beat * beat_frames, beat_frames * 3, bass_note, 0.22)
	return _pcm_stream(samples, true)


func _make_phrase(notes: Array, note_seconds: float) -> AudioStreamWAV:
	var note_frames := roundi(note_seconds * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(notes.size() * note_frames)
	for index in notes.size():
		_mix_note(samples, index * note_frames, note_frames, notes[index], 0.68)
	return _pcm_stream(samples, false)


func _mix_note(samples: PackedFloat32Array, start: int, length: int,
		midi_note: int, gain: float) -> void:
	var frequency := 440.0 * pow(2.0, (midi_note - 69.0) / 12.0)
	var step := TAU * frequency / SAMPLE_RATE
	var attack := minf(SAMPLE_RATE * 0.008, length * 0.25)
	var release := minf(SAMPLE_RATE * 0.045, length * 0.4)
	for frame in length:
		var envelope := minf(1.0, frame / attack)
		envelope *= minf(1.0, (length - 1 - frame) / release)
		envelope *= exp(-2.0 * frame / length)
		var phase := step * frame
		var tone := 0.8 * sin(phase) + 0.2 * sin(phase * 2.0)
		samples[start + frame] += gain * envelope * tone


func _pcm_stream(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for index in samples.size():
		bytes.encode_s16(index * 2, roundi(clampf(samples[index], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples.size()
	return stream
