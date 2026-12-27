import Foundation

/// Every user-facing string, English and Russian side by side.
/// Language: SUFLER_LANG, then config.json "ui_language", then the system language.
struct Strings {
    let ru: Bool

    static func detect(environment: [String: String] = ProcessInfo.processInfo.environment,
                       config: Config = .shared, system: [String] = Locale.preferredLanguages) -> Strings {
        let pick = [environment["SUFLER_LANG"] ?? "", config.uiLanguage].first { !$0.isEmpty && $0 != "auto" }
        let lang = pick ?? system.first ?? "en"
        return Strings(ru: lang.lowercased().hasPrefix("ru"))
    }

    private func t(_ en: String, _ ru: String) -> String { self.ru ? ru : en }

    // App and header
    var appName: String { t("Sufler", "Суфлер") }
    var back: String { t("Back to topics", "Назад к темам") }
    var stop: String { t("Stop recording", "Остановить запись") }
    var expand: String { t("Expand", "Развернуть") }
    var collapse: String { t("Collapse to the hint", "Свернуть до подсказки") }
    var hide: String { t("Hide the window, recording continues", "Скрыть окно, запись продолжится") }
    var recording: String { t("Recording", "Идет запись") }

    // Before the meeting
    var listen: String { t("Listen", "Слушать") }
    var starting: String { t("Starting", "Включаюсь") }
    var footer: String { t("Mac audio + mic · hidden while screen sharing", "Звук Мака и микрофон · окно скрыто при показе экрана") }
    var startTitle: String { t("Figures during the meeting", "Цифры по ходу встречи") }
    var frequent: String { t("Frequent", "Частые") }
    var allTopics: String { t("All topics", "Все темы") }
    var otherGroup: String { t("Other", "Другое") }
    var noData: String { t("no data", "нет данных") }
    var nothingFound: String { t("Nothing found", "Ничего не нашлось") }
    var byMonth: String { t("By month", "По месяцам") }
    var madeOf: String { t("Made up of", "Из чего складывается") }
    var searchPlaceholder: String { t("Topic or keyword", "Тема или слово") }
    var searchLabel: String { t("Search topics", "Поиск темы") }
    var noCardsTitle: String { t("No cards yet", "Карточек пока нет") }
    var noCardsBody: String {
        t("Put cards.json into the Sufler data folder. Sufler still listens and shows agent hints.",
          "Положи cards.json в папку данных Суфлера. Слушать и показывать подсказки агента можно и без них.")
    }
    func groupLabel(_ name: String, _ count: Int) -> String { t("\(name), topics: \(count)", "\(name), тем: \(count)") }

    // During the meeting
    var listening: String { t("Listening", "Слушаю") }
    var preparing: String { t("Getting ready", "Готовлюсь") }
    var listeningNote: String { t("A card appears when a topic or a question with a figure comes up", "Подсказка появится, когда прозвучит тема или вопрос с цифрой") }
    var preparingNote: String { t("About ten seconds, then I start listening", "Около десяти секунд, потом начну слушать") }
    var theyAudio: String { t("Others · Mac audio", "Собеседники · звук Мака") }
    var theyNoSignal: String { t("Others · no signal", "Собеседники · нет сигнала") }
    func meLegend(_ mic: String) -> String { t("Me · \(mic)", "Я · \(mic)") }
    var me: String { t("ME", "Я") }
    var them: String { t("THEM", "ОНИ") }
    var youSpoken: String { t("You", "Ты") }
    var themSpoken: String { t("Other side", "Собеседник") }
    var wavesLabel: String { t("Volume of the other side and of your microphone", "Громкость собеседников и твоего микрофона") }
    var hint: String { t("Hint", "Подсказка") }
    var card: String { t("card", "карточка") }
    var agentDefault: String { t("Agent", "Агент") }
    var agentOff: String { t("Agent not connected, only cards work", "Агент не подключен, работают только карточки") }
    var microphone: String { t("microphone", "микрофон") }
    var meetingActivity: String { t("Meeting in progress", "Идет встреча") }

    // Problems
    var askMic: String { t("Allow the microphone in System Settings", "Разреши микрофон в Настройках") }
    var askScreen: String { t("Allow “Screen & System Audio Recording”, then reopen Sufler", "Разреши «Запись экрана и системного звука», потом открой Суфлер заново") }
    var noScreenTitle: String { t("No system audio", "Нет доступа к звуку") }
    var noScreenBody: String { t("I can't hear the other side. The microphone works, your lines are recorded.", "Собеседников не слышу. Микрофон работает, твои реплики пишутся.") }
    var noScreenPath: String {
        t("System Settings → Privacy & Security → Screen & System Audio Recording → Sufler",
          "Системные настройки → Конфиденциальность и безопасность → Запись экрана и системного звука → Суфлер")
    }
    var noMicTitle: String { t("No access to the microphone", "Нет доступа к микрофону") }
    var noMicBody: String { t("Your lines are not recorded. I can hear the other side.", "Твои реплики не пишутся. Собеседников слышу.") }
    var noMicPath: String { t("System Settings → Privacy & Security → Microphone → Sufler", "Системные настройки → Конфиденциальность и безопасность → Микрофон → Суфлер") }
    var genericProblem: String { t("Something is wrong", "Что-то не так") }
    var openSettings: String { t("Open Settings", "Открыть настройки") }
    var noPython: String {
        t("Transcription is not set up: run scripts/setup.sh, then rebuild",
          "Расшифровка не настроена: запусти scripts/setup.sh и пересобери приложение")
    }
    func cannotStart(_ e: String) -> String { t("Could not start: \(e)", "Не удалось начать: \(e)") }
    func workerFailed(_ e: String) -> String { t("Transcription did not start: \(e)", "Расшифровка не запустилась: \(e)") }
    var workerRestart: String { t("Transcription crashed, restarting", "Расшифровка упала, перезапускаю") }
    var micSilent: String { t("The microphone is silent, check the device", "Микрофон молчит, проверь устройство") }
    var noDisplay: String { t("No display found", "Не найден экран") }
    func streamStopped(_ e: String) -> String { t("Recording was interrupted: \(e). Reconnecting", "Запись прервалась: \(e). Подключаюсь снова") }
    func retry(_ n: Int, _ e: String) -> String { t("No audio, attempt \(n): \(e)", "Нет звука, попытка \(n): \(e)") }
    var micChanged: String { t("Microphone changed, switching", "Сменился микрофон, переключаюсь") }
}

/// The table for this run. Read once at launch.
let S = Strings.detect()
