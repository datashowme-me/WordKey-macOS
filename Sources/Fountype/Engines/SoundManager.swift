import Foundation
import AVFoundation
import os

/// Native macOS audio engine:
/// - Polyphonic zero-latency mechanical switch sound playback via AVAudioEngine + pre-decoded PCM buffers
/// - 3-tier pronunciation pipeline: Youdao Dictvoice (cached locally) -> Oxford/Google MP3 -> Native macOS AVSpeechSynthesizer
final class SoundManager: NSObject, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    static let shared = SoundManager()

    private let engine = AVAudioEngine()
    private var playerPool: [AVAudioPlayerNode] = []
    private var pitchNodes: [AVAudioUnitTimePitch] = []
    private var poolCursor = 0
    private var engineReady = false

    private var pcmBuffers: [String: AVAudioPCMBuffer] = [:]
    private let decodeQueue = DispatchQueue(label: "me.datashowme.fountype.sound.decode", qos: .userInitiated)
    private let signposter = OSSignposter(subsystem: "me.datashowme.fountype.macos", category: "Audio")

    private var voicePlayer: AVAudioPlayer?
    private let synthesizer = AVSpeechSynthesizer()
    private var playbackSessionId = 0
    private var activeTask: Task<Void, Never>?
    private var activeContinuation: CheckedContinuation<Bool, Never>?
    private var speechContinuation: CheckedContinuation<Void, Never>?

    private let audioCacheDir: URL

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
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.audioCacheDir = caches.appendingPathComponent("Fountype/audio", isDirectory: true)
        super.init()
        try? FileManager.default.createDirectory(at: audioCacheDir, withIntermediateDirectories: true)
        synthesizer.delegate = self
        setupAudioEngine()
        preloadDefaultSamples()
    }

    private var mixerFormat: AVAudioFormat?

    private func setupAudioEngine() {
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
        engine.prepare()
        do {
            try engine.start()
            engineReady = true
        } catch {
            engineReady = false
        }
    }

    private func ensureEngineRunning() {
        if !engine.isRunning {
            try? engine.start()
            engineReady = engine.isRunning
        }
    }

    private func preloadDefaultSamples() {
        preloadKeySoundProfile(.cherryMxBrowns)
    }

    func preloadKeySoundProfile(_ profile: KeySoundProfile) {
        decodeQueue.async { [weak self] in
            self?.loadPCMBuffer(filename: profile.filename)
            self?.loadPCMBuffer(filename: "beep.wav")
            self?.loadPCMBuffer(filename: "correct.wav")
        }
    }

    @discardableResult
    private func loadPCMBuffer(filename: String) -> AVAudioPCMBuffer? {
        if let cached = pcmBuffers[filename] { return cached }
        let spID = signposter.makeSignpostID()
        let interval = signposter.beginInterval("DecodeAudioBuffer", id: spID, "\(filename, privacy: .public)")
        defer { signposter.endInterval("DecodeAudioBuffer", interval) }
        guard let url = DictionaryEngine.locateResource(subdirectory: "sounds", filename: filename),
              let file = try? AVAudioFile(forReading: url) else {
            return nil
        }
        let frameCount = AVAudioFrameCount(file.length)
        guard frameCount > 0,
              let srcBuffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else {
            return nil
        }
        do {
            try file.read(into: srcBuffer)
            if let targetFormat = mixerFormat, targetFormat != srcBuffer.format,
               let converter = AVAudioConverter(from: srcBuffer.format, to: targetFormat) {
                let ratio = targetFormat.sampleRate / srcBuffer.format.sampleRate
                let outFrames = AVAudioFrameCount(Double(srcBuffer.frameLength) * ratio) + 64
                if let outBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outFrames) {
                    var error: NSError?
                    var consumed = false
                    converter.convert(to: outBuffer, error: &error) { _, outStatus in
                        if consumed {
                            outStatus.pointee = .endOfStream
                            return nil
                        }
                        consumed = true
                        outStatus.pointee = .haveData
                        return srcBuffer
                    }
                    if error == nil && outBuffer.frameLength > 0 {
                        pcmBuffers[filename] = outBuffer
                        return outBuffer
                    }
                }
            }
            pcmBuffers[filename] = srcBuffer
            return srcBuffer
        } catch {
            return nil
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

    func playKeyClick(profile: KeySoundProfile = .cherryMxBrowns, isBigKey: Bool = false) {
        let filename = profile.filename
        if let buffer = pcmBuffers[filename] {
            let jitter = Float.random(in: -45...45) + (isBigKey ? -110 : 0)
            let vol = (isBigKey ? 0.85 : 0.72) + Float.random(in: -0.05...0.05)
            playPCMBuffer(buffer, volume: vol, pitchCents: jitter)
            return
        }
        decodeQueue.async { [weak self] in
            guard let self, let buffer = self.loadPCMBuffer(filename: filename) else { return }
            DispatchQueue.main.async {
                self.playPCMBuffer(buffer, volume: isBigKey ? 0.85 : 0.72, pitchCents: isBigKey ? -110 : 0)
            }
        }
    }

    func playErrorBeep() {
        if let buffer = pcmBuffers["beep.wav"] {
            playPCMBuffer(buffer, volume: 0.42)
            return
        }
        decodeQueue.async { [weak self] in
            guard let self, let buffer = self.loadPCMBuffer(filename: "beep.wav") else { return }
            DispatchQueue.main.async {
                self.playPCMBuffer(buffer, volume: 0.42)
            }
        }
    }

    func playSuccessChime() {
        if let buffer = pcmBuffers["correct.wav"] {
            playPCMBuffer(buffer, volume: 0.38)
            return
        }
        decodeQueue.async { [weak self] in
            guard let self, let buffer = self.loadPCMBuffer(filename: "correct.wav") else { return }
            DispatchQueue.main.async {
                self.playPCMBuffer(buffer, volume: 0.38)
            }
        }
    }

    // MARK: - Pronunciation Pipeline

    func preloadWords(_ words: [String], accent: AccentType) {
        let youdaoType = accent == .uk ? "1" : "2"
        for word in words.prefix(4) {
            let clean = word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !clean.isEmpty else { continue }
            let fileURL = cachedAudioFileURL(word: clean, accent: accent)
            if FileManager.default.fileExists(atPath: fileURL.path) { continue }
            guard let encoded = clean.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
                  let url = URL(string: "https://dict.youdao.com/dictvoice?audio=\(encoded)&type=\(youdaoType)") else { continue }
            Task.detached(priority: .background) {
                var req = URLRequest(url: url)
                req.timeoutInterval = 3.0
                if let (data, resp) = try? await URLSession.shared.data(for: req),
                   let http = resp as? HTTPURLResponse,
                   (200...299).contains(http.statusCode),
                   data.count > 400 {
                    try? data.write(to: fileURL, options: .atomic)
                }
            }
        }
    }

    func stopPlayback() {
        playbackSessionId += 1
        activeTask?.cancel()
        activeTask = nil
        voicePlayer?.stop()
        voicePlayer = nil
        if let cont = activeContinuation {
            activeContinuation = nil
            cont.resume(returning: false)
        }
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
        repeatCount: Int = 1,
        useOnlineVoice: Bool = true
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
                var playedOnline = false
                if useOnlineVoice {
                    playedOnline = await self.tryPlayOnlineWord(clean, accent: accent, rate: rate, session: session)
                }
                if !playedOnline && !Task.isCancelled && self.playbackSessionId == session {
                    await self.speakOfflineTTS(clean, accent: accent, rate: rate, session: session)
                }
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

    private func cachedAudioFileURL(word: String, accent: AccentType) -> URL {
        let safe = word.lowercased().replacingOccurrences(of: "[^a-z0-9_-]", with: "_", options: .regularExpression)
        return audioCacheDir.appendingPathComponent("\(accent.rawValue)_\(safe).mp3")
    }

    private func tryPlayOnlineWord(_ word: String, accent: AccentType, rate: Double, session: Int) async -> Bool {
        let lower = word.lowercased()
        let cacheURL = cachedAudioFileURL(word: lower, accent: accent)

        let cachedData: Data? = await Task.detached(priority: .userInitiated) {
            try? Data(contentsOf: cacheURL)
        }.value
        if let data = cachedData, data.count > 400 {
            return await playAudioData(data, rate: rate, session: session)
        }

        let youdaoType = accent == .uk ? "1" : "2"
        let region = accent == .uk ? "gb" : "us"
        var urls: [URL] = []
        if let encoded = lower.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let u1 = URL(string: "https://dict.youdao.com/dictvoice?audio=\(encoded)&type=\(youdaoType)") {
            urls.append(u1)
        }
        if lower.range(of: "^[a-z-]+$", options: .regularExpression) != nil,
           let u2 = URL(string: "https://ssl.gstatic.com/dictionary/static/sounds/20200429/\(lower)--_\(region)_1.mp3") {
            urls.append(u2)
        }

        for url in urls {
            if Task.isCancelled || playbackSessionId != session { return false }
            var req = URLRequest(url: url)
            req.timeoutInterval = 2.0
            if let (data, resp) = try? await URLSession.shared.data(for: req),
               let http = resp as? HTTPURLResponse,
               (200...299).contains(http.statusCode),
               data.count > 400 {
                try? data.write(to: cacheURL, options: .atomic)
                if await playAudioData(data, rate: rate, session: session) {
                    return true
                }
            }
        }
        return false
    }

    @MainActor
    private func playAudioData(_ data: Data, rate: Double, session: Int) async -> Bool {
        guard playbackSessionId == session else { return false }
        guard let player = try? AVAudioPlayer(data: data) else { return false }
        player.delegate = self
        player.enableRate = true
        player.rate = Float(max(0.65, min(1.5, rate)))
        player.volume = 0.92
        self.voicePlayer = player

        return await withCheckedContinuation { cont in
            self.activeContinuation = cont
            if !player.play() {
                self.activeContinuation = nil
                cont.resume(returning: false)
            }
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if let cont = activeContinuation {
            activeContinuation = nil
            cont.resume(returning: flag)
        }
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        if let cont = activeContinuation {
            activeContinuation = nil
            cont.resume(returning: false)
        }
    }

    static func bestSystemVoice(for accent: AccentType) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { v in
            let lower = v.name.lowercased()
            return !noveltyVoiceBlocklist.contains(where: { lower.contains($0) })
        }
        let targetPrefix = accent == .uk ? "en-gb" : "en-us"
        let preferred = accent == .uk ? preferredUKVoices : preferredUSVoices

        for name in preferred {
            if let hit = voices.first(where: { $0.name.lowercased().contains(name) }) {
                return hit
            }
        }
        if let enhanced = voices.first(where: { $0.language.lowercased().hasPrefix(targetPrefix) && $0.quality == .enhanced }) {
            return enhanced
        }
        if let matching = voices.first(where: { $0.language.lowercased().hasPrefix(targetPrefix) }) {
            return matching
        }
        return AVSpeechSynthesisVoice(language: accent == .uk ? "en-GB" : "en-US")
    }

    static func activeOfflineVoiceLabel(for accent: AccentType) -> String {
        if let v = bestSystemVoice(for: accent) {
            return "\(v.name) (\(v.language))"
        }
        return accent == .uk ? "macOS 英文语音 (en-GB)" : "macOS 英文语音 (en-US)"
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
