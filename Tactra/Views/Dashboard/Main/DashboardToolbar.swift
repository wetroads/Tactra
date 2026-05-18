import SwiftUI

struct DashboardToolbar: ToolbarContent {
    @Binding var filterOptions: FilterOptions
    @Binding var sortOption: DashboardSortOption
    @Binding var showingFilter: Bool
    
    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                showingFilter = true
            } label: {
                Image(systemName: filterOptions == .all ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    .font(.title3)
                    .foregroundColor(.dashboardGold)
            }
        }
        
        ToolbarItem(placement: .principal) {
            Text("Dashboard")
                .font(.avenirLargeTitle)
                .fontWeight(.bold)
                .foregroundColor(.dashboardGold)
        }
        
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                ForEach(DashboardSortOption.allCases, id: \.self) { option in
                    Button {
                        sortOption = option
                    } label: {
                        Label(option.rawValue, systemImage: option.icon)
                        if sortOption == option {
                            Spacer()
                            Image(systemName: "checkmark")
                        }
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.title3)
                    .foregroundColor(.dashboardGold)
            }
        }
    }
}
