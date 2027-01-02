import Foundation
import AVFoundation
import os

/// 100% offline, copyright-clean native audio engine:
/// - Polyphonic zero-latency mechanical switch sound playback via AVAudioEngine + procedurally synthesized PCM buffers
/// - Zero external audio files, zero third-party voice scraping APIs
/// - Native macOS / iPadOS AVSpeechSynthesizer with cached Enhanced/Premium system voices
/// - Auto-pauses AVAudioEngine after 8 seconds of inactivity for near-zero idle CPU & energy impact
final class SoundManager: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = SoundManager()

    private let engine = AVAudioEngine()
    private var playerPool: [AVAudioPlayerNode] = []
    private var pitchNodes: [AVAudioUnitTimePitch] = []
    private var poolCursor = 0
    private var engineReady = false
    private var mixerFormat: AVAudioFormat?

    private var pcmBuffers: [String: AVAudioPCMBuffer] = [:]
    private let bufferLock = NSLock()
    private let synthQueue = DispatchQueue(label: "me.datashowme.fountype.sound.synth", qos: .userInitiated)
    private let signposter = OSSignposter(subsystem: "me.datashowme.fountype.macos", category: "Audio")
    private var idlePauseWorkItem: DispatchWorkItem?

    private static let voiceCacheLock = NSLock()
    private static var cachedSystemVoices: [AccentType: AVSpeechSynthesisVoice] = [:]

    private let synthesizer = AVSpeechSynthesizer()
    private var playbackSessionId = 0
    private var activeTask: Task<Void, Never>?
    private var speechContinuation: CheckedContinuation<Void, Never>?

    private static let noveltyVoiceBlocklist = [
        "albert", "bad news", "bahh", "bells", "boing", "bubbles", "cellos",
        "deranged", "fred", "good news", "hysterical", "jester", "junior",
        "kathy", "organ", "princess", "ralph", "superstar", "trinoids",
        "whisper", "wobble", "zarvox", "eddy", "flo", "grandma", "grandpa",
        "reed", "rocko", "sandy", "shelley"
    ]

    private static let preferredUSVoices = [
        "ava (premium)", "samantha (enhanced)", "ava (enhanced)", "allison (enhanced)",
        "zoe (premium)", "samantha", "ava", "allison", "nicky", "alex", "aaron"
    ]

    private static let preferredUKVoices = [
        "daniel (enhanced)", "serena (enhanced)", "kate (enhanced)", "stephanie (enhanced)",
        "daniel", "serena", "kate", "martha", "arthur", "oliver"
    ]

    override init() {
        super.init()
        synthesizer.delegate = self
        setupAudioEngine()
        preloadDefaultSamples()
    }

    private func setupAudioEngine() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif

        let mixer = engine.mainMixerNode
        let format = mixer.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { return }
        self.mixerFormat = format

        for _ in 0..<8 {
            let player = AVAudioPlayerNode()
            let pitch = AVAudioUnitTimePitch()
            engine.attach(player)
            engine.attach(pitch)
            engine.connect(player, to: pitch, format: format)
            engine.connect(pitch, to: mixer, format: format)
            playerPool.append(player)
            pitchNodes.append(pitch)
        }
        // Prepare graph without starting CoreAudio I/O at launch; engine starts lazily on first keystroke
        // and auto-pauses after 8s of inactivity for near-zero idle CPU & energy impact.
        engine.prepare()
        engineReady = true
    }

    private func ensureEngineRunning() {
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        if !engine.isRunning {
            do {
                try engine.start()
                engineReady = true
            } catch {
                engineReady = false
            }
        }
        scheduleIdleEnginePause()
    }

    private func scheduleIdleEnginePause() {
        idlePauseWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if self.engine.isRunning {
                for player in self.playerPool where player.isPlaying {
                    player.stop()
                }
                self.engine.pause()
            }
        }
        idlePauseWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 8.0, execute: work)
    }

    private func cachedBuffer(for key: String) -> AVAudioPCMBuffer? {
        bufferLock.lock()
        defer { bufferLock.unlock() }
        return pcmBuffers[key]
    }

    private func storeBuffer(_ buffer: AVAudioPCMBuffer, for key: String) {
        bufferLock.lock()
        pcmBuffers[key] = buffer
        bufferLock.unlock()
    }

    private func preloadDefaultSamples() {
        preloadKeySoundProfile(.tactileBrown)
    }

    func preloadKeySoundProfile(_ profile: KeySoundProfile) {
        synthQueue.async { [weak self] in
            _ = self?.synthesizeKeyBuffer(profile: profile)
            _ = self?.synthesizeErrorBuffer()
            _ = self?.synthesizeSuccessBuffer()
        }
    }

    // MARK: - Original Procedural Acoustic Synthesis (Zero Third-Party Audio Assets)

    private struct SwitchAcousticSpec {
        let duration: Double
        let bodyFreq: Double
        let housingFreq: Double
        let clickFreq: Double
        let clickGain: Double
        let clickDelaySec: Double
        let bodyDecay: Double
        let noiseDecay: Double
        let noiseGain: Double
        let masterGain: Double
    }

    private func spec(for profile: KeySoundProfile) -> SwitchAcousticSpec {
        switch profile {
        case .tactileBrown:
            return SwitchAcousticSpec(
                duration: 0.048, bodyFreq: 215, housingFreq: 540, clickFreq: 2200,
                clickGain: 0.24, clickDelaySec: 0.0022, bodyDecay: 65, noiseDecay: 190,
                noiseGain: 0.26, masterGain: 0.85
            )
        case .mahjongStone:
            return SwitchAcousticSpec(
                duration: 0.055, bodyFreq: 310, housingFreq: 780, clickFreq: 1650,
                clickGain: 0.20, clickDelaySec: 0.0015, bodyDecay: 52, noiseDecay: 150,
                noiseGain: 0.22, masterGain: 0.88
            )
        case .deepLinear:
            return SwitchAcousticSpec(
                duration: 0.058, bodyFreq: 155, housingFreq: 360, clickFreq: 1100,
                clickGain: 0.10, clickDelaySec: 0.0010, bodyDecay: 48, noiseDecay: 170,
                noiseGain: 0.18, masterGain: 0.90
            )
        case .electrostatic:
            return SwitchAcousticSpec(
                duration: 0.052, bodyFreq: 185, housingFreq: 430, clickFreq: 1350,
                clickGain: 0.14, clickDelaySec: 0.0030, bodyDecay: 58, noiseDecay: 160,
                noiseGain: 0.20, masterGain: 0.82
            )
        case .crispBlue:
            return SwitchAcousticSpec(
                duration: 0.050, bodyFreq: 260, housingFreq: 920, clickFreq: 3600,
                clickGain: 0.42, clickDelaySec: 0.0026, bodyDecay: 72, noiseDecay: 230,
                noiseGain: 0.30, masterGain: 0.82
            )
        }
    }

    @discardableResult
    private func synthesizeKeyBuffer(profile: KeySoundProfile) -> AVAudioPCMBuffer? {
        let key = "key_\(profile.rawValue)"
        if let cached = cachedBuffer(for: key) { return cached }

        let spID = signposter.makeSignpostID()
        let interval = signposter.beginInterval("SynthesizeAudioBuffer", id: spID, "\(key, privacy: .public)")
        defer { signposter.endInterval("SynthesizeAudioBuffer", interval) }

        guard let format = mixerFormat else { return nil }
        let sr = format.sampleRate
        let s = spec(for: profile)
        let frameCount = AVAudioFrameCount(max(64, Int(sr * s.duration)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount

        var rng: UInt64 = UInt64(abs(profile.rawValue.hashValue)) &+ 0x9E3779B97F4A7C15
        var lpNoise = 0.0
        var hpPrev = 0.0
        var samples = [Float](repeating: 0, count: Int(frameCount))

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sr
            let attack = min(1.0, t / 0.0006)

            // Deterministic white noise filtered for keycap impact transient
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            let white = (Double(rng >> 33) / Double(UInt32.max)) * 2.0 - 1.0
            lpNoise = lpNoise * 0.72 + white * 0.28
            let bpNoise = lpNoise - hpPrev * 0.55
            hpPrev = lpNoise

            // Resonant switch body + PBT housing thock with pitch drop
            let pitchDrop = 1.0 + 0.35 * exp(-t * 280.0)
            let body = sin(2.0 * .pi * s.bodyFreq * pitchDrop * t) * exp(-t * s.bodyDecay)
            let housing = sin(2.0 * .pi * s.housingFreq * t) * exp(-t * (s.bodyDecay * 1.8)) * 0.45

            // Secondary tactile click transient
            var click = 0.0
            if t >= s.clickDelaySec {
                let ct = t - s.clickDelaySec
                click = sin(2.0 * .pi * s.clickFreq * ct) * exp(-ct * 420.0) * s.clickGain
            }

            let impactNoise = bpNoise * exp(-t * s.noiseDecay) * s.noiseGain
            let raw = (body * 0.62 + housing + click + impactNoise) * attack * s.masterGain
            // Soft saturation clamp
            samples[i] = Float(tanh(raw * 1.35))
        }

        writeMonoSamples(samples, into: buffer)
        storeBuffer(buffer, for: key)
        return buffer
    }

    @discardableResult
    private func synthesizeErrorBuffer() -> AVAudioPCMBuffer? {
        let key = "fx_error"
        if let cached = cachedBuffer(for: key) { return cached }
        guard let format = mixerFormat else { return nil }

        let sr = format.sampleRate
        let duration = 0.11
        let frameCount = AVAudioFrameCount(Int(sr * duration))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount

        var samples = [Float](repeating: 0, count: Int(frameCount))
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sr
            let attack = min(1.0, t / 0.004)
            let env = exp(-t * 26.0)
            // Soft muted wooden double-tone (gentle non-startling error feedback)
            let tone1 = sin(2.0 * .pi * 220.0 * t) * 0.65
            let tone2 = sin(2.0 * .pi * 165.0 * t) * 0.35
            samples[i] = Float((tone1 + tone2) * env * attack * 0.55)
        }
        writeMonoSamples(samples, into: buffer)
        storeBuffer(buffer, for: key)
        return buffer
    }

    @discardableResult
    private func synthesizeSuccessBuffer() -> AVAudioPCMBuffer? {
        let key = "fx_success"
        if let cached = cachedBuffer(for: key) { return cached }
        guard let format = mixerFormat else { return nil }

        let sr = format.sampleRate
        let duration = 0.22
        let frameCount = AVAudioFrameCount(Int(sr * duration))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount

        var samples = [Float](repeating: 0, count: Int(frameCount))
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sr
            // Warm C5 -> E5 -> G5 soft harmonic chime
            let n1 = sin(2.0 * .pi * 523.25 * t) * exp(-t * 16.0) * min(1.0, t / 0.004)
            let n2 = t > 0.04 ? sin(2.0 * .pi * 659.25 * (t - 0.04)) * exp(-(t - 0.04) * 14.0) * min(1.0, (t - 0.04) / 0.004) : 0
            let n3 = t > 0.08 ? sin(2.0 * .pi * 783.99 * (t - 0.08)) * exp(-(t - 0.08) * 12.0) * min(1.0, (t - 0.08) / 0.004) : 0
            samples[i] = Float((n1 * 0.42 + n2 * 0.38 + n3 * 0.34) * 0.55)
        }
        writeMonoSamples(samples, into: buffer)
        storeBuffer(buffer, for: key)
        return buffer
    }

    private func writeMonoSamples(_ samples: [Float], into buffer: AVAudioPCMBuffer) {
        guard let channels = buffer.floatChannelData else { return }
        let chCount = Int(buffer.format.channelCount)
        let count = samples.count
        for ch in 0..<chCount {
            let dst = channels[ch]
            for i in 0..<count {
                dst[i] = samples[i]
            }
        }
    }

    private func playPCMBuffer(_ buffer: AVAudioPCMBuffer, volume: Float, pitchCents: Float = 0) {
        ensureEngineRunning()
        guard engineReady, !playerPool.isEmpty else { return }

        let idx = poolCursor % playerPool.count
        poolCursor += 1
        let player = playerPool[idx]
        let pitch = pitchNodes[idx]

        player.stop()
        pitch.pitch = pitchCents
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }

    func playKeyClick(profile: KeySoundProfile = .tactileBrown, isBigKey: Bool = false) {
        let key = "key_\(profile.rawValue)"
        if let buffer = cachedBuffer(for: key) {
            let jitter = Float.random(in: -45...45) + (isBigKey ? -110 : 0)
            let vol = (isBigKey ? 0.85 : 0.72) + Float.random(in: -0.05...0.05)
            playPCMBuffer(buffer, volume: vol, pitchCents: jitter)
            return
        }
        synthQueue.async { [weak self] in
            guard let self, let buffer = self.synthesizeKeyBuffer(profile: profile) else { return }
            DispatchQueue.main.async {
                self.playPCMBuffer(buffer, volume: isBigKey ? 0.85 : 0.72, pitchCents: isBigKey ? -110 : 0)
            }
        }
    }

    func playErrorBeep() {
        if let buffer = cachedBuffer(for: "fx_error") {
            playPCMBuffer(buffer, volume: 0.45)
            return
        }
        synthQueue.async { [weak self] in
            guard let self, let buffer = self.synthesizeErrorBuffer() else { return }
            DispatchQueue.main.async {
                self.playPCMBuffer(buffer, volume: 0.45)
            }
        }
    }

    func playSuccessChime() {
        if let buffer = cachedBuffer(for: "fx_success") {
            playPCMBuffer(buffer, volume: 0.42)
            return
        }
        synthQueue.async { [weak self] in
            guard let self, let buffer = self.synthesizeSuccessBuffer() else { return }
            DispatchQueue.main.async {
                self.playPCMBuffer(buffer, volume: 0.42)
            }
        }
    }

    // MARK: - 100% Native Offline Pronunciation (Apple AVSpeechSynthesizer)

    func stopPlayback() {
        playbackSessionId += 1
        activeTask?.cancel()
        activeTask = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        if let scont = speechContinuation {
            speechContinuation = nil
            scont.resume()
        }
    }

    func speakWord(
        _ word: String,
        accent: AccentType = .us,
        rate: Double = 1.0,
        repeatCount: Int = 1
    ) {
        let clean = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        stopPlayback()
        let session = playbackSessionId

        activeTask = Task { [weak self] in
            guard let self else { return }
            let cycles = max(1, min(2, repeatCount))
            for cycle in 0..<cycles {
                if Task.isCancelled || self.playbackSessionId != session { return }
                await self.speakOfflineTTS(clean, accent: accent, rate: rate, session: session)
                if cycle + 1 < cycles && !Task.isCancelled && self.playbackSessionId == session {
                    try? await Task.sleep(nanoseconds: 260_000_000)
                }
            }
        }
    }

    func speakText(
        _ text: String,
        accent: AccentType = .us,
        rate: Double = 0.96,
        onComplete: (() -> Void)? = nil
    ) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            onComplete?()
            return
        }
        stopPlayback()
        let session = playbackSessionId

        activeTask = Task { [weak self] in
            guard let self else { return }
            await self.speakOfflineTTS(clean, accent: accent, rate: rate, session: session)
            if self.playbackSessionId == session {
                await MainActor.run {
                    onComplete?()
                }
            }
        }
    }

    static func bestSystemVoice(for accent: AccentType) -> AVSpeechSynthesisVoice? {
        voiceCacheLock.lock()
        if let cached = cachedSystemVoices[accent] {
            voiceCacheLock.unlock()
            return cached
        }
        voiceCacheLock.unlock()

        let voices = AVSpeechSynthesisVoice.speechVoices().filter { v in
            let lower = v.name.lowercased()
            return !noveltyVoiceBlocklist.contains(where: { lower.contains($0) })
        }
        let targetPrefix = accent == .uk ? "en-gb" : "en-us"
        let preferred = accent == .uk ? preferredUKVoices : preferredUSVoices

        var resolved: AVSpeechSynthesisVoice?
        for name in preferred {
            if let hit = voices.first(where: { $0.name.lowercased().contains(name) }) {
                resolved = hit
                break
            }
        }
        if resolved == nil {
            resolved = voices.first(where: { $0.language.lowercased().hasPrefix(targetPrefix) && $0.quality == .enhanced })
                ?? voices.first(where: { $0.language.lowercased().hasPrefix(targetPrefix) })
                ?? AVSpeechSynthesisVoice(language: accent == .uk ? "en-GB" : "en-US")
        }
        if let resolved {
            voiceCacheLock.lock()
            cachedSystemVoices[accent] = resolved
            voiceCacheLock.unlock()
        }
        return resolved
    }

    static func activeOfflineVoiceLabel(for accent: AccentType) -> String {
        if let v = bestSystemVoice(for: accent) {
            return "\(v.name) (\(v.language))"
        }
        return accent == .uk ? "系统离线英文语音 (en-GB)" : "系统离线英文语音 (en-US)"
    }

    @MainActor
    private func speakOfflineTTS(_ text: String, accent: AccentType, rate: Double, session: Int) async {
        guard playbackSessionId == session else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.bestSystemVoice(for: accent)
        let scaled = Float(AVSpeechUtteranceDefaultSpeechRate) * Float(max(0.7, min(1.35, rate)))
        utterance.rate = max(AVSpeechUtteranceMinimumSpeechRate, min(AVSpeechUtteranceMaximumSpeechRate, scaled))
        utterance.volume = 0.95

        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            self.speechContinuation = cont
            self.synthesizer.speak(utterance)
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        if let cont = speechContinuation {
            speechContinuation = nil
            cont.resume()
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        if let cont = speechContinuation {
            speechContinuation = nil
            cont.resume()
        }
    }
}
