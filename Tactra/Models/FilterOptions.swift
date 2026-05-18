// Tactra/Models/FilterOptions.swift — 06 Mar 2026 20:12 AEDT
import Foundation

struct FilterOptions: OptionSet {
    let rawValue: Int
    
    static let query = FilterOptions(rawValue: 1 << 0)
    static let submitted = FilterOptions(rawValue: 1 << 1)
    static let discussing = FilterOptions(rawValue: 1 << 2)
    static let passed = FilterOptions(rawValue: 1 << 3)
    static let meetingSet = FilterOptions(rawValue: 1 << 4)
    static let optioned = FilterOptions(rawValue: 1 << 5)
    static let assistantRead = FilterOptions(rawValue: 1 << 6)
    static let coverageDone = FilterOptions(rawValue: 1 << 7)
    static let execRead = FilterOptions(rawValue: 1 << 8)
    static let negotiating = FilterOptions(rawValue: 1 << 9)
    static let theSilentNo = FilterOptions(rawValue: 1 << 10)
    static let call = FilterOptions(rawValue: 1 << 11)
    static let leftMessage = FilterOptions(rawValue: 1 << 12)

    static let all: FilterOptions = [.query, .submitted, .discussing, .passed, .meetingSet, .optioned, .assistantRead, .coverageDone, .execRead, .negotiating, .theSilentNo, .call, .leftMessage]

    var description: String {
        var cases: [String] = []
        if contains(.query) { cases.append("Query") }
        if contains(.submitted) { cases.append("Submitted") }
        if contains(.discussing) { cases.append("Discussing") }
        if contains(.passed) { cases.append("Passed") }
        if contains(.meetingSet) { cases.append("Meeting Set") }
        if contains(.optioned) { cases.append("Optioned") }
        if contains(.assistantRead) { cases.append("Assistant Read") }
        if contains(.coverageDone) { cases.append("Coverage Done") }
        if contains(.execRead) { cases.append("Exec Read") }
        if contains(.negotiating) { cases.append("Negotiating") }
        if contains(.theSilentNo) { cases.append("The Silent No") }
        if contains(.call) { cases.append("Call") }
        if contains(.leftMessage) { cases.append("Left Message") }
        return cases.joined(separator: ", ")
    }
}
