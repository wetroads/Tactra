// Tactra/Views/Dashboard/Main/DashboardHeader.swift — 20 Apr 2026 a5
import SwiftUI

struct DashboardHeader: View {
    @Binding var groupOption: DashboardGroupOption
    @Binding var sortOption: DashboardSortOption
    @Binding var searchText: String
    @Binding var showingSearch: Bool
    let activeCount: Int
    let hasData: Bool
    var onReset: (() -> Void)? = nil

    @FocusState private var searchFocused: Bool

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: Date())
    }

    var body: some View {
        VStack(spacing: 12) {
            // Top tile
            HStack {
                // Search button
                if hasData {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showingSearch.toggle()
                        if !showingSearch { searchText = "" }
                    }
                    if showingSearch {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            searchFocused = true
                        }
                    }
                } label: {
                    Image(systemName: showingSearch ? "magnifyingglass.circle.fill" : "magnifyingglass")
                        .font(.subheadline)
                        .foregroundColor(.dashboardGold)
                        .frame(width: 32, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.ultraThinMaterial.opacity(0.7))
                                .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
                        )
                }
                } else {
                    Color.clear.frame(width: 32, height: 28)
                }

                Spacer()

                // Title block
                VStack(spacing: 2) {
                    Text("Tactra")
                        .font(.custom("Avenir-Light", size: 26))
                        .foregroundColor(.dashboardGold)

                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [.clear, .dashboardGold, .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 1)
                        .padding(.horizontal, 8)

                    HStack(spacing: 6) {
                        Text(formattedDate)
                            .font(.custom("Avenir", size: 11))
                            .foregroundColor(.secondary)

                        Text("·")
                            .foregroundColor(.secondary)
                            .font(.custom("Avenir", size: 11))

                        Text("\(activeCount) active")
                            .font(.custom("Avenir-Medium", size: 11))
                            .foregroundColor(.dashboardGold.opacity(0.8))
                    }
                }

                Spacer()

                // Sort button
                if hasData {
                Menu {
                    ForEach(DashboardSortOption.allCases, id: \.self) { option in
                        Button {
                            sortOption = option
                        } label: {
                            Label(option.rawValue, systemImage: option.icon)
                                .font(.avenirBody)
                            if sortOption == option {
                                Spacer()
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.subheadline)
                        .foregroundColor(.dashboardGold)
                        .frame(width: 32, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.ultraThinMaterial.opacity(0.7))
                                .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
                        )
                }
                } else {
                    Color.clear.frame(width: 32, height: 28)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
            )
            .padding(.horizontal, 16)

            // Search bar — shown when search is active
            if showingSearch {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.subheadline)
                    TextField("Search", text: $searchText)
                        .font(.avenirBody)
                        .focused($searchFocused)
                        .autocorrectionDisabled()
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.ultraThinMaterial)
                        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                )
                .padding(.horizontal, 16)
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            // Group selector tile
            DashboardGroupSelector(groupOption: $groupOption, onReset: onReset)
                .background(
                    RoundedRectangle(cornerRadius: 30)
                        .fill(.ultraThinMaterial)
                        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                )
                .padding(.horizontal, 16)
        }
        .onChange(of: hasData) { _, newValue in
            if !newValue && showingSearch {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showingSearch = false
                    searchText = ""
                }
            }
        }
        .padding(.top, 12)
        .background(Color.clear)
    }
}
