import SwiftUI
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Concept Board Screen 10: A4WorksheetSheet · Split Live A4 Paper Preview + Inspector Options
struct A4WorksheetSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @State private var mode: WorksheetMode = .dictation
    @State private var columns: Int = 2
    @State private var showPhonetics: Bool = true
    @State private var showAnswerLines: Bool = true
    @State private var showNameDateHeader: Bool = true
    @State private var showWordBank: Bool = false
    @State private var fontSizePt: Double = 11.0

    enum WorksheetMode: String, CaseIterable {
        case dictation = "看中文默写"
        case study = "双语对照表"
    }

    private var sheetWords: [WordItem] {
        Array(store.currentTaskWords.prefix(30))
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left: Live Realistic A4 Paper Preview
            ScrollView {
                printableA4Paper
                    .frame(width: 550, alignment: .topLeading)
                    .padding(30)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    .shadow(color: Color.black.opacity(0.14), radius: 14, y: 4)
                    .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(scheme == .dark ? Color(red: 0.08, green: 0.09, blue: 0.11) : Color(red: 0.91, green: 0.91, blue: 0.90))

            Divider()

            // Right: Worksheet Options Inspector (Screen 10)
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("A4 默写单配置")
                        .font(.system(size: 16, weight: .bold))
                    Text("\(store.deckTitle) · 共 \(sheetWords.count) 词")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                .padding(18)

                Divider()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("卷面类型")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.secondary)
                            Picker("", selection: $mode) {
                                ForEach(WorksheetMode.allCases, id: \.self) { m in
                                    Text(m.rawValue).tag(m)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("排版布局")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.secondary)

                            HStack {
                                Text("栏数")
                                    .font(.system(size: 12.5))
                                Spacer()
                                Picker("", selection: $columns) {
                                    Text("1 栏").tag(1)
                                    Text("2 栏").tag(2)
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 110)
                            }

                            HStack {
                                Text("纸张规格")
                                    .font(.system(size: 12.5))
                                Spacer()
                                Text("A4 (210 × 297 mm)")
                                    .font(.system(size: 11.5, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Divider()

                        VStack(alignment: .leading, spacing: 10) {
                            Text("卷面元素")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.secondary)

                            Toggle("显示音标提示", isOn: $showPhonetics)
                                .font(.system(size: 12.5))
                            Toggle("保留默写下划线", isOn: $showAnswerLines)
                                .font(.system(size: 12.5))
                            Toggle("顶部姓名与日期栏", isOn: $showNameDateHeader)
                                .font(.system(size: 12.5))
                            Toggle("底部乱序词库提示 (Word Bank)", isOn: $showWordBank)
                                .font(.system(size: 12.5))
                        }

                        Divider()

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("正文字号")
                                    .font(.system(size: 12.5))
                                Spacer()
                                Text("\(Int(fontSizePt)) pt")
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            Slider(value: $fontSizePt, in: 9...14, step: 1)
                        }
                    }
                    .padding(18)
                }

                Divider()

                HStack(spacing: 10) {
                    Button("取消") {
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .keyboardShortcut(.cancelAction)

                    Spacer()

                    Button {
                        printWorksheet()
                    } label: {
                        Label("打印 / 导出 PDF", systemImage: "printer.fill")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WKTheme.emerald)
                }
                .padding(16)
            }
            .frame(width: 280)
            .background(WKTheme.surface(scheme))
        }
        #if os(macOS)
        .frame(width: 920, height: 680)
        #else
        .frame(minWidth: 680, minHeight: 540)
        #endif
    }

    private var printableA4Paper: some View {
        let gridCols = Array(repeating: GridItem(.flexible(), spacing: 22), count: columns)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text("FOUNTYPE 思涌 · 词汇默写单 · \(store.deckTitle)")
                        .font(.system(size: fontSizePt + 5, weight: .bold))
                        .foregroundStyle(Color.black)
                    Spacer()
                    Text(mode == .dictation ? "默写卷" : "对照表")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.black.opacity(0.45)))
                        .foregroundStyle(Color.black)
                }

                if showNameDateHeader {
                    HStack {
                        Text("姓名：______________")
                        Spacer()
                        Text("日期：____年___月___日")
                        Spacer()
                        Text("得分：____ / \(sheetWords.count)")
                    }
                    .font(.system(size: fontSizePt - 0.5))
                    .foregroundStyle(Color.black.opacity(0.7))
                    .padding(.top, 2)
                }
            }
            .padding(.bottom, 10)
            .overlay(Rectangle().frame(height: 1.2).foregroundStyle(Color.black.opacity(0.75)), alignment: .bottom)

            LazyVGrid(columns: gridCols, spacing: 12) {
                ForEach(Array(sheetWords.enumerated()), id: \.element.id) { idx, w in
                    HStack(alignment: .top, spacing: 7) {
                        Text("\(idx + 1).")
                            .font(.system(size: fontSizePt - 0.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.gray)
                            .frame(width: 22, alignment: .trailing)

                        VStack(alignment: .leading, spacing: 3) {
                            if mode == .dictation {
                                HStack(spacing: 6) {
                                    Text(showAnswerLines ? Self.maskWord(w.word) : "______________")
                                        .font(.system(size: fontSizePt + 1.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(Color.black)
                                    if showPhonetics {
                                        let phon = w.phonetic(for: store.settings.accent)
                                        if !phon.isEmpty {
                                            Text(phon)
                                                .font(.system(size: fontSizePt - 1.5, design: .monospaced))
                                                .foregroundStyle(Color.gray)
                                        }
                                    }
                                }
                            } else {
                                HStack(spacing: 6) {
                                    Text(w.word)
                                        .font(.system(size: fontSizePt + 2, weight: .bold, design: .serif))
                                        .foregroundStyle(Color.black)
                                    if showPhonetics {
                                        let phon = w.phonetic(for: store.settings.accent)
                                        if !phon.isEmpty {
                                            Text(phon)
                                                .font(.system(size: fontSizePt - 1.5, design: .monospaced))
                                                .foregroundStyle(Color.gray)
                                        }
                                    }
                                }
                            }

                            Text([w.pos, w.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                                .font(.system(size: fontSizePt))
                                .foregroundStyle(Color.black.opacity(0.75))
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.bottom, 6)
                    .overlay(
                        Rectangle()
                            .frame(height: 0.5)
                            .foregroundStyle(showAnswerLines ? Color.black.opacity(0.16) : Color.clear),
                        alignment: .bottom
                    )
                }
            }

            if showWordBank && mode == .dictation && !sheetWords.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("WORD BANK（乱序词库提示区）")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.black.opacity(0.65))
                    let sortedBank = sheetWords.map { $0.word }.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
                    Text(sortedBank.joined(separator: "   ·   "))
                        .font(.system(size: fontSizePt - 0.5, design: .monospaced))
                        .foregroundStyle(Color.black.opacity(0.85))
                        .lineSpacing(4)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.black.opacity(0.035))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.18)))
                .padding(.top, 8)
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
        #if os(macOS)
        let printView = NSHostingView(
            rootView: printableA4Paper
                .padding(30)
                .frame(width: 550)
                .background(Color.white)
                .environment(\.colorScheme, .light)
        )
        let fitting = printView.fittingSize
        printView.frame = NSRect(origin: .zero, size: CGSize(width: 550, height: max(770, fitting.height)))

        let printInfo = NSPrintInfo.shared.copy() as! NSPrintInfo
        printInfo.paperSize = NSSize(width: 595, height: 842)
        printInfo.topMargin = 22
        printInfo.bottomMargin = 22
        printInfo.leftMargin = 22
        printInfo.rightMargin = 22
        printInfo.isHorizontallyCentered = true
        printInfo.isVerticallyCentered = false

        let op = NSPrintOperation(view: printView, printInfo: printInfo)
        op.showsPrintPanel = true
        op.showsProgressPanel = true
        op.run()
        #elseif canImport(UIKit)
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = ImageRenderer(
            content: printableA4Paper
                .padding(24)
                .frame(width: 550)
                .background(Color.white)
                .environment(\.colorScheme, .light)
        )
        renderer.scale = 2.0
        let pdfData = NSMutableData()
        UIGraphicsBeginPDFContextToData(pdfData, pageRect, nil)
        UIGraphicsBeginPDFPage()
        if let ctx = UIGraphicsGetCurrentContext() {
            renderer.render { size, renderFn in
                let scale = min((pageRect.width - 44) / max(1, size.width), (pageRect.height - 44) / max(1, size.height))
                ctx.saveGState()
                ctx.translateBy(x: 22, y: 22)
                ctx.scaleBy(x: scale, y: scale)
                renderFn(ctx)
                ctx.restoreGState()
            }
        }
        UIGraphicsEndPDFContext()

        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = "Fountype A4 默写单"
        info.outputType = .grayscale
        controller.printInfo = info
        controller.printingItem = pdfData as Data
        controller.present(animated: true)
        #endif
    }
}
