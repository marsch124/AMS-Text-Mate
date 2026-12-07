import AVFoundation
import NaturalLanguage

/// Reads a marked text aloud with the Mac's own voice for the text's language.
final class Speaker {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()

    var isSpeaking: Bool { synth.isSpeaking }

    func read(_ text: String) {
        stop()
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: words)
        // The text's own language picks the voice (Swedish text, Swedish voice); unknown = the Mac's standard voice.
        let recogniser = NLLanguageRecognizer()
        recogniser.processString(words)
        if let code = recogniser.dominantLanguage?.rawValue {
            let short = String(code.prefix(2))
            let own = AVSpeechSynthesisVoice.currentLanguageCode()
            if own.hasPrefix(short), let voice = AVSpeechSynthesisVoice(language: own) { utterance.voice = voice }
            else if let voice = AVSpeechSynthesisVoice.speechVoices().first(where: { $0.language.hasPrefix(short) }) { utterance.voice = voice }
        }
        synth.speak(utterance)
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }
}
