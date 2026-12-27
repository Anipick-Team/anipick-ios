import CommunityClientInterface
import DesignSystem
import MVICore
import SwiftUI

/// 커뮤니티 메인의 검색창 아래: 오늘의 방영작 라운지 + 피드 (Figma 커뮤니티 4923:46207)
struct CommunityFeedView: View {
    let store: Store<CommunityFeedReducer>

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                if !store.state.lounge.isEmpty {
                    lounge()
                }
                feed()
            }
        }
        .background(Color.gray7)
        .task {
            store.send(.appeared)
        }
    }

    // MARK: - 라운지

    private func lounge() -> some View {
        return VStack(alignment: .leading, spacing: 16) {
            Text("오늘의 방영작 라운지")
                .textStyle(size: 20, color: .anipickBlack, weight: .bold)
                .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 8) {
                    ForEach(store.state.lounge, id: \.seriesId) { series in
                        loungeCard(series)
                            .onAppear {
                                store.send(.loungeItemAppeared(series))
                            }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    private func loungeCard(_ series: LoungeSeries) -> some View {
        return VStack(alignment: .leading, spacing: 8) {
            cover(series.coverImageUrl)

            Text(series.title ?? "제목 없음")
                .textStyle(size: 15, color: .anipickBlack, weight: .medium)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(height: 40, alignment: .top)

            if let episodeText = CommunityFeedReducer.episodeText(series.episode) {
                Text(episodeText)
                    .textStyle(size: 12, color: .gray6)
            }
        }
        .frame(width: 114, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            store.send(.loungeTapped(series))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private func cover(_ urlString: String?) -> some View {
        if let urlString, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: 114, height: 164)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                default:
                    coverPlaceholder()
                }
            }
        } else {
            coverPlaceholder()
        }
    }

    private func coverPlaceholder() -> some View {
        return RoundedRectangle(cornerRadius: 8)
            .foregroundColor(.gray5)
            .frame(width: 114, height: 164)
    }

    // MARK: - 피드

    private func feed() -> some View {
        return VStack(alignment: .leading, spacing: 16) {
            tabs()
            feedContent()
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tabs() -> some View {
        return HStack(spacing: 4) {
            ForEach(CommunityFeed.allCases, id: \.self) { tab in
                let isSelected = tab == store.state.tab
                Button {
                    store.send(.tabSelected(tab))
                } label: {
                    Text(tab.title)
                        .textStyle(
                            size: 14, color: isSelected ? .white : .anipickBlack,
                            weight: isSelected ? .semibold : .regular
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(isSelected ? Color.anipickPrimary : Color.clear)
                        .cornerRadius(8)
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private func feedContent() -> some View {
        if store.state.posts.isEmpty {
            if store.state.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else if let errorMessage = store.state.errorMessage {
                VStack(spacing: 12) {
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundColor(.gray6)
                    Button("다시 시도") {
                        store.send(.retryTapped)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.anipickPrimary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                Text(store.state.tab.emptyMessage)
                    .font(.system(size: 14))
                    .foregroundColor(.gray6)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            }
        } else {
            ForEach(store.state.posts) { post in
                CommunityFeedPostCard(
                    feedPost: post, isHidden: store.state.isHidden(post),
                    onReveal: { store.send(.spoilerTapped(postId: post.id)) }
                )
                .contentShape(Rectangle())
                .onTapGesture {
                    store.send(.postTapped(post))
                }
                .onAppear {
                    store.send(.postAppeared(post))
                }
            }
        }
    }
}

/// 피드 글 한 칸 (Figma review_card). 스포일러 글은 가림 상자를 눌러야 내용이 보인다
struct CommunityFeedPostCard: View {
    let feedPost: CommunityFeedPost
    let isHidden: Bool
    let onReveal: () -> Void

    private var post: CommunityPost {
        return feedPost.post
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                CommunityProfileAvatar(imageURL: post.authorImageURL, size: 28)

                Text(post.authorName)
                    .textStyle(size: 14, color: .anipickBlack)
                    .lineLimit(1)

                Spacer()

                Text(post.date)
                    .textStyle(size: 12, color: .gray6)
            }

            if let seriesTitle = feedPost.seriesTitle, !seriesTitle.isEmpty {
                Text(seriesTitle)
                    .textStyle(size: 13, color: .anipickBlack)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.gray7)
                    .clipShape(Capsule())
            }

            if isHidden {
                spoilerCover()
            } else {
                content()
            }

            HStack(spacing: 0) {
                reactionItem(icon: "eye", count: feedPost.viewCount, label: "조회")
                Text("  |  ").textStyle(size: 13, color: .gray6)
                reactionItem(icon: "heart", count: post.likeCount, label: "좋아요")
                Text("  |  ").textStyle(size: 13, color: .gray6)
                reactionItem(icon: "bubble.left", count: post.commentCount, label: "댓글")

                Spacer()

                if post.isSpoiler {
                    SpoilerTag()
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(12)
    }

    private func content() -> some View {
        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                if !post.title.isEmpty {
                    Text(post.title)
                        .textStyle(size: 15, color: .anipickBlack, weight: .medium)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !post.content.isEmpty {
                    Text(post.content)
                        .textStyle(size: 14, color: .gray6)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let thumbnailURL = post.thumbnailURL {
                thumbnail(thumbnailURL)
            }
        }
    }

    private func spoilerCover() -> some View {
        return Button {
            onReveal()
        } label: {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    SpoilerTag()
                    Text("가 포함된 글입니다.")
                        .textStyle(size: 15, color: .anipickBlack, weight: .medium)
                }
                Text("클릭하여 내용 보기")
                    .textStyle(size: 12, color: .anipickPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .background(Color.gray7)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("스포일러가 포함된 글입니다. 눌러서 내용 보기")
    }

    private func reactionItem(icon: String, count: Int, label: String) -> some View {
        return HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundColor(.gray6)
            Text("\(count)")
                .textStyle(size: 13, color: .gray6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label) \(count)")
    }

    private func thumbnail(_ url: URL) -> some View {
        return ZStack(alignment: .bottomTrailing) {
            ProtectedRemoteImage(url: url)
                .frame(width: 90, height: 90)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            // 사진이 2장 이상이면 썸네일 외 나머지 장수를 표시 (A8)
            if post.imageCount >= 2 {
                Text("+\(post.imageCount - 1)")
                    .textStyle(size: 11, color: .white, weight: .semibold)
                    .frame(minWidth: 24, minHeight: 24)
                    .padding(.horizontal, 2)
                    .background(Color.anipickBlack.opacity(0.9))
                    .clipShape(Capsule())
                    .padding(6)
                    .accessibilityLabel("사진 \(post.imageCount)장")
            }
        }
    }
}
