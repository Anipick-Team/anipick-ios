import DesignSystem
import MVICore
import MyInfoClientInterface
import SwiftUI

/// 레거시 `ToWatchListView`·`WatchingListView`·`FinishedWatchingListView`와 같은 배치
struct WatchListView: View {
    @State private var store: Store<WatchListReducer>

    init(state: WatchListReducer.State, reducer: WatchListReducer) {
        _store = State(initialValue: Store(initialState: state, reducer: reducer))
    }

    var body: some View {
        ListScaffold(
            title: store.state.title,
            countText: "총 \(store.state.count)개",
            onBack: { store.send(.backTapped) },
            accessory: {
                if store.state.showsSort {
                    sortButton()
                }
            },
            content: {
                if store.state.count == 0 {
                    emptyView()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: ListGrid.columns, spacing: 24) {
                            ForEach(store.state.items, id: \.self) { item in
                                cell(item)
                                    .onAppear {
                                        store.send(.itemAppeared(item))
                                    }
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .overlay(alignment: .topTrailing) {
                        if store.state.isSortMenuPresented {
                            sortMenu()
                        }
                    }
                }
            }
        )
        .onAppear {
            store.send(.appeared)
        }
    }

    // MARK: - 정렬 (다 본 애니만, Figma 시청 목록_ 다 본 애니 4893:55167)

    private func sortButton() -> some View {
        return Button {
            store.send(.sortButtonTapped)
        } label: {
            HStack(spacing: 4) {
                Text(store.state.sort.title)
                    .textStyle(size: 14, color: .gray8)
                Image(
                    systemName: store.state.isSortMenuPresented ? "chevron.up" : "chevron.down"
                )
                .resizable()
                .frame(width: 9, height: 6)
                .foregroundColor(.gray8)
            }
            .contentShape(Rectangle())
        }
        .accessibilityLabel("정렬 \(store.state.sort.title)")
    }

    /// 목록 위에 겹쳐 띄운다. 메뉴 바깥을 누르면 닫는다
    private func sortMenu() -> some View {
        return ZStack(alignment: .topTrailing) {
            Color.black.opacity(0.001)
                .contentShape(Rectangle())
                .onTapGesture {
                    store.send(.sortMenuDismissed)
                }
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                ForEach(FinishedSort.allCases, id: \.self) { sort in
                    Button {
                        store.send(.sortSelected(sort))
                    } label: {
                        Text(sort.title)
                            .textStyle(
                                size: 14, color: .anipickBlack,
                                weight: sort == store.state.sort ? .semibold : nil
                            )
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 9)
                            .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(sort == store.state.sort ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
            .frame(width: 116)
            .background(Color.white)
            .cornerRadius(8)
            .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 2)
            .offset(y: -12)
        }
    }

    private var emptyIcon: ImageResource {
        switch store.state.status {
        case .watchList:
            return .emptyToWatchListIcon
        case .watching:
            return .emptyViewIcon
        case .finished:
            return .emptyFinishedIcon
        }
    }

    private func emptyView() -> some View {
        return VStack(spacing: 0) {
            Spacer()

            Image(emptyIcon)
                .resizable()
                .frame(width: 148, height: 148)
                .padding(.bottom, 28)

            Text(store.state.emptyMessage)
                .textStyle(size: 16, color: .gray8)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func cell(_ item: MyAnime) -> some View {
        return Button {
            store.send(.itemTapped(item))
        } label: {
            if store.state.status == .finished {
                VStack(alignment: .leading, spacing: 0) {
                    TitledCoverImage(
                        url: item.coverImageUrl, width: nil, height: 162, title: item.title)
                    ratingRow(item.myRating)
                }
            } else {
                TitledCoverImage(
                    url: item.coverImageUrl, width: nil, height: 162, title: item.title)
            }
        }
    }

    /// 다 본 애니만 (W6)
    @ViewBuilder
    private func ratingRow(_ rating: Double?) -> some View {
        if let rating {
            HStack(spacing: 0) {
                Text("내 평가")
                    .textStyle(size: 12, color: .gray8)
                    .padding(.trailing, 4)

                Image(.fillPickStar)
                    .resizable()
                    .frame(width: 12, height: 12)
                    .padding(.trailing, 2)

                Text("\(rating, specifier: "%.1f")")
                    .textStyle(size: 14, color: .point)

                Spacer()
            }
        } else {
            HStack(spacing: 0) {
                Text("아직 평가가 없어요.")
                    .textStyle(size: 12, color: .gray8)
                    .padding(.trailing, 4)

                Spacer()
            }
        }
    }
}
