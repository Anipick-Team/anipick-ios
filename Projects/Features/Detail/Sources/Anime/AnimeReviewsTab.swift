import DesignSystem
import ReviewClientInterface
import SwiftUI

/// "리뷰" 탭 (레거시 `ReviewDetailInfoView`). 메뉴·신고·차단 창은 상세 화면이 맨 위에 띄운다
struct AnimeReviewsTab: View {
    let state: AnimeDetailReducer.State
    let imageURL: (Int) -> URL
    let send: (AnimeDetailReducer.Intent) -> Void
    @State private var lineLimit: Int? = 3
    @State private var collapsedHeight: CGFloat = 0
    @State private var fullHeight: CGFloat = 0

    private var ratingCards: [AnimeExternalInfo.RatingCard] {
        return AnimeExternalInfo.ratingCards(state.info?.globalRatings)
    }

    /// 글로벌 평점 영역이 차지하는 높이 (제목 28 + 간격 12 + 카드 88 + 아래 여백 20). 정렬 메뉴 위치 계산에 쓴다
    private static let globalRatingsHeight: CGFloat = 148

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 0) {
                if !ratingCards.isEmpty {
                    globalRatings(ratingCards)
                }

                if state.myReviewContent.isEmpty {
                    ratingBox()
                } else {
                    myReviewCard()
                }

                Spacer().frame(height: 48)

                Rectangle()
                    .frame(maxWidth: .infinity)
                    .frame(height: 5)
                    .foregroundColor(.gray7)
                    .padding(.horizontal, -20)

                Spacer().frame(height: 28)

                HStack(alignment: .center, spacing: 0) {
                    Text("리뷰")
                        .textStyle(size: 24, color: .anipickBlack, weight: .bold)
                        .padding(.trailing, 8)

                    Text("\(state.reviewCount)개")
                        .textStyle(size: 14, color: .gray6)

                    Spacer()

                    Text("스포일러")
                        .textStyle(size: 16, color: .anipickSecondary, weight: .bold)

                    Button {
                        send(.spoilerToggled)
                    } label: {
                        Image(state.showsSpoilers ? .toggleEnable : .toggleDisable)
                    }
                }

                if state.myReviewContent.isEmpty {
                    writeDetailButton()
                        .padding(.top, 16)
                }

                Spacer().frame(height: 32)

                reviewList()
            }

            if state.isSortMenuPresented {
                ReviewSortMenu { send(.sortSelected($0)) }
                    // 리뷰가 없을 때는 "상세 리뷰 남기기" 버튼만큼 목록이 내려간다
                    .padding(
                        .top,
                        (state.myReviewContent.isEmpty ? 422 : 400)
                            + (ratingCards.isEmpty ? 0 : Self.globalRatingsHeight)
                    )
                    .padding(.trailing, 0)
            }
        }
        .background(Color.white)
        .onAppear {
            send(.reviewTabAppeared)
        }
        .onDisappear {
            send(.reviewTabDisappeared)
        }
    }

    // MARK: - 글로벌 평점 (3차 기획 Section 2)

    /// 가로로 넘기는 카드 줄 (Figma `41000_애니 상세-리뷰` 4893:39523 — 카드 128×88, 간격 8)
    private func globalRatings(_ cards: [AnimeExternalInfo.RatingCard]) -> some View {
        return VStack(alignment: .leading, spacing: 12) {
            Text("글로벌 평점")
                .textStyle(size: 20, color: .anipickBlack, weight: .bold)
                .frame(height: 28)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(cards, id: \.sourceKey) { card in
                        ratingCard(card)
                    }
                }
                .padding(.horizontal, 20)
            }
            // 탭 본문의 좌우 여백(20) 밖까지 넘겨 화면 끝에서 잘리게 한다
            .padding(.horizontal, -20)
        }
        .padding(.bottom, 20)
    }

    private func ratingCard(_ card: AnimeExternalInfo.RatingCard) -> some View {
        return VStack(alignment: .leading, spacing: 0) {
            Text(card.title)
                .textStyle(size: 16, color: .anipickBlack, weight: .bold)
                .lineLimit(1)

            if let subtitle = card.subtitle {
                Text(subtitle)
                    .textStyle(size: 11, color: .anipickBlack, weight: .medium)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack(alignment: .center, spacing: 5) {
                Image(.fillPickStar)
                    .resizable()
                    .frame(width: 12, height: 12)

                Text(card.score)
                    .textStyle(size: 14, color: .point, weight: .medium)
                    .lineLimit(1)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(11)
        .frame(minWidth: 128, alignment: .leading)
        .frame(height: 88)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.gray6, lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(card.title) 평점 \(card.score)")
    }

    // MARK: - 내 별점·내 리뷰

    /// 별점 상자와 "별점 남기기"·"수정하기" (Figma 41000_애니 상세-리뷰, 인수 기준 D1~D3)
    private func ratingBox() -> some View {
        let hasSelection = state.pendingRating > 0
        return VStack(spacing: 12) {
            BoundRating(
                rating: Binding(get: { state.pendingRating }, set: { send(.ratingDragged($0)) }),
                fontSize: 22, fontColor: hasSelection ? .point : .gray6, starSize: 31,
                label: hasSelection
                    ? "(\(String(format: "%.1f", state.pendingRating))/5.0)" : "(0/5.0)",
                fontWeight: .semibold
            )
            .allowsHitTesting(state.canPickRating)
            .frame(maxWidth: .infinity)
            .frame(height: 77)
            .background(Color.gray7)
            .cornerRadius(8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("내 별점")
            .accessibilityValue(hasSelection ? "\(state.pendingRating)점" : "선택 안 함")
            .accessibilityAdjustableAction { direction in
                guard state.canPickRating else {
                    return
                }
                let step = direction == .increment ? 0.5 : -0.5
                send(.ratingDragged(min(max(state.pendingRating + step, 0), 5)))
            }

            HStack(spacing: 8) {
                ratingButton("별점 남기기", isEnabled: state.canSubmitRating) {
                    send(.ratingSubmitTapped)
                }
                if state.isRated {
                    ratingButton("수정하기", isEnabled: state.canEditRating) {
                        send(.ratingEditTapped)
                    }
                }
            }
        }
    }

    private func ratingButton(_ title: String, isEnabled: Bool, action: @escaping () -> Void)
        -> some View
    {
        return Button(action: action) {
            Text(title)
                .textStyle(size: 16, color: isEnabled ? .white : .gray6, weight: .medium)
                .frame(maxWidth: .infinity)
                .frame(height: 51)
                .background(isEnabled ? Color.anipickPrimary : Color.gray5)
                .cornerRadius(8)
        }
        .disabled(!isEnabled)
    }

    private func writeDetailButton() -> some View {
        return Button {
            send(.writeDetailTapped)
        } label: {
            Text("상세 리뷰 남기기")
                .textStyle(size: 16, color: .white, weight: .medium)
                .frame(maxWidth: .infinity)
                .frame(height: 51)
                .background(Color.anipickPrimary)
                .cornerRadius(8)
        }
    }

    private func myReviewCard() -> some View {
        return VStack(alignment: .leading, spacing: 0) {
            Text("내 리뷰")
                .textStyle(size: 18, color: .anipickBlack, weight: .black)
                .padding(.bottom, 13)

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    BoundRating(
                        rating: Binding(
                            get: { state.storedRating }, set: { send(.myRatingDragged($0)) }),
                        fontSize: 14, fontColor: .gray8, starSize: 20)

                    Spacer()

                    Text(state.myReviewCreatedAt)
                        .textStyle(size: 12, color: .gray6)
                }
                .padding(.bottom, 16)

                Text(state.myReviewContent)
                    .textStyle(size: 16, color: .anipickBlack, weight: .semibold)
                    .lineLimit(lineLimit)
                    .padding(.bottom, 16)
                    .overlay(heightProbes(state.myReviewContent))

                if fullHeight > collapsedHeight + 1 {
                    HStack(alignment: .center, spacing: 0) {
                        Button {
                            lineLimit = lineLimit == 3 ? nil : 3
                        } label: {
                            HStack(alignment: .center, spacing: 0) {
                                Text("더보기")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.anipickPrimary)
                                    .padding(.trailing, 4)

                                Image(.chevronDownPrimary)
                                    .rotationEffect(lineLimit == 3 ? .degrees(0) : .degrees(180))
                            }
                        }

                        Spacer()
                    }
                    .padding(.bottom, 4)
                }

                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "heart")
                            .resizable()
                            .frame(width: 14, height: 14)
                            .foregroundColor(.gray)

                        Text("\(state.myLikeCount)")
                            .textStyle(size: 14, color: .gray6)
                    }

                    Spacer()

                    GeometryReader { proxy in
                        Button {
                            send(.myReviewMoreTapped(anchorMaxY: proxy.frame(in: .global).maxY))
                        } label: {
                            Image(.moreVerticalGray)
                        }
                        .frame(width: 20, height: 20)
                    }
                    .frame(width: 20, height: 20)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.gray.opacity(0.1))
            )
        }
    }

    // MARK: - 리뷰 목록

    private func reviewList() -> some View {
        return VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 32)

            HStack(alignment: .center, spacing: 0) {
                Spacer()

                Button {
                    send(.sortButtonTapped)
                } label: {
                    HStack(alignment: .center, spacing: 0) {
                        Text(state.reviewSort.rawValue)
                            .padding(.trailing, 4)

                        Image(systemName: state.isSortMenuPresented ? "chevron.up" : "chevron.down")
                            .resizable()
                            .frame(width: 9, height: 6)
                    }
                }
            }
            .textStyle(size: 14, color: .gray8)
            .foregroundColor(Color.gray8)
            .padding(.bottom, 13)
            .padding(.horizontal, 20)

            Spacer().frame(height: 20)

            if state.reviews.count > 0 {
                ForEach(state.reviews, id: \.reviewId) { review in
                    VStack(spacing: 0) {
                        AnimeReviewCell(
                            review: review, profileImageURL: review.profileImageId.map(imageURL),
                            onLikeTapped: { send(.reviewLikeTapped(review, liked: $0)) },
                            onMoreTapped: { send(.reviewMoreTapped(review, anchorMaxY: $0)) }
                        )
                        .onAppear {
                            send(.reviewAppeared(review))
                        }
                        .padding(.bottom, 12)
                        .padding(.horizontal, 20)
                    }
                }
            } else {
                VStack(spacing: 0) {
                    Image(.emptyReviewIcon)
                        .resizable()
                        .frame(width: 150)
                        .padding(.bottom, 30)

                    Text("아직 리뷰가 없어요!\n첫 번째 리뷰의 주인공이 되어볼까요?")
                        .textStyle(size: 14, color: .gray8)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }

            Spacer()
        }
        .background(Color.gray7)
        .padding(.horizontal, -20)
    }

    /// 3줄 높이와 전체 높이를 잰다 (보이지 않음)
    private func heightProbes(_ content: String) -> some View {
        return VStack {
            Text(content)
                .textStyle(size: 14, color: .anipickBlack)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    collapsedHeight = $0
                }
                .hidden()

            Text(content)
                .textStyle(size: 14, color: .anipickBlack)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    fullHeight = $0
                }
                .hidden()
        }
    }
}

