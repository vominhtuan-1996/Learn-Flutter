import UIKit
import UserNotifications

// Advanced templates. CustomNotificationService (Dart) sends their data as a JSON
// object in the notification payload; keys are listed in each view.

// MARK: - Base

/// Title, body, custom content, then buttons.
class AdvancedNotificationView: UIView, NotificationViewType {

    var onOpen:        (() -> Void)?
    var onDismiss:     (() -> Void)?
    var onSizeChanged: (() -> Void)?
    /// Offers a system button that sends a result to the app (action id, title).
    /// An extension cannot message the app itself; a tapped action is forwarded.
    var onOfferSubmit: ((String, String) -> Void)?

    let tint: UIColor
    let titleLabel = UILabel()
    let bodyLabel  = UILabel()
    let openButton = UIButton(type: .system)
    /// Subclasses add their content here.
    let content = UIStackView()

    init(tint: UIColor, openTitle: String) {
        self.tint = tint
        super.init(frame: .zero)
        LiquidGlass.applyBackground(to: self, tint: tint)

        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = .label
        titleLabel.numberOfLines = 2
        bodyLabel.font = .systemFont(ofSize: 13)
        bodyLabel.textColor = .secondaryLabel
        bodyLabel.numberOfLines = 3
        content.axis = .vertical
        content.spacing = 8

        openButton.setTitle(openTitle, for: .normal)
        LiquidGlass.styleButton(openButton, tint: tint)
        openButton.addTarget(self, action: #selector(didTapOpen), for: .touchUpInside)
        let skipButton = UIButton(type: .system)
        skipButton.setTitle("Bỏ qua", for: .normal)
        LiquidGlass.styleButton(skipButton, tint: tint, secondary: true)
        skipButton.addTarget(self, action: #selector(didTapSkip), for: .touchUpInside)

        let buttons = UIStackView(arrangedSubviews: [openButton, skipButton])
        buttons.spacing = 8
        buttons.distribution = .fillEqually
        buttons.heightAnchor.constraint(equalToConstant: 40).isActive = true

        let stack = UIStackView(arrangedSubviews: [titleLabel, bodyLabel, content, buttons])
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(12, after: bodyLabel)
        stack.setCustomSpacing(12, after: content)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        // Below required: the controller first gives the view a fixed 200pt frame.
        let bottom = stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        bottom.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            bottom,
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func apply(notification: UNNotification) {
        let c = notification.request.content
        titleLabel.text = c.title
        bodyLabel.text  = c.body
        let json = (c.userInfo["payload"] as? String)?.data(using: .utf8)
        let data = json.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        render(data ?? [:])
    }

    func render(_ data: [String: Any]) {}

    @objc private func didTapOpen() { onOpen?() }
    @objc private func didTapSkip() { onDismiss?() }
}

// MARK: - Progress — steps: [String], current: Int (0-based)

final class ProgressNotificationView: AdvancedNotificationView {

    init() { super.init(tint: NotifColor.green, openTitle: "Xem chi tiết") }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func render(_ data: [String: Any]) {
        let steps = data["steps"] as? [String] ?? []
        let current = data["current"] as? Int ?? 0
        guard !steps.isEmpty else { return }

        let row = UIStackView()
        row.distribution = .fillEqually
        row.alignment = .top
        for (i, name) in steps.enumerated() {
            let icon = UIImageView()
            icon.contentMode = .scaleAspectFit
            let symbol = i < current ? "checkmark.circle.fill" : i == current ? "circle.inset.filled" : "circle"
            LiquidGlass.styleIcon(icon, name: symbol, tint: i <= current ? tint : .tertiaryLabel, pointSize: 18)
            let label = UILabel()
            label.text = name
            label.font = .systemFont(ofSize: 11, weight: i == current ? .semibold : .regular)
            label.textColor = i <= current ? .label : .tertiaryLabel
            label.textAlignment = .center
            label.numberOfLines = 2
            let column = UIStackView(arrangedSubviews: [icon, label])
            column.axis = .vertical
            column.spacing = 4
            row.addArrangedSubview(column)
        }

        let bar = UIProgressView(progressViewStyle: .default)
        bar.progressTintColor = tint
        bar.progress = Float(min(current + 1, steps.count)) / Float(steps.count)
        content.addArrangedSubview(bar)
        content.addArrangedSubview(row)
    }
}

// MARK: - Countdown — endsAt: Int (epoch ms)

final class CountdownNotificationView: AdvancedNotificationView {

    private let timeLabel = UILabel()
    private var endsAt = Date()
    private var timer: Timer?

    init() { super.init(tint: NotifColor.orange, openTitle: "Mua ngay") }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func render(_ data: [String: Any]) {
        endsAt = Date(timeIntervalSince1970: (data["endsAt"] as? Double ?? 0) / 1000)
        timeLabel.font = .monospacedDigitSystemFont(ofSize: 34, weight: .bold)
        timeLabel.textColor = tint
        timeLabel.textAlignment = .center
        content.addArrangedSubview(timeLabel)
        tick()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
    }

    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)
        if newWindow == nil { timer?.invalidate() }
    }

    private func tick() {
        let left = Int(endsAt.timeIntervalSinceNow.rounded(.up))
        guard left > 0 else {
            timer?.invalidate()
            timeLabel.text = "Đã kết thúc"
            openButton.isEnabled = false
            openButton.alpha = 0.4
            return
        }
        timeLabel.text = String(format: "%02d:%02d:%02d", left / 3600, left / 60 % 60, left % 60)
    }
}

// MARK: - Carousel — imageUrls: [String]

final class CarouselNotificationView: AdvancedNotificationView, UIScrollViewDelegate {

