import WidgetKit
import SwiftUI

struct WordItem: Codable, Identifiable {
    let id: Int
    let pos: String
    let word: String
    let meaning_tr: String
    let tenses: String
}

struct WordEntry: TimelineEntry {
    let date: Date
    let item: WordItem
}

struct Provider: TimelineProvider {
    private let fallbackWords: [WordItem] = [
        WordItem(
            id: 1,
            pos: "v.",
            word: "confirm",
            meaning_tr: "onaylamak, doğrulamak",
            tenses: "Present: confirms / Past: confirmed / Future: will confirm"
        )
    ]

    func placeholder(in context: Context) -> WordEntry {
        let words = loadWords()
        return WordEntry(date: Date(), item: words.first ?? fallbackWords[0])
    }

    func getSnapshot(in context: Context, completion: @escaping (WordEntry) -> Void) {
        let words = loadWords()
        completion(WordEntry(date: Date(), item: words.first ?? fallbackWords[0]))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordEntry>) -> Void) {
        let words = loadWords()
        let calendar = Calendar.current
        let now = Date()

        let startOfHour = calendar.date(bySetting: .minute, value: 0, of: now)
            .flatMap { calendar.date(bySetting: .second, value: 0, of: $0) } ?? now

        var entries: [WordEntry] = []
        let totalHours = calendar.component(.hour, from: startOfHour)

        for offset in 0..<24 {
            guard let entryDate = calendar.date(byAdding: .hour, value: offset, to: startOfHour) else { continue }
            let wordIndex = (totalHours + offset) % words.count
            entries.append(WordEntry(date: entryDate, item: words[wordIndex]))
        }

        let timeline = Timeline(entries: entries, policy: .atEnd)
        completion(timeline)
    }

    private func loadWords() -> [WordItem] {
        let url = Bundle.main.url(forResource: "words", withExtension: "json")
        guard let resolvedURL = url,
              let data = try? Data(contentsOf: resolvedURL),
              let decoded = try? JSONDecoder().decode([WordItem].self, from: data),
              !decoded.isEmpty else {
            return fallbackWords
        }
        return decoded
    }
}

struct LockScreenWordView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) private var family
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var baseScale: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? 0.65 : 0.72
    }

    var body: some View {
        switch family {
        case .systemSmall, .systemMedium:
            homeScreenLayout
        default:
            rectangularLayout
        }
    }

    private var homeScreenLayout: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(entry.item.word)
                    .font(.title3.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(entry.item.pos)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: true, vertical: false)
            }

            Text(entry.item.meaning_tr)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
                .minimumScaleFactor(0.75)

            Divider()

            Text(entry.item.tenses)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(family == .systemMedium ? 2 : 3)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var rectangularLayout: some View {
        ViewThatFits(in: .vertical) {
            VStack(alignment: .leading, spacing: 1.5) {
                headerRow
                Text(entry.item.meaning_tr)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(baseScale)
                Text(entry.item.tenses)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                headerRow
                Text(entry.item.meaning_tr)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(baseScale)
                Text(entry.item.tenses)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                headerRow
                Text(entry.item.meaning_tr)
                    .font(.caption)
                    .lineLimit(2)
                    .minimumScaleFactor(baseScale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }

    private var headerRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(entry.item.word)
                .font(.headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(entry.item.pos)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}

@main
struct HourlyWordWidget: Widget {
    let kind: String = "HourlyWordWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            LockScreenWordView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Saatlik Kelime")
        .description("Kilit ve ana ekranda her saat başı yeni bir İngilizce kelime gösterir.")
        .supportedFamilies([.accessoryRectangular, .systemSmall, .systemMedium])
    }
}
