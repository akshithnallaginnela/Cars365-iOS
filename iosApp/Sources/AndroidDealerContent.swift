import SwiftUI

struct HomeDealerContent: View {
    let openBuy: () -> Void
    @ObservedObject private var dealer = DealerStore.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !dealer.reviews.isEmpty {
                AndroidLabel(key: "reviews_title", size: 18, weight: .bold)
                ForEach(dealer.reviews.prefix(5)) { review in
                    AndroidCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(review.customerName).font(Cars365Style.font(14, .bold))
                            Text(String(repeating: "★", count: max(0, min(5, review.rating)))).foregroundStyle(.orange)
                            Text(review.review).font(Cars365Style.font(13))
                        }
                    }
                }
            }
            ForEach(videos, id: \.url) { video in
                Link(destination: video.url) {
                    HStack(spacing: 12) {
                        Image(systemName: "play.rectangle.fill").font(.system(size: 30)).foregroundStyle(.red)
                        Text(video.title).font(Cars365Style.font(14, .semibold))
                        Spacer(); MaterialIcon(name: "chevron_right", size: 18)
                    }.padding(16).background(.white, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Cars365Style.border))
                }.buttonStyle(.plain)
            }
            Button(action: openBuy) {
                HStack { AndroidLabel(key: "view_more_cars", size: 14, weight: .bold); MaterialIcon(name: "arrow_forward", size: 16) }
            }.buttonStyle(BrandButtonStyle(outlined: true))
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 8) { social(true); social(false) }
                VStack(spacing: 8) { social(true); social(false) }
            }
            DealerJourneyCard(settings: dealer.settings)
            DealerHandovers(media: dealer.media)
        }.padding(.top, 8)
    }
    private var videos: [(title: String, url: URL)] {
        (dealer.settings["showcaseVideos"] ?? "").split(separator: "\n").compactMap { line in
            let parts = line.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
            let raw = String(parts.last ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: raw), url.scheme == "https", url.host != nil else { return nil }
            let title = parts.count > 1 ? String(parts[0]).trimmingCharacters(in: .whitespacesAndNewlines) : ""
            return (title.isEmpty ? "CARS 365 video" : title, url)
        }
    }
    private func social(_ instagram: Bool) -> some View {
        DealerSocialCard(instagram: instagram, settings: dealer.settings)
    }
}

private struct DealerSocialCard: View {
    let instagram: Bool
    let settings: [String: String]
    private var tint: Color { Color(hex: instagram ? 0xC13584 : 0xE00000) }
    private var destination: URL {
        let fallback = instagram ? "https://www.instagram.com/markandeya_car_bazar" : "https://www.youtube.com/@markandeyacarbazar"
        if let raw = settings[instagram ? "instagramUrl" : "youtubeUrl"], let url = URL(string: raw), url.scheme == "https", url.host != nil { return url }
        return URL(string: fallback)!
    }
    var body: some View {
        Link(destination: destination) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    socialIcon
                    VStack(alignment: .leading, spacing: 1) {
                        AndroidLabel(key: instagram ? "follow_us_on" : "subscribe_to_our", size: 10).foregroundStyle(Cars365Style.secondary)
                        AndroidLabel(key: instagram ? "instagram" : "youtube_channel", size: 11, weight: .bold)
                        AndroidLabel(key: instagram ? "instagram_handle" : "youtube_handle", size: 9, weight: .semibold).foregroundStyle(tint).lineLimit(1)
                        if let count = settings[instagram ? "instagramFollowers" : "youtubeSubscribers"].flatMap(Int64.init), count > 0 {
                            Text("\(count.formatted()) \(instagram ? "followers" : "subscribers")").font(Cars365Style.font(10)).foregroundStyle(Cars365Style.secondary)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack {
                    Spacer(minLength: 0)
                    HStack(spacing: 4) { AndroidLabel(key: instagram ? "follow_now" : "watch_now", size: 11, weight: .bold); MaterialIcon(name: "arrow_forward", size: 12) }
                        .padding(.horizontal, 10).padding(.vertical, 6).overlay(Capsule().stroke(tint))
                }.foregroundStyle(tint)
            }.padding(10).frame(minWidth: 142, maxWidth: .infinity, alignment: .leading)
                .background(.white, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Cars365Style.border))
        }.buttonStyle(.plain).foregroundStyle(Cars365Style.ink)
    }
    private var socialIcon: some View {
        ZStack {
            if instagram {
                RoundedRectangle(cornerRadius: 8).fill(LinearGradient(colors: [.purple, .pink, .orange], startPoint: .topTrailing, endPoint: .bottomLeading))
                RoundedRectangle(cornerRadius: 5).stroke(.white, lineWidth: 2).padding(6)
                Circle().stroke(.white, lineWidth: 2).padding(11)
                Circle().fill(.white).frame(width: 3, height: 3).offset(x: 7, y: -7)
            } else {
                RoundedRectangle(cornerRadius: 6).fill(.red).frame(height: 23)
                Image(systemName: "play.fill").font(.system(size: 13)).foregroundStyle(.white)
            }
        }.frame(width: 32, height: 32).accessibilityHidden(true)
    }
}

