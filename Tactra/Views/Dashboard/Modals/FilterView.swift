// Tactra/Views/Dashboard/Modals/FilterView.swift — 10 Mar 2026 a2
import SwiftUI

struct FilterView: View {
    @Binding var filterOptions: FilterOptions
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Query", isOn: Binding(
                        get: { filterOptions.contains(.query) },
                        set: { if $0 { filterOptions.insert(.query) } else { filterOptions.remove(.query) } }
                    ))
                    .font(.avenirBody)

                    Toggle("Submitted", isOn: Binding(
                        get: { filterOptions.contains(.submitted) },
                        set: { if $0 { filterOptions.insert(.submitted) } else { filterOptions.remove(.submitted) } }
                    ))
                    .font(.avenirBody)

                    Toggle("Left Message", isOn: Binding(
                        get: { filterOptions.contains(.leftMessage) },
                        set: { if $0 { filterOptions.insert(.leftMessage) } else { filterOptions.remove(.leftMessage) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Discussing", isOn: Binding(
                        get: { filterOptions.contains(.discussing) },
                        set: { if $0 { filterOptions.insert(.discussing) } else { filterOptions.remove(.discussing) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Passed", isOn: Binding(
                        get: { filterOptions.contains(.passed) },
                        set: { if $0 { filterOptions.insert(.passed) } else { filterOptions.remove(.passed) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Meeting Set", isOn: Binding(
                        get: { filterOptions.contains(.meetingSet) },
                        set: { if $0 { filterOptions.insert(.meetingSet) } else { filterOptions.remove(.meetingSet) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Optioned", isOn: Binding(
                        get: { filterOptions.contains(.optioned) },
                        set: { if $0 { filterOptions.insert(.optioned) } else { filterOptions.remove(.optioned) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Assistant Read", isOn: Binding(
                        get: { filterOptions.contains(.assistantRead) },
                        set: { if $0 { filterOptions.insert(.assistantRead) } else { filterOptions.remove(.assistantRead) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Coverage Done", isOn: Binding(
                        get: { filterOptions.contains(.coverageDone) },
                        set: { if $0 { filterOptions.insert(.coverageDone) } else { filterOptions.remove(.coverageDone) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Exec Read", isOn: Binding(
                        get: { filterOptions.contains(.execRead) },
                        set: { if $0 { filterOptions.insert(.execRead) } else { filterOptions.remove(.execRead) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Negotiating", isOn: Binding(
                        get: { filterOptions.contains(.negotiating) },
                        set: { if $0 { filterOptions.insert(.negotiating) } else { filterOptions.remove(.negotiating) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("The Silent No", isOn: Binding(
                        get: { filterOptions.contains(.theSilentNo) },
                        set: { if $0 { filterOptions.insert(.theSilentNo) } else { filterOptions.remove(.theSilentNo) } }
                    ))
                    .font(.avenirBody)
                    
                    Toggle("Call", isOn: Binding(
                        get: { filterOptions.contains(.call) },
                        set: { if $0 { filterOptions.insert(.call) } else { filterOptions.remove(.call) } }
                    ))
                    .font(.avenirBody)
                }
                
                Section {
                    Button("Clear All") {
                        filterOptions = []
                    }
                    .font(.avenirBody)
                    
                    Button("Select All") {
                        filterOptions = .all
                    }
                    .font(.avenirBody)
                }
            }
            .navigationTitle("Filter by Status")
            .navigationBarTitleDisplayMode(.inline)
            .tint(.scriptBlue)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.avenirBody)
                }
            }
        }
    }
}
