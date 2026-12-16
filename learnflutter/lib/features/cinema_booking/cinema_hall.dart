import 'dart:math';

/// Physical model of one cinema hall, in metres. Screen sits at z = 0,
/// centred on x = 0; seats are in front of it at positive z.
abstract final class Hall {
  static const rows = 10;
  static const cols = 14;
  static const screenWidth = 10.0;
  static const screenHeight = screenWidth / 2.39; // scope ratio
  static const screenBottom = 1.5;
  static const screenCenterY = screenBottom + screenHeight / 2;
  static const firstRowDistance = 4.0;
  static const rowPitch = 1.2;
  static const seatPitch = 0.55;
  static const aisleWidth = 1.0;

  /// Columns after which an aisle runs (0-based).
  static const aislesAfter = {1, 11};

  /// Stadium seating: each row is higher than the one in front.
  static const firstEyeHeight = 1.15;
  static const rowRise = 0.3;

  static const coupleRow = rows - 1;
  static const vipRows = {5, 6, 7, 8};

  static String rowLabel(int row) => String.fromCharCode(65 + row);

  static double distanceOf(int row) => firstRowDistance + row * rowPitch;
  static double eyeHeightOf(int row) => firstEyeHeight + row * rowRise;

  static double _rawX(int col) {
    var x = col * seatPitch;
    for (final a in aislesAfter) {
      if (col > a) x += aisleWidth;
    }
    return x;
  }

  /// Horizontal position of a column centre; 0 = screen centre line.
  static double xOfCol(double col) {
    final mid = (_rawX(0) + _rawX(cols - 1)) / 2;
    final lo = col.floor(), hi = col.ceil();
    final x = _rawX(lo) + (_rawX(hi) - _rawX(lo)) * (col - lo);
    return x - mid;
  }
}

enum SeatType {
  standard('Thường', 75000),
  vip('VIP', 95000),
  couple('Đôi', 190000);

  const SeatType(this.label, this.price);
  final String label;
  final int price;
}

class Seat {
  const Seat({required this.row, required this.col, required this.type});
  final int row;

  /// Left column; a couple seat spans [col] and [col] + 1.
  final int col;
  final SeatType type;

  int get span => type == SeatType.couple ? 2 : 1;
  String get id =>
      '${Hall.rowLabel(row)}${col + 1}${span == 2 ? '-${col + 2}' : ''}';

  double get x => Hall.xOfCol(col + (span - 1) / 2);
  double get distance => Hall.distanceOf(row);
  double get eyeHeight => Hall.eyeHeightOf(row);
  ViewAnalysis get view => ViewAnalysis.of(this);
}

/// All seats in the hall, row by row.
final List<Seat> hallSeats = [
  for (var r = 0; r < Hall.rows; r++)
    if (r == Hall.coupleRow)
      for (var c = 0; c < Hall.cols; c += 2)
        Seat(row: r, col: c, type: SeatType.couple)
    else
      for (var c = 0; c < Hall.cols; c++)
        Seat(
            row: r,
            col: c,
            type: Hall.vipRows.contains(r) ? SeatType.vip : SeatType.standard),
];

double _deg(double rad) => rad * 180 / pi;

/// How the screen looks from one seat.
class ViewAnalysis {
  const ViewAnalysis({
    required this.fieldOfView,
    required this.horizontalAngle,
    required this.verticalAngle,
    required this.distance,
  });

  factory ViewAnalysis.of(Seat seat) {
    final d = seat.distance, x = seat.x, half = Hall.screenWidth / 2;
    return ViewAnalysis(
      // Angle the screen width fills in the viewer's vision.
      fieldOfView: _deg(atan((half - x) / d) + atan((half + x) / d)),
      // Positive = seat is right of centre, screen is to the left.
      horizontalAngle: _deg(atan(x / d)),
      // Positive = viewer looks up to reach the screen centre.
      verticalAngle: _deg(atan((Hall.screenCenterY - seat.eyeHeight) / d)),
      distance: d,
    );
  }

  final double fieldOfView;
  final double horizontalAngle;
  final double verticalAngle;
  final double distance;

  /// THX/SMPTE guidance puts the sweet spot around 36–50° of view.
  static const idealMin = 36.0, idealMax = 50.0;

  /// 0–100: centred, comfortable neck angle, screen filling ~36–50°.
  int get score {
    final fovPenalty = fieldOfView < idealMin
        ? (idealMin - fieldOfView) * 2.5
        : fieldOfView > idealMax
            ? (fieldOfView - idealMax) * 1.6
            : 0.0;
    final sidePenalty = horizontalAngle.abs() * 1.4;
    final neckPenalty = max(0.0, verticalAngle - 10) * 2.0;
    return (100 - fovPenalty - sidePenalty - neckPenalty).clamp(0, 100).round();
  }

  String get verdict => switch (score) {
        >= 85 => 'Rất đẹp',
        >= 70 => 'Tốt',
        >= 50 => 'Tạm ổn',
        _ => 'Không khuyến khích',
      };

  /// Human-readable notes about this view, Vietnamese.
  List<String> get notes => [
        if (fieldOfView > 70)
          'Quá gần: màn chiếm ${fieldOfView.round()}° tầm nhìn, phải đảo mắt/quay đầu để xem hết.'
        else if (fieldOfView > idealMax)
          'Gần, đắm chìm: màn chiếm ${fieldOfView.round()}° tầm nhìn — hợp phim hành động.'
        else if (fieldOfView >= idealMin)
          'Khoảng cách lý tưởng: màn chiếm ${fieldOfView.round()}° tầm nhìn.'
        else
          'Hơi xa: màn chỉ chiếm ${fieldOfView.round()}° tầm nhìn, hình nhỏ hơn.',
        if (horizontalAngle.abs() < 5)
          'Chính giữa trục màn hình, hình không bị méo.'
        else
          'Lệch ${horizontalAngle > 0 ? 'phải' : 'trái'} ${horizontalAngle.abs().round()}°: '
              'cạnh màn phía ${horizontalAngle > 0 ? 'trái' : 'phải'} trông xa và nhỏ hơn.',
        if (verticalAngle > 20)
          'Phải ngửa cổ ${verticalAngle.round()}° để nhìn tâm màn — mỏi nếu phim dài.'
        else if (verticalAngle > 10)
          'Ngước nhẹ ${verticalAngle.round()}° lên tâm màn.'
        else
          'Tầm mắt ngang tâm màn, cổ thoải mái.',
      ];
}