    private let scroll = UIScrollView()
    private let pages = UIStackView()
    private let pageControl = UIPageControl()

    init() { super.init(tint: NotifColor.indigo, openTitle: "Xem ngay") }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func render(_ data: [String: Any]) {
        let urls = (data["imageUrls"] as? [String] ?? []).compactMap(URL.init(string:))
        guard !urls.isEmpty else { return }

        scroll.isPagingEnabled = true
        scroll.showsHorizontalScrollIndicator = false
        scroll.delegate = self
        scroll.layer.cornerRadius = 12
        pages.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(pages)
        NSLayoutConstraint.activate([
            scroll.heightAnchor.constraint(equalToConstant: 180),
            pages.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            pages.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            pages.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            pages.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            pages.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
        ])
        for url in urls {
            let iv = UIImageView()
            iv.contentMode = .scaleAspectFill
            iv.clipsToBounds = true
            iv.backgroundColor = .secondarySystemFill
            pages.addArrangedSubview(iv)
            iv.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true
            URLSession.shared.dataTask(with: url) { [weak iv] data, _, _ in
                guard let img = data.flatMap(UIImage.init(data:)) else { return }
                DispatchQueue.main.async { iv?.image = img }
            }.resume()
        }

        pageControl.numberOfPages = urls.count
        pageControl.currentPageIndicatorTintColor = tint
        pageControl.pageIndicatorTintColor = .tertiaryLabel
        pageControl.addTarget(self, action: #selector(pageChanged), for: .valueChanged)
        content.addArrangedSubview(scroll)
        content.addArrangedSubview(pageControl)
    }

    func scrollViewDidEndDecelerating(_ s: UIScrollView) {
        pageControl.currentPage = Int((s.contentOffset.x / max(s.bounds.width, 1)).rounded())
    }

    @objc private func pageChanged() {
        scroll.setContentOffset(CGPoint(x: CGFloat(pageControl.currentPage) * scroll.bounds.width, y: 0), animated: true)
    }
}

// MARK: - Rating — no data

final class RatingNotificationView: AdvancedNotificationView {

    private var stars: [UIButton] = []

    init() { super.init(tint: NotifColor.amber, openTitle: "Mở app") }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func render(_ data: [String: Any]) {
        let row = UIStackView()
        row.distribution = .fillEqually
        for n in 1...5 {
            let b = UIButton(type: .system)
            b.tag = n
            b.tintColor = tint
            b.accessibilityLabel = "\(n) sao"
            b.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 28), forImageIn: .normal)
            b.heightAnchor.constraint(equalToConstant: 44).isActive = true
            b.addTarget(self, action: #selector(didRate), for: .touchUpInside)
            row.addArrangedSubview(b)
            stars.append(b)
        }
        content.addArrangedSubview(row)
        fill(0)
    }

    private func fill(_ rating: Int) {
        for b in stars {
            b.setImage(UIImage(systemName: b.tag <= rating ? "star.fill" : "star"), for: .normal)
        }
    }