/// 리뷰 한 칸 (레거시 상세용 `RecentReviewCell`).
///
/// 레거시 그대로: 좋아요 표시는 칸이 들고 있다(처음 보일 때 서버 값으로 맞추고, 누르면 개수 + 0/1). 별점을 끌어도 표시는 바뀌지 않는다.
struct AnimeReviewCell: View {
    let review: RecentReview
    let profileImageURL: URL?
    let onLikeTapped: (Bool) -> Void
    let onMoreTapped: (Double) -> Void
    @State private var contentLineLimit: Int? = 2
    @State private var collapsedHeight: CGFloat = 0
    @State private var fullHeight: CGFloat = 0
    @State private var isLiked = false
    @State private var addedLike = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 0) {
                stars(review.rating ?? 0.0)

                Spacer()

                ReviewerAvatar(url: profileImageURL)

                Text(review.nickname ?? "--")
                    .foregroundStyle(.anipickBlack)
                    .font(.system(size: 12))
                    .padding(.leading, 4)
            }

            Text(review.createdAt ?? "--")
                .foregroundStyle(.gray6)
                .font(.system(size: 12))

            Spacer().frame(height: 16)

            Text(review.text)
                .lineLimit(contentLineLimit)
                .font(.system(size: 16))
                .foregroundStyle(.anipickBlack)
                .padding(.bottom, 4)
                .overlay(heightProbes(review.text))

            if fullHeight > collapsedHeight + 1 {
                HStack(alignment: .center, spacing: 0) {
                    Button {
                        contentLineLimit = contentLineLimit == 2 ? nil : 2
                    } label: {
                        HStack(alignment: .center, spacing: 0) {
                            Text("더보기")
                                .font(.system(size: 14))
                                .foregroundStyle(.anipickPrimary)
                                .padding(.trailing, 4)

                            Image(.chevronDownPrimary)
                                .rotationEffect(contentLineLimit == 2 ? .degrees(0) : .degrees(180))
                        }
                    }

                    Spacer()
                }
            }

            Spacer().frame(height: 20)

            HStack(alignment: .center, spacing: 0) {
                Button {
                    isLiked.toggle()
                    onLikeTapped(isLiked)
                    addedLike = isLiked ? 1 : 0
                } label: {
                    Image(isLiked ? .fillHeartGreen : .unfilledHeart)
                        .resizable()
                        .frame(width: 16, height: 16)
                        .padding(.trailing, 4)
                }

                if let likeCount = review.likeCount {
                    Text("\(likeCount + addedLike)")
                        .foregroundStyle(.gray6)
                        .font(.system(size: 14))
                }

                Spacer()

                GeometryReader { proxy in
                    Button {
                        onMoreTapped(proxy.frame(in: .global).maxY)
                    } label: {
                        Image(.moreVerticalGray)
                            .frame(width: 20, height: 20)
                    }
                }
                .frame(width: 20, height: 20)
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .background(Color.white)
        .cornerRadius(8)
        .onAppear {
            isLiked = review.isLiked ?? false
        }
    }

    private func stars(_ rating: Double) -> some View {
        return HStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(1...5, id: \.self) { index in
                    starImage(rating, index)
                        .resizable()
                        .frame(width: 20, height: 20)
                }
            }
            // 레거시는 끌면 칸 안의 값만 바꾸고 표시에는 쓰지 않는다
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in })

            Text("\(rating, specifier: "%.1f")")
                .padding(.leading, 8)
                .textStyle(size: 13, color: .gray8)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .allowsTightening(true)
        }
    }

    private func heightProbes(_ content: String) -> some View {
        return VStack {
            Text(content)
                .textStyle(size: 14, color: .anipickBlack)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    collapsedHeight = $0
                }
                .hidden()

            Text(content)
                .textStyle(size: 14, color: .anipickBlack)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    fullHeight = $0
                }
                .hidden()
        }
    }
}

