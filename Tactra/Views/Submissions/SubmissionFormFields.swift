import SwiftUI

// This file contains reusable form components for submission views

struct DraftFields: View {
    @Binding var draftNumber: String
    @Binding var useDraftDate: Bool
    @Binding var draftDate: Date
    
    var body: some View {
        Section(header: Text("Draft / Version").font(.avenirBody)) {
            TextField("Draft number (e.g., 1, 2, 3)", text: $draftNumber)
                .font(.avenirBody)
                .keyboardType(.numberPad)
            
            Toggle("Use draft date", isOn: $useDraftDate)
                .font(.avenirBody)
            
            if useDraftDate {
                DatePicker("Draft date", selection: $draftDate, displayedComponents: .date)
                    .font(.avenirBody)
            }
        }
    }
}

struct FollowUpSlider: View {
    @Binding var followUpDays: Int
    let range: ClosedRange<Int>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Follow up after: \(followUpDays) days")
                .font(.avenirHeadline)
                .foregroundColor(.dashboardGold)
            
            Slider(
                value: Binding(
                    get: { Double(followUpDays) },
                    set: { newValue in
                        followUpDays = min(range.upperBound, max(range.lowerBound, Int(newValue)))
                    }
                ),
                in: Double(range.lowerBound)...Double(range.upperBound),
                step: 1
            )
            .tint(.dashboardGold)
            
            if let followUpDate = Calendar.current.date(byAdding: .day, value: followUpDays, to: Date()) {
                Text("Follow-up will be: \(followUpDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
}

struct MethodPicker: View {
    @Binding var method: String
    let methods: [String]
    
    var body: some View {
        Picker("Method", selection: $method) {
            ForEach(methods, id: \.self) { method in
                Text(method.capitalized)
                    .font(.avenirBody)
            }
        }
    }
}

struct StatusPicker: View {
    @Binding var status: String
    let statuses: [String]
    
    var body: some View {
        Picker("Status", selection: $status) {
            ForEach(statuses, id: \.self) { status in
                Text(status.capitalized)
                    .font(.avenirBody)
            }
        }
    }
}
