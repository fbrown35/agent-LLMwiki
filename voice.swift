// Writes what the microphone hears to a file, as text, until it is told to stop (SIGTERM).
// Usage: voice <output file> <process id of the app>
import AVFoundation
import Foundation
import Speech

let out = URL(fileURLWithPath: CommandLine.arguments[1])
func write(_ text: String) { try? text.write(to: out, atomically: true, encoding: .utf8) }
func fail(_ why: String) -> Never { write("!" + why); exit(1) }

let engine = AVAudioEngine()
let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
var request = SFSpeechAudioBufferRecognitionRequest()
var task: SFSpeechRecognitionTask?
var settled = ""
var last = ""

// One request stops after a pause or about a minute, so the next one carries on from its text.
func listen() {
    request = SFSpeechAudioBufferRecognitionRequest()
    request.addsPunctuation = true
    request.requiresOnDeviceRecognition = recognizer!.supportsOnDeviceRecognition
    task = recognizer!.recognitionTask(with: request) { result, error in
        DispatchQueue.main.async {
            if let result {
                let heard = result.bestTranscription.formattedString
                // After a pause the text may start over within one request.
                if heard.count * 2 < last.count { settled += last + " " }
                last = heard
                write(settled + heard)
                if result.isFinal { settled += heard + " "; last = ""; listen() }
            } else if error != nil {
                if !last.isEmpty { settled += last + " "; last = "" }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { listen() }
            }
        }
    }
}

signal(SIGTERM, SIG_IGN)
let stop = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
stop.setEventHandler { engine.stop(); exit(0) }
stop.resume()
// The app that asked is gone: never keep listening by itself.
let app = pid_t(CommandLine.arguments[2])!
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in if kill(app, 0) != 0 { exit(0) } }

SFSpeechRecognizer.requestAuthorization { status in
    guard status == .authorized else { fail("음성 인식 권한이 필요합니다. 시스템 설정 > 개인정보 보호 및 보안 > 음성 인식에서 켜 주세요.") }
    AVCaptureDevice.requestAccess(for: .audio) { ok in
        DispatchQueue.main.async {
            guard ok else { fail("마이크 권한이 필요합니다. 시스템 설정 > 개인정보 보호 및 보안 > 마이크에서 켜 주세요.") }
            guard let recognizer, recognizer.isAvailable else { fail("한국어 음성 인식을 쓸 수 없습니다.") }
            let input = engine.inputNode
            input.installTap(onBus: 0, bufferSize: 2048, format: input.outputFormat(forBus: 0)) { buffer, _ in request.append(buffer) }
            do { try engine.start() } catch { fail("마이크를 켤 수 없습니다.") }
            write("")
            listen()
        }
    }
}
RunLoop.main.run()
