import SwiftUI
import UniformTypeIdentifiers

struct ReportFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let report: OpticalReport

    init(_ report: OpticalReport) {
        self.report = report
    }

    init(configuration: ReadConfiguration) throws {
        report = try OpticalReport.parse(configuration.file.regularFileContents ?? Data())
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: try report.jsonData())
    }
}
