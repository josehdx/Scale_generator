// [atomic:patch_stage_b]
import 'package:flutter/foundation.dart';
import 'package:flutter_midi_pro/flutter_midi_pro.dart';

import 'playback_scheduler.dart';

/// Centralized, thread-safe MIDI manager that prevents duplicate JNI initializations.
class MidiService {
  static final MidiService _instance = MidiService._internal();
  factory MidiService() => _instance;
  MidiService._internal();

  final MidiPro midiPro = MidiPro();
  int? _soundfontId;

  bool _isInitializing = false;
  bool _isReady = false;
  final Set<VoidCallback> _stopListeners = {};

  bool get isReady => _isReady && _soundfontId != null;
  int? get soundfontId => _soundfontId;

  void registerStopListener(VoidCallback listener) => _stopListeners.add(listener);
  void unregisterStopListener(VoidCallback listener) => _stopListeners.remove(listener);

  /// Stops active playback across other registered screens so two schedulers
  /// never drive the shared synthesizer concurrently.
  void stopAllPlayback({VoidCallback? except}) {
    for (final VoidCallback listener in List<VoidCallback>.of(_stopListeners)) {
      if (listener != except) listener();
    }
  }

  Future<void> init() async {
    if (_isReady || _isInitializing) return;
    _isInitializing = true;

    try {
      // Ensure iOS plays even when the hardware Ring/Silent switch is muted.
      try {
        await midiPro.configureAudioSession(
          category: AudioSessionCategory.playback,
          mixWithOthers: true,
        );
      } catch (_) {}

      if (!midiPro.isInitialized) {
        await midiPro.init(sampleRate: 48000, bufferSize: 256, polyphony: 64);
      }

      _soundfontId = await midiPro.loadSoundfontAsset(
        assetPath: 'assets/guitar.sf2',
        program: 27,
      );

      if (_soundfontId != null) {
        // Best-effort GM drumkit setup on MIDI channel 9 for GP Viewer drum tracks.
        try {
          await midiPro.selectInstrument(
            sfId: _soundfontId!,
            channel: 9,
            bank: 128,
            program: 0,
          );
        } catch (_) {}
        await configurePitchBendSensitivity();
      }

      _isReady = true;
      debugPrint('[MIDI_SERVICE] Native MIDI engine & SoundFont initialized successfully.');
    } catch (e) {
      debugPrint('[MIDI_SERVICE] Setup Error: $e');
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> configurePitchBendSensitivity() async {
    if (_soundfontId == null) return;

    // Configure pitch bend range to +/- 12 semitones across all 16 channels
    for (int ch = 0; ch < 16; ch++) {
      await midiPro.setPitchBendRange(
        sfId: _soundfontId!,
        channel: ch,
        semitones: 12,
      );
    }
  }

  // PERFORMANCE FIX: Removed 'Future' and 'await'. Fire and forget.
  void sendPitchBend(int value, {int channel = 0}) {
    if (!_isReady || _soundfontId == null) return;
    
    final int clamped = value.clamp(0, 16383);
    final int lsb = clamped & 0x7F;
    final int msb = (clamped >> 7) & 0x7F;
    
    midiPro.sendMidiEvent(
      status: 0xE0 | (channel & 0x0F),
      data1: lsb,
      data2: msb,
      sfId: _soundfontId!,
    );
  }

  // PERFORMANCE FIX: Synchronous reset
  void resetPitchBend({int channel = 0}) {
    sendPitchBend(8192, channel: channel);
  }

  void playNote({required int key, required int velocity, int channel = 0}) {
    if (_isReady && _soundfontId != null) {
      midiPro.playNote(key: key, velocity: velocity, channel: channel, sfId: _soundfontId!);
    }
  }

  void stopNote({required int key, int channel = 0}) {
    if (_isReady && _soundfontId != null) {
      midiPro.stopNote(key: key, channel: channel, sfId: _soundfontId!);
    }
  }

  /// CC 123 (All Notes Off) on one channel.
  void allNotesOff({int channel = 0}) {
    if (!_isReady || _soundfontId == null) return;
    midiPro.sendMidiEvent(
      status: 0xB0 | (channel & 0x0F),
      data1: 123,
      data2: 0,
      sfId: _soundfontId!,
    );
  }

  Future<void> selectInstrument(int program, {int channel = 0, int bank = 0}) async {
    if (_isReady && _soundfontId != null) {
      await midiPro.selectInstrument(
        sfId: _soundfontId!,
        channel: channel,
        bank: bank,
        program: program,
      );
      await midiPro.setPitchBendRange(
        sfId: _soundfontId!,
        channel: channel,
        semitones: 12,
      );
    }
  }
}

/// Adapts [MidiService] to the scheduler's [MidiSink].
class MidiServiceSink extends MidiSink {
  MidiServiceSink(this._service);
  final MidiService _service;

  @override
  void noteOn(int key, int velocity, int channel) =>
      _service.playNote(key: key, velocity: velocity, channel: channel);

  @override
  void noteOff(int key, int channel) => _service.stopNote(key: key, channel: channel);

  @override
  void pitchBend(int value, int channel) => _service.sendPitchBend(value, channel: channel);

  @override
  void allNotesOff(int channel) => _service.allNotesOff(channel: channel);
}