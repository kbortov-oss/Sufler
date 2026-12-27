import AVFoundation
import CoreAudio
import ScreenCaptureKit

/// One track: converts audio to 16 kHz mono Float32 and appends it to a file with no gaps in time.
final class Track {
    private let handle: FileHandle
    private let target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
    private var converter: AVAudioConverter?
    private var written = 0
    private(set) var level: Float = 0
    private(set) var lastBuffer = Date.distantPast

    init(url: URL) throws {
        FileManager.default.createFile(atPath: url.path, contents: nil)
        handle = try FileHandle(forWritingTo: url)
    }

    func append(_ sample: CMSampleBuffer, sessionStart: Double) {
        guard let desc = sample.formatDescription, sample.numSamples > 0 else { return }
        let format = AVAudioFormat(cmAudioFormatDescription: desc)
        guard let input = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sample.numSamples)) else { return }
        input.frameLength = input.frameCapacity
        guard CMSampleBufferCopyPCMDataIntoAudioBufferList(sample, at: 0, frameCount: Int32(sample.numSamples),
                                                           into: input.mutableAudioBufferList) == noErr else { return }
        if converter == nil || converter!.inputFormat != format { converter = AVAudioConverter(from: format, to: target) }
        let capacity = AVAudioFrameCount(Double(sample.numSamples) * 16000 / format.sampleRate) + 64
        guard let converter, let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { return }
        var fed = false
        converter.convert(to: output, error: nil) { _, state in
            state.pointee = fed ? .noDataNow : .haveData
            defer { fed = true }
            return fed ? nil : input
        }
        let count = Int(output.frameLength)
        guard count > 0, let data = output.floatChannelData?[0] else { return }

        let expected = Int((sample.presentationTimeStamp.seconds - sessionStart) * 16000)
        let gap = expected - written
        if gap > 3200 { pad(min(gap, 16000 * 600)) }      // a pause in the stream: pad with silence so time stays aligned
        handle.write(Data(bytes: data, count: count * 4))
        written += count
        var sum: Float = 0
        for i in 0..<count { sum += data[i] * data[i] }
        level = (sum / Float(count)).squareRoot()
        lastBuffer = Date()
    }

    private func pad(_ samples: Int) {
        handle.write(Data(count: samples * 4))
        written += samples
    }

    func close() { try? handle.close() }
}

/// System audio and microphone through ScreenCaptureKit. Works the same with headphones or speakers.
final class Recorder: NSObject, SCStreamOutput, SCStreamDelegate {
    private let queue = DispatchQueue(label: "sufler.audio")
    private var stream: SCStream?
    private var sessionStart: Double?
    private var running = false
    private var restarting = false
    private(set) var system: Track?
    private(set) var microphone: Track?
    var onProblem: (String) -> Void = { _ in }
    private var deviceListener: AudioObjectPropertyListenerBlock?

    func start(in folder: URL) async throws {
        system = try Track(url: folder.appendingPathComponent("sys.f32"))
        microphone = try Track(url: folder.appendingPathComponent("mic.f32"))
        sessionStart = nil
        running = true
        try await open()
        watchDevices()
    }

    private func open() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let display = content.displays.first else { throw NSError(domain: "Sufler", code: 1, userInfo: [NSLocalizedDescriptionKey: S.noDisplay]) }
        let config = SCStreamConfiguration()
        config.capturesAudio = true
        config.excludesCurrentProcessAudio = true
        config.sampleRate = 48000
        config.channelCount = 1
        config.captureMicrophone = true
        config.width = 2
        config.height = 2
        config.minimumFrameInterval = CMTime(value: 5, timescale: 1)      // the picture is not needed
        let fresh = SCStream(filter: SCContentFilter(display: display, excludingWindows: []), configuration: config, delegate: self)
        try fresh.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
        try fresh.addStreamOutput(self, type: .microphone, sampleHandlerQueue: queue)
        try await fresh.startCapture()
        stream = fresh
    }

    func stop() async {
        running = false
        unwatchDevices()
        try? await stream?.stopCapture()
        stream = nil
        queue.sync { system?.close(); microphone?.close() }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType) {
        guard running, sample.isValid, type != .screen else { return }
        let time = sample.presentationTimeStamp.seconds
        if sessionStart == nil { sessionStart = time }
        (type == .audio ? system : microphone)?.append(sample, sessionStart: sessionStart!)
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        guard running, stream === self.stream else { return }
        restart(reason: S.streamStopped(error.localizedDescription))
    }

    /// Headphones plugged in or the microphone changed: reconnect, the session and its clock continue.
    private func restart(reason: String) {
        guard running, !restarting else { return }
        restarting = true
        onProblem(reason)
        Task {
            defer { restarting = false }
            try? await stream?.stopCapture()
            for attempt in 1...20 where running {
                try? await Task.sleep(for: .milliseconds(attempt == 1 ? 700 : 2000))
                do { try await open(); onProblem(""); return } catch { onProblem(S.retry(attempt, error.localizedDescription)) }
            }
        }
    }

    private static var inputAddress = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice,
                                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                                 mElement: kAudioObjectPropertyElementMain)

    private func watchDevices() {
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in self?.restart(reason: S.micChanged) }
        deviceListener = block
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &Self.inputAddress, .main, block)
    }

    private func unwatchDevices() {
        if let deviceListener { AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &Self.inputAddress, .main, deviceListener) }
        deviceListener = nil
    }
}