    @objc private func didRate(_ sender: UIButton) {
        fill(sender.tag)
        bodyLabel.text = "Cảm ơn bạn đã đánh giá \(sender.tag) sao!"
        onOfferSubmit?("NOTIF_EVT_rating_\(sender.tag)", "Gửi đánh giá \(sender.tag) sao")
        onSizeChanged?()
    }
}

// MARK: - Chat — messages: [{sender: String?, text: String}] (no sender = the user)

final class ChatNotificationView: AdvancedNotificationView {

    init() { super.init(tint: NotifColor.indigo, openTitle: "Mở chat") }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func render(_ data: [String: Any]) {
        bodyLabel.isHidden = true // the last message is already a bubble
        for m in (data["messages"] as? [[String: Any]] ?? []).suffix(5) {
            addBubble(m["text"] as? String ?? "", sender: m["sender"] as? String)
        }
    }

    func addBubble(_ text: String, sender: String?) {
        let isMe = sender == nil
        let label = UILabel()
        label.text = text
        label.numberOfLines = 0
        label.font = .systemFont(ofSize: 14)
        label.textColor = isMe ? .white : .label
        label.translatesAutoresizingMaskIntoConstraints = false

        let bubble = UIView()
        bubble.backgroundColor = isMe ? tint : .secondarySystemFill
        bubble.layer.cornerRadius = 14
        bubble.layer.cornerCurve = .continuous
        bubble.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 7),
            label.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -7),
            label.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 11),
            label.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -11),
        ])

        let column = UIStackView()
        column.axis = .vertical
        column.spacing = 2
        column.alignment = isMe ? .trailing : .leading
        if let sender {
            let name = UILabel()
            name.text = sender
            name.font = .systemFont(ofSize: 11)
            name.textColor = .secondaryLabel
            column.addArrangedSubview(name)
        }
        column.addArrangedSubview(bubble)
        content.addArrangedSubview(column)
        bubble.widthAnchor.constraint(lessThanOrEqualTo: column.widthAnchor, multiplier: 0.8).isActive = true
    }
}

// MARK: - Chart — points: [Double], unit: String

final class ChartNotificationView: AdvancedNotificationView {

    private let valueLabel = UILabel()
    private let changeLabel = UILabel()
    private let chart = LineChartView()
    private var points: [Double] = []
    private var unit = ""

    init() { super.init(tint: NotifColor.green, openTitle: "Xem chi tiết") }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func render(_ data: [String: Any]) {
        points = (data["points"] as? [NSNumber] ?? []).map(\.doubleValue)
        unit = data["unit"] as? String ?? ""
        guard points.count > 1 else { return }

        valueLabel.font = .monospacedDigitSystemFont(ofSize: 24, weight: .bold)
        valueLabel.textColor = .label
        changeLabel.font = .monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        changeLabel.setContentHuggingPriority(.required, for: .horizontal)
        content.addArrangedSubview(UIStackView(arrangedSubviews: [valueLabel, changeLabel]))

        chart.points = points
        chart.color = points.last! >= points[0] ? NotifColor.green : .systemRed
        chart.heightAnchor.constraint(equalToConstant: 120).isActive = true
        chart.onScrub = { [weak self] in self?.showValue(at: $0) }
        content.addArrangedSubview(chart)
        showValue(at: nil)
    }

    /// nil = latest point.
    private func showValue(at index: Int?) {
        let value = points[index ?? points.count - 1]
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        valueLabel.text = "\(formatter.string(from: NSNumber(value: value)) ?? "") \(unit)"
        let change = points[0] == 0 ? 0 : (value - points[0]) / abs(points[0]) * 100
        changeLabel.text = String(format: "%@ %.2f%%", change < 0 ? "▼" : "▲", abs(change))
        changeLabel.textColor = change < 0 ? .systemRed : NotifColor.green
    }
}

/// Line with a gradient below; drag to read a point.
private final class LineChartView: UIView {
    var points: [Double] = []
    var color = UIColor.systemGreen
    var onScrub: ((Int?) -> Void)?