/// 별 5개 (반 개 단위). 레거시 리뷰 화면들과 같은 이미지
func starImage(_ rating: Double, _ index: Int) -> Image {
    if rating >= Double(index) {
        return Image(.fillPickStar)
    } else if rating >= Double(index) - 0.5 {
        return Image(.halfStar)
    } else {
        return Image(.unfillStar)
    }
}

/// 바깥 값에 묶인 별점 (레거시 `StarRatingComponentView2`)
struct BoundRating: View {
    @Binding var rating: Double
    let fontSize: CGFloat
    let fontColor: Color
    let starSize: CGFloat
    /// 별 옆 글자. 없으면 "(x.x)"
    var label: String?
    var fontWeight: Font.Weight?

    var body: some View {
        RatingRow(
            rating: rating, fontSize: fontSize, fontColor: fontColor, starSize: starSize,
            label: label, fontWeight: fontWeight
        ) { value in
            rating = value
        }
    }
}

/// 별 5개와 "(x.x)". 끈 위치를 반 개 단위로 반올림한다 (레거시 updateRating)
private struct RatingRow: View {
    let rating: Double
    let fontSize: CGFloat
    let fontColor: Color
    let starSize: CGFloat
    var label: String?
    var fontWeight: Font.Weight?
    let onDrag: (Double) -> Void

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(1...5, id: \.self) { index in
                        starImage(rating, index)
                            .resizable()
                            .frame(width: starSize, height: starSize)
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let clampedX = min(max(0, value.location.x), starSize * 5)
                            onDrag(
                                (Double(clampedX / starSize) * 2).rounded(.toNearestOrEven) / 2.0)
                        }
                )
            }

            Text(label ?? "(\(String(format: "%.1f", rating)))")
                .textStyle(size: fontSize, color: fontColor, weight: fontWeight)
                .padding(.leading, 8)
                .lineLimit(1)
                .fixedSize()
        }
    }
}

