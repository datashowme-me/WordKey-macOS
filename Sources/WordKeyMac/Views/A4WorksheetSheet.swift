import SwiftUI
import AppKit

struct A4WorksheetSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var mode: WorksheetMode = .dictation

    enum WorksheetMode: String, CaseIterable {
        case dictation = "看中文默写"
        case study = "双语对照表"
    }

    private var sheetWords: [WordItem] {
        Array(store.currentTaskWords.prefix(30))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Sheet Toolbar
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("A4 纸质默写与复习单")
                        .font(.system(size: 15, weight: .bold))
                    Text("\(store.deckTitle) · 共 \(sheetWords.count) 词")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Picker("", selection: $mode) {
                    ForEach(WorksheetMode.allCases, id: \.self) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 210)

                Button {
                    printWorksheet()
                } label: {
                    Label("打印 / 存为 PDF", systemImage: "printer.fill")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)

                Button("关闭") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(16)

            Divider()

            ScrollView {
                printableSheetContent
                    .padding(28)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .shadow(color: Color.black.opacity(0.08), radius: 8, y: 2)
                    .padding(20)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 780, height: 660)
    }

    private var printableSheetContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("WordKey 单词默写单 · \(store.deckTitle)")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.black)
                    Text("姓名：__________   日期：____年____月____日   得分：____ / \(sheetWords.count)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.gray)
                }
                Spacer()
                Text(mode == .dictation ? "默写卷" : "复习表")
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.4)))
                    .foregroundStyle(Color.black)
            }
            .padding(.bottom, 8)
            .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.black.opacity(0.25)), alignment: .bottom)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20)], spacing: 12) {
                ForEach(Array(sheetWords.enumerated()), id: \.element.id) { idx, w in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(idx + 1).")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.gray)
                            .frame(width: 22, alignment: .trailing)

                        VStack(alignment: .leading, spacing: 3) {
                            if mode == .dictation {
                                Text(Self.maskWord(w.word))
                                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(Color.black)
                            } else {
                                HStack(spacing: 6) {
                                    Text(w.word)
                                        .font(.system(size: 14, weight: .bold, design: .serif))
                                        .foregroundStyle(Color.black)
                                    let phon = w.phonetic(for: store.settings.accent)
                                    if !phon.isEmpty {
                                        Text(phon)
                                            .font(.system(size: 10.5, design: .monospaced))
                                            .foregroundStyle(Color.gray)
                                    }
                                }
                            }
                            Text([w.pos, w.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                                .font(.system(size: 11.5))
                                .foregroundStyle(Color.black.opacity(0.75))
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.bottom, 6)
                    .overlay(Rectangle().frame(height: 0.5).foregroundStyle(Color.black.opacity(0.12)), alignment: .bottom)
                }
            }
        }
    }

    private static func maskWord(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: " ")
            .map { token -> String in
                let chars = Array(token)
                guard chars.count > 1 else { return "_" }
                var out = String(chars[0])
                for ch in chars.dropFirst() {
                    out.append(ch == "-" || ch == "'" ? String(ch) : "_")
                }
                return out
            }
            .joined(separator: "  ")
    }

    @MainActor
    private func printWorksheet() {
        let printView = NSHostingView(
            rootView: printableSheetContent
                .padding(32)
                .frame(width: 550)
                .background(Color.white)
                .environment(\.colorScheme, .light)
        )
        let fitting = printView.fittingSize
        printView.frame = NSRect(origin: .zero, size: CGSize(width: 550, height: max(760, fitting.height)))

        let printInfo = NSPrintInfo.shared.copy() as! NSPrintInfo
        printInfo.paperSize = NSSize(width: 595, height: 842) // A4 points
        printInfo.topMargin = 24
        printInfo.bottomMargin = 24
        printInfo.leftMargin = 22
        printInfo.rightMargin = 22
        printInfo.isHorizontallyCentered = true
        printInfo.isVerticallyCentered = false

        let op = NSPrintOperation(view: printView, printInfo: printInfo)
        op.showsPrintPanel = true
        op.showsProgressPanel = true
        op.run()
    }
}