    private let line = CAShapeLayer()
    private let fill = CAGradientLayer()
    private let fillMask = CAShapeLayer()
    private let cursor = UIView()
    private var drawnSize = CGSize.zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        line.fillColor = nil
        line.lineWidth = 2.5
        line.lineJoin = .round
        fill.mask = fillMask
        layer.addSublayer(fill)
        layer.addSublayer(line)
        cursor.backgroundColor = .secondaryLabel
        cursor.isHidden = true
        addSubview(cursor)
        let press = UILongPressGestureRecognizer(target: self, action: #selector(scrub))
        press.minimumPressDuration = 0
        addGestureRecognizer(press)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != drawnSize, bounds.width > 0, points.count > 1 else { return }
        drawnSize = bounds.size

        let low = points.min()!, range = max(points.max()! - low, .ulpOfOne)
        let inset: CGFloat = 4
        let path = UIBezierPath()
        for (i, p) in points.enumerated() {
            let pt = CGPoint(
                x: bounds.width * CGFloat(i) / CGFloat(points.count - 1),
                y: inset + (bounds.height - 2 * inset) * CGFloat(1 - (p - low) / range)
            )
            i == 0 ? path.move(to: pt) : path.addLine(to: pt)
        }
        line.path = path.cgPath
        line.strokeColor = color.cgColor

        let area = UIBezierPath(cgPath: path.cgPath)
        area.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
        area.addLine(to: CGPoint(x: 0, y: bounds.height))
        area.close()
        fillMask.path = area.cgPath
        fill.frame = bounds
        fill.colors = [color.withAlphaComponent(0.35).cgColor, color.withAlphaComponent(0).cgColor]

        if !UIAccessibility.isReduceMotionEnabled {
            let draw = CABasicAnimation(keyPath: "strokeEnd")
            draw.fromValue = 0
            draw.duration = 0.8
            line.add(draw, forKey: "draw")
        }
    }

    @objc private func scrub(_ g: UIGestureRecognizer) {
        guard g.state == .began || g.state == .changed, points.count > 1 else {
            cursor.isHidden = true
            onScrub?(nil)
            return
        }
        let last = points.count - 1
        let index = min(max(Int((g.location(in: self).x / bounds.width * CGFloat(last)).rounded()), 0), last)
        cursor.isHidden = false
        cursor.frame = CGRect(x: bounds.width * CGFloat(index) / CGFloat(last) - 0.5, y: 0, width: 1, height: bounds.height)
        onScrub?(index)
    }
}

// MARK: - Poll — options: [String], votes: [Int]

final class PollNotificationView: AdvancedNotificationView {

    private var rows: [(button: UIButton, bar: UIProgressView, percent: UILabel)] = []
    private var votes: [Int] = []

    init() { super.init(tint: NotifColor.purple, openTitle: "Mở app") }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func render(_ data: [String: Any]) {
        let options = Array((data["options"] as? [String] ?? []).prefix(4))
        let given = data["votes"] as? [Int] ?? []
        votes = options.indices.map { $0 < given.count ? given[$0] : 0 }

        for (i, option) in options.enumerated() {
            let button = UIButton(type: .system)
            button.tag = i
            button.setTitle(option, for: .normal)
            button.setTitleColor(.label, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
            button.contentHorizontalAlignment = .leading
            button.addTarget(self, action: #selector(didVote), for: .touchUpInside)
            button.heightAnchor.constraint(equalToConstant: 34).isActive = true
            let percent = UILabel()
            percent.font = .monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
            percent.textColor = tint
            percent.setContentHuggingPriority(.required, for: .horizontal)
            let bar = UIProgressView(progressViewStyle: .default)
            bar.progressTintColor = tint
            let row = UIStackView(arrangedSubviews: [UIStackView(arrangedSubviews: [button, percent]), bar])
            row.axis = .vertical
            content.addArrangedSubview(row)
            rows.append((button, bar, percent))
        }
    }

    /// The choice can change until it is sent.
    @objc private func didVote(_ sender: UIButton) {
        let total = votes.reduce(1, +)
        for (i, row) in rows.enumerated() {
            let share = Float(votes[i] + (i == sender.tag ? 1 : 0)) / Float(total)
            row.percent.text = "\(i == sender.tag ? "✓ " : "")\(Int((share * 100).rounded()))%"
            row.bar.setProgress(share, animated: true)
        }
        onOfferSubmit?("NOTIF_EVT_vote_\(sender.tag)", "Gửi bình chọn")
    }
}