private struct DealerJourneyCard: View {
    let settings: [String: String]
    private var counters: [(key: String, value: Int64, icon: String)] {
        [("yearsInBusiness", "home_stat_years", "directions_car"), ("totalCarsSold", "home_stat_delivered", "groups"), ("teamMembers", "home_stat_team", "groups"), ("carsSoldMonthly", "home_stat_monthly", "trending_up")].compactMap { source, label, icon in
            guard let value = settings[source].flatMap(Int64.init), value > 0 else { return nil }
            return (label, value, icon)
        }
    }
    var body: some View {
        if !counters.isEmpty {
            VStack(spacing: 6) {
                AndroidLabel(key: "home_journey_title", size: 11).tracking(2).foregroundStyle(Cars365Style.green)
                AndroidLabel(key: "home_journey_trusted", size: 22, weight: .bold).multilineTextAlignment(.center)
                AndroidLabel(key: "home_journey_detail", size: 12).multilineTextAlignment(.center).foregroundStyle(Cars365Style.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))], spacing: 6) {
                    ForEach(counters, id: \.key) { item in
                        VStack(spacing: 3) {
                            MaterialIcon(name: item.icon, size: 22).foregroundStyle(Cars365Style.green)
                            Text(item.value.formatted() + "+").font(Cars365Style.font(16, .bold))
                            AndroidLabel(key: item.key, size: 10).multilineTextAlignment(.center).foregroundStyle(Cars365Style.secondary)
                        }.frame(maxWidth: .infinity).padding(10).background(.white, in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }.padding(10).background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}

private struct DealerHandovers: View {
    let media: [DealerMedia]
    @State private var page = 0
    @State private var gallery: Int?
    private var remote: [DealerMedia] { media.filter { $0.slot == "handover" }.sorted { ($0.sortOrder, $0.id) < ($1.sortOrder, $1.id) } }
    private var count: Int { remote.isEmpty ? 27 : remote.count }
    private var pages: Int { (count + 3) / 4 }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                MaterialIcon(name: "groups").foregroundStyle(Cars365Style.green)
                AndroidLabel(key: "happy_customers_title", size: 16, weight: .bold)
                Spacer(minLength: 0)
                Button { gallery = 0 } label: { HStack(spacing: 4) { AndroidLabel(key: "view_all", size: 13); MaterialIcon(name: "arrow_forward", size: 18) } }.buttonStyle(.plain).foregroundStyle(Cars365Style.green)
            }
            AndroidLabel(key: "happy_customers_detail", size: 12).foregroundStyle(Cars365Style.secondary)
            GeometryReader { geometry in
            let width = max(0, (geometry.size.width - 18) / 4)
            TabView(selection: $page) {
                ForEach(0..<pages, id: \.self) { p in
                    HStack(spacing: 6) {
                        ForEach(0..<4, id: \.self) { offset in
                            let index = p * 4 + offset
                            if index < count {
                                Button { gallery = index } label: { photo(index).frame(width: width, height: width / 0.65).background(.white).clipShape(RoundedRectangle(cornerRadius: 10)) }
                                    .buttonStyle(.plain).accessibilityLabel("Customer vehicle handover \(index + 1)")
                            } else { Color.clear.frame(width: width, height: width / 0.65) }
                        }
                    }.tag(p)
                }
            }.tabViewStyle(.page(indexDisplayMode: .never))
            }.aspectRatio(2.6, contentMode: .fit)
            HStack(spacing: 5) { ForEach(0..<pages, id: \.self) { p in Circle().fill(page == p ? Cars365Style.green : Cars365Style.green.opacity(0.2)).frame(width: 6, height: 6) } }.frame(maxWidth: .infinity)
        }.padding(12).background(Cars365Style.paleGreen, in: RoundedRectangle(cornerRadius: 18))
            .onChange(of: count) { value in page = min(page, (value - 1) / 4); if let selected = gallery { gallery = min(selected, value - 1) } }
            .fullScreenCover(isPresented: Binding(get: { gallery != nil }, set: { if !$0 { gallery = nil } })) {
                VStack(spacing: 0) {
                    HStack { AndroidLabel(key: "happy_customers_title", size: 20, weight: .bold); Spacer(); Button("Close") { gallery = nil } }.padding(20)
                    TabView(selection: Binding(get: { gallery ?? 0 }, set: { gallery = $0 })) {
                        ForEach(0..<count, id: \.self) { index in photo(index).padding(16).tag(index) }
                    }.tabViewStyle(.page)
                }.background(Cars365Style.surface)
            }
    }
    @ViewBuilder private func photo(_ index: Int) -> some View {
        if remote.isEmpty {
            Image(String(format: "customer_handover_%02d", index + 1)).resizable().scaledToFit()
        } else {
            AsyncImage(url: URL(string: remote[index].url)) { image in image.resizable().scaledToFit() } placeholder: { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
        }
    }
}