/// 리뷰 정렬 메뉴 (레거시 `SortDropdownView2`)
struct ReviewSortMenu: View {
    let onSelect: (AnimeDetailReducer.ReviewSort) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(AnimeDetailReducer.ReviewSort.allCases, id: \.self) { sort in
                Button {
                    onSelect(sort)
                } label: {
                    Text(sort.rawValue)
                        .textStyle(size: 14, color: .anipickBlack)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .background(Color.white)
                        .padding(.vertical, 13)
                }

                Rectangle()
                    .frame(maxWidth: .infinity)
                    .frame(height: 1)
                    .foregroundColor(.gray7)
                    .padding(.horizontal, 15)
            }
        }
        .background(Color.white)
        .cornerRadius(12)
        .shadow(radius: 4)
        .frame(width: 91)
    }
}

/// 내 리뷰 ⋮ 메뉴 (레거시 `MyReviewPopupView`)
struct MyReviewMenu: View {
    let deleteAction: () -> Void
    let editAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                Button {
                    deleteAction()
                } label: {
                    Text("삭제")
                        .font(.system(size: 14))
                        .foregroundStyle(.anipickBlack)
                        .padding(15)
                }

                Rectangle()
                    .padding(.horizontal, 15)
                    .foregroundStyle(.gray5)
                    .frame(height: 1)

                Button {
                    editAction()
                } label: {
                    Text("수정")
                        .font(.system(size: 14))
                        .foregroundStyle(.anipickBlack)
                        .padding(15)
                }
            }
            .frame(width: 72)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .border(.gray5)
                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
            )
            .cornerRadius(8)
            .padding(.vertical, 13)
            .padding(.horizontal, 16)
            .transition(.opacity.combined(with: .move(edge: .top)))
            .zIndex(1)
        }
    }
}

/// 리뷰 신고 확인 (레거시 `ReportReviewPopupView`)
struct ReportConfirmPopup: View {
    let cancelAction: () -> Void
    let nextAction: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Text("리뷰를 신고하시겠습니까?")
                    .textStyle(size: 20, color: .anipickBlack, weight: .bold)
                    .padding(.bottom, 8)

                Text("신고 시, 리뷰 검토 후 처리됩니다.")
                    .textStyle(size: 14, color: .settingSubTitle)

                Spacer().frame(height: 37)

                HStack {
                    Button {
                        cancelAction()
                    } label: {
                        Text("취소")
                            .textStyle(size: 16, color: .gray6)
                            .frame(maxWidth: .infinity)
                    }

                    Divider()

                    Button {
                        nextAction()
                    } label: {
                        Text("다음")
                            .textStyle(size: 16, color: .anipickPrimary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 22)
            }
            .padding(20)
            .background(Color.white)
            .cornerRadius(16)
            .frame(maxWidth: 300)
        }
    }
}

/// 리뷰 작성자 프로필 (인증 이미지). 받기 전·실패하면 초록 원 (레거시 그대로)
struct ReviewerAvatar: View {
    let url: URL?
    @Environment(\.protectedImageLoader) private var loader
    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 30, height: 30)
                    .clipShape(Circle())
            } else {
                Circle()
                    .frame(width: 30, height: 30)
                    .foregroundStyle(.green)
                    .padding(.trailing, 8)
            }
        }
        .task(id: url) {
            guard let url else {
                return
            }
            image = try? await loader.image(
                for: url, maxPixelSize: Int((30 * displayScale).rounded(.up)))
        }
    }
}
