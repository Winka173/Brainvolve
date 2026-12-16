import '../../content/content_index.dart';
import '../language/word_language.dart';

typedef CaseText = ({String en, String vi});

/// Shows case text in an interface language: the authored English or
/// Vietnamese, otherwise `content/<code>/detective.txt` keyed by the English
/// text (English when a line is missing).
String Function(CaseText) caseTextIn(String languageCode) {
  if (languageCode == 'vi') return (value) => value.vi;
  final language = WordLanguage.fromCode(languageCode);
  if (language == null || language == WordLanguage.english) {
    return (value) => value.en;
  }
  final table = _tables[language] ??= {
    for (final line
        in (contentText(language, ContentKey.detective) ?? '').split('\n'))
      if (line.contains('\t'))
        line.substring(0, line.indexOf('\t')): line
            .substring(line.indexOf('\t') + 1)
            .trim(),
  };
  return (value) => table[value.en] ?? value.en;
}

final _tables = <WordLanguage, Map<String, String>>{};
typedef CaseCheck = ({int field, List<int> values});

final class CaseField {
  const CaseField(this.label, this.values, this.notes);

  final CaseText label;
  final List<CaseText> values;
  final List<int> notes;
}

final class CaseEvidence {
  const CaseEvidence(this.source, this.report, this.checks, {this.any = false});

  final CaseText source;
  final CaseText report;
  final List<CaseCheck> checks;
  final bool any;

  bool matches(List<CaseField> ledger, int suspect) {
    bool agrees(CaseCheck check) =>
        check.values.contains(ledger[check.field].notes[suspect]);
    return any ? checks.any(agrees) : checks.every(agrees);
  }
}

final class DetectiveCase {
  const DetectiveCase(
    this.title,
    this.brief,
    this.suspects,
    this.ledger,
    this.evidence,
  );

  final CaseText title;
  final CaseText brief;
  final List<String> suspects;
  final List<CaseField> ledger;
  final List<CaseEvidence> evidence;
}

const detectiveCases = [
  DetectiveCase(
    (en: 'The orchid label', vi: 'Tấm thẻ hoa lan'),
    (
      en: 'A greenhouse volunteer moved an orchid to the mist bench and left the name card behind. The staff need to know who moved it before they update the watering log.',
      vi: 'Một tình nguyện viên chuyển chậu lan sang bàn phun sương và để quên thẻ tên. Nhân viên cần biết ai đã chuyển chậu trước khi cập nhật sổ tưới.',
    ),
    ['Mai', 'Robin', 'Linh'],
    [
      CaseField(
        (en: 'Entry', vi: 'Lối vào'),
        [(en: 'East door', vi: 'Cửa đông'), (en: 'West door', vi: 'Cửa tây')],
        [0, 0, 1],
      ),
      CaseField(
        (en: 'Carrier', vi: 'Dụng cụ mang'),
        [(en: 'Tray', vi: 'Khay'), (en: 'Basket', vi: 'Giỏ')],
        [1, 0, 0],
      ),
      CaseField(
        (en: 'Token', vi: 'Thẻ nhận diện'),
        [(en: 'Cedar', vi: 'Gỗ tuyết tùng'), (en: 'Pine', vi: 'Gỗ thông')],
        [1, 0, 0],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Door log', vi: 'Sổ cửa'),
        (
          en: 'The mover came through the east door.',
          vi: 'Người chuyển chậu vào bằng cửa đông.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Bench attendant', vi: 'Người trông bàn'),
        (
          en: 'The orchid arrived on a tray.',
          vi: 'Chậu lan được mang tới bằng khay.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Checked tag', vi: 'Thẻ đã đối chiếu'),
        (
          en: 'The mover checked in with a cedar token.',
          vi: 'Người chuyển chậu làm thủ tục bằng thẻ gỗ tuyết tùng.',
        ),
        [
          (field: 2, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'A shifted atlas', vi: 'Cuốn tập bản đồ đổi chỗ'),
    (
      en: 'An atlas intended for the print table reached the reading alcove. The librarian is tracing the handoff to correct the next delivery.',
      vi: 'Cuốn tập bản đồ dành cho bàn in lại được đưa tới góc đọc. Thủ thư đang kiểm tra lần bàn giao để chuyến sau tới đúng chỗ.',
    ),
    ['Nhi', 'Ari', 'Hana'],
    [
      CaseField(
        (en: 'Pickup', vi: 'Nơi nhận'),
        [
          (en: 'Oak desk', vi: 'Bàn gỗ sồi'),
          (en: 'Return shelf', vi: 'Kệ trả sách'),
        ],
        [0, 1, 0],
      ),
      CaseField(
        (en: 'Slip', vi: 'Phiếu'),
        [(en: 'Blue', vi: 'Xanh lam'), (en: 'White', vi: 'Trắng')],
        [1, 0, 0],
      ),
      CaseField(
        (en: 'Cart', vi: 'Xe đẩy'),
        [(en: 'Short', vi: 'Thấp'), (en: 'Tall', vi: 'Cao')],
        [0, 1, 1],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Desk tally', vi: 'Sổ bàn giao'),
        (
          en: 'The courier collected it from the oak desk.',
          vi: 'Người vận chuyển nhận sách ở bàn gỗ sồi.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Paper sleeve', vi: 'Bìa giấy'),
        (
          en: 'The atlas kept its original blue slip.',
          vi: 'Cuốn sách vẫn còn phiếu xanh lam ban đầu.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Aisle camera', vi: 'Camera lối đi'),
        (
          en: 'Only the tall cart entered the alcove with the atlas.',
          vi: 'Chỉ xe đẩy cao chở cuốn sách vào góc đọc.',
        ),
        [
          (field: 2, values: [1]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'A glaze test', vi: 'Mẫu thử men'),
    (
      en: 'A studio shelf holds a test cup with an unfamiliar finish. The potters want to credit the maker on their firing chart.',
      vi: 'Trên kệ xưởng có một chiếc cốc thử với lớp men lạ. Các thợ gốm muốn ghi tên người làm vào bảng theo dõi mẻ nung.',
    ),
    ['Sam', 'Ivy', 'Vy'],
    [
      CaseField(
        (en: 'Clay', vi: 'Đất sét'),
        [(en: 'Red', vi: 'Đỏ'), (en: 'Ivory', vi: 'Trắng ngà')],
        [0, 0, 1],
      ),
      CaseField(
        (en: 'Kiln rack', vi: 'Giá trong lò'),
        [(en: 'Upper', vi: 'Trên'), (en: 'Lower', vi: 'Dưới')],
        [0, 1, 0],
      ),
      CaseField(
        (en: 'Stamp', vi: 'Dấu'),
        [(en: 'Leaf', vi: 'Lá'), (en: 'Wave', vi: 'Sóng')],
        [1, 0, 1],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Bare foot', vi: 'Đáy cốc'),
        (
          en: 'The unglazed base is red clay.',
          vi: 'Phần đáy chưa phủ men làm từ đất sét đỏ.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Firing map', vi: 'Sơ đồ mẻ nung'),
        (
          en: 'The test cup was unloaded from the upper rack.',
          vi: 'Chiếc cốc thử được lấy từ giá trên.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Maker’s mark', vi: 'Dấu của thợ'),
        (
          en: 'The stamp under the handle is a wave.',
          vi: 'Dấu dưới quai cốc có hình sóng.',
        ),
        [
          (field: 2, values: [1]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'The ferry lantern', vi: 'Đèn ở bến phà'),
    (
      en: 'A lantern meant for the landing is now hanging at the ticket booth. The team needs the person who relocated it to confirm the new closing checklist.',
      vi: 'Chiếc đèn dành cho cầu cập bến hiện treo ở quầy vé. Đội vận hành cần người đã chuyển đèn xác nhận danh sách việc cuối ca.',
    ),
    ['Anh', 'Eli', 'Noor'],
    [
      CaseField(
        (en: 'Shift', vi: 'Ca'),
        [(en: 'Dawn', vi: 'Bình minh'), (en: 'Noon', vi: 'Buổi trưa')],
        [1, 0, 0],
      ),
      CaseField(
        (en: 'Hook', vi: 'Móc'),
        [(en: 'Brass', vi: 'Đồng thau'), (en: 'Iron', vi: 'Sắt')],
        [0, 0, 1],
      ),
      CaseField(
        (en: 'Tie', vi: 'Dây buộc'),
        [(en: 'Cotton', vi: 'Bông'), (en: 'Jute', vi: 'Đay')],
        [0, 0, 1],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Clock sheet', vi: 'Bảng giờ'),
        (
          en: 'The lantern was moved at dawn.',
          vi: 'Đèn được dời lúc bình minh.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Fitting invoice', vi: 'Phiếu linh kiện'),
        (en: 'The fitted hook is brass.', vi: 'Móc đã lắp làm bằng đồng thau.'),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Knot photo', vi: 'Ảnh nút buộc'),
        (
          en: 'The rope runner identified a cotton tie.',
          vi: 'Người phụ trách dây xác nhận đó là dây bông.',
        ),
        [
          (field: 2, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'The seed exchange', vi: 'Buổi đổi hạt giống'),
    (
      en: 'Winter beans were shelved with the spring stock. The seed library needs the handoff record before the exchange opens.',
      vi: 'Hạt đậu mùa đông nằm trên kệ giống mùa xuân. Thư viện hạt giống cần tìm phiếu bàn giao trước giờ mở cửa.',
    ),
    ['Bao', 'Rhea', 'Tess', 'Minh'],
    [
      CaseField(
        (en: 'Box', vi: 'Hộp'),
        [(en: 'Green', vi: 'Xanh lá'), (en: 'Orange', vi: 'Cam')],
        [0, 0, 1, 0],
      ),
      CaseField(
        (en: 'Label', vi: 'Nhãn'),
        [(en: 'Handwritten', vi: 'Viết tay'), (en: 'Stamped', vi: 'Đóng dấu')],
        [0, 1, 0, 0],
      ),
      CaseField(
        (en: 'Shelf time', vi: 'Giờ lên kệ'),
        [(en: '09:20', vi: '09:20'), (en: '10:10', vi: '10:10')],
        [1, 0, 0, 0],
      ),
      CaseField(
        (en: 'Seal', vi: 'Niêm'),
        [(en: 'Twine', vi: 'Dây gai'), (en: 'Paper strip', vi: 'Dải giấy')],
        [0, 0, 1, 0],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Shelf note', vi: 'Ghi chú trên kệ'),
        (
          en: 'The packet arrived in a green box.',
          vi: 'Gói hạt được đưa đến trong hộp xanh lá.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Packet label', vi: 'Nhãn gói'),
        (en: 'The label is handwritten.', vi: 'Nhãn được viết tay.'),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Handoff entry', vi: 'Sổ bàn giao'),
        (
          en: 'The handoff was recorded at 09:20.',
          vi: 'Lần bàn giao được ghi lúc 09:20.',
        ),
        [
          (field: 2, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Seal photo', vi: 'Ảnh niêm gói'),
        (
          en: 'Twine is still wrapped around the packet.',
          vi: 'Dây gai vẫn còn quấn quanh gói.',
        ),
        [
          (field: 3, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'The unsigned poster', vi: 'Tấm áp phích chưa ký'),
    (
      en: 'The river fair hung a hand-printed poster without its maker’s name. Four signed work records remain at the studio.',
      vi: 'Hội chợ ven sông treo một áp phích in tay thiếu tên người in. Xưởng còn bốn phiếu công việc đã ký.',
    ),
    ['Jules', 'Dara', 'Miki', 'Huy'],
    [
      CaseField(
        (en: 'Paper', vi: 'Giấy'),
        [(en: 'Cream', vi: 'Màu kem'), (en: 'Gray', vi: 'Xám')],
        [0, 0, 0, 1],
      ),
      CaseField(
        (en: 'Ink', vi: 'Mực'),
        [(en: 'Indigo', vi: 'Chàm'), (en: 'Umber', vi: 'Nâu đất')],
        [0, 0, 1, 0],
      ),
      CaseField(
        (en: 'Press', vi: 'Máy in'),
        [(en: 'Hand press', vi: 'Máy ép tay'), (en: 'Roller', vi: 'Máy lăn')],
        [0, 1, 0, 0],
      ),
      CaseField(
        (en: 'Drying line', vi: 'Dây phơi'),
        [(en: 'Window', vi: 'Cửa sổ'), (en: 'Hall', vi: 'Hành lang')],
        [0, 0, 1, 0],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Paper sample', vi: 'Mẫu giấy'),
        (en: 'The blank margin is cream.', vi: 'Lề giấy có màu kem.'),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Ink swatch', vi: 'Mẫu mực'),
        (
          en: 'The pigment is the studio’s indigo.',
          vi: 'Màu in là mực chàm của xưởng.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Print master', vi: 'Thợ in chính'),
        (
          en: 'The edge impression came from the hand press.',
          vi: 'Vết ép ở mép do máy ép tay tạo ra.',
        ),
        [
          (field: 2, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Drying tag', vi: 'Thẻ dây phơi'),
        (
          en: 'The drying tag names the window line.',
          vi: 'Thẻ phơi ghi dây gần cửa sổ.',
        ),
        [
          (field: 3, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'Clockwork bird', vi: 'Chú chim lên dây cót'),
    (
      en: 'A mechanical bird has a new spring. The conservator needs its repairer to confirm the interval between test runs.',
      vi: 'Chú chim máy vừa được thay lò xo. Người bảo quản cần thợ sửa xác nhận khoảng cách giữa các lần chạy thử.',
    ),
    ['Mara', 'Tùng', 'Rafi', 'Eden'],
    [
      CaseField(
        (en: 'Spring', vi: 'Lò xo'),
        [(en: 'Fine', vi: 'Mảnh'), (en: 'Heavy', vi: 'Dày')],
        [0, 0, 1, 0],
      ),
      CaseField(
        (en: 'Bench', vi: 'Bàn'),
        [
          (en: 'Front', vi: 'Trước'),
          (en: 'Side', vi: 'Bên'),
          (en: 'Back', vi: 'Sau'),
        ],
        [2, 0, 1, 1],
      ),
      CaseField(
        (en: 'Test length', vi: 'Thời gian thử'),
        [(en: '30 seconds', vi: '30 giây'), (en: '60 seconds', vi: '60 giây')],
        [0, 0, 0, 1],
      ),
      CaseField(
        (en: 'Padding', vi: 'Đệm'),
        [(en: 'Felt', vi: 'Nỉ'), (en: 'Cork', vi: 'Bần')],
        [1, 0, 0, 0],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Parts list', vi: 'Danh sách linh kiện'),
        (
          en: 'The replacement was a fine spring.',
          vi: 'Linh kiện thay thế là lò xo mảnh.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Bench marshal', vi: 'Người quản bàn'),
        (
          en: 'The bird was repaired at the front or side bench.',
          vi: 'Chú chim được sửa ở bàn trước hoặc bàn bên.',
        ),
        [
          (field: 1, values: [0, 1]),
        ],
      ),
      CaseEvidence(
        (en: 'Timer tape', vi: 'Băng máy bấm giờ'),
        (
          en: 'The first run lasted 30 seconds.',
          vi: 'Lần chạy đầu kéo dài 30 giây.',
        ),
        [
          (field: 2, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Packing sample', vi: 'Mẫu đệm'),
        (en: 'The work tray was lined with felt.', vi: 'Khay sửa được lót nỉ.'),
        [
          (field: 3, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'A tide chart redraw', vi: 'Tấm biểu đồ thủy triều vẽ lại'),
    (
      en: 'The harbor classroom received a corrected tide chart without a signature. The instructor wants the author to explain the new readings.',
      vi: 'Lớp học ở cảng nhận biểu đồ thủy triều đã sửa nhưng thiếu chữ ký. Giáo viên muốn người sửa giải thích số liệu mới.',
    ),
    ['Lan', 'Owen', 'Suri', 'Bea'],
    [
      CaseField(
        (en: 'Paper size', vi: 'Khổ giấy'),
        [(en: 'A3', vi: 'A3'), (en: 'A4', vi: 'A4')],
        [0, 1, 0, 0],
      ),
      CaseField(
        (en: 'Reference', vi: 'Tài liệu'),
        [
          (en: 'Morning gauge', vi: 'Thước đo buổi sáng'),
          (en: 'Evening gauge', vi: 'Thước đo buổi tối'),
        ],
        [1, 0, 0, 0],
      ),
      CaseField(
        (en: 'Pencil', vi: 'Bút chì'),
        [(en: 'Graphite', vi: 'Than chì'), (en: 'Wax', vi: 'Sáp')],
        [0, 0, 0, 1],
      ),
      CaseField(
        (en: 'Delivery', vi: 'Nơi giao'),
        [
          (en: 'Map drawer', vi: 'Ngăn bản đồ'),
          (en: 'Classroom desk', vi: 'Bàn lớp học'),
        ],
        [0, 0, 0, 1],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Sheet gauge', vi: 'Thước khổ giấy'),
        (en: 'The redraw is on A3 paper.', vi: 'Bản vẽ lại dùng giấy A3.'),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Reading correction', vi: 'Ghi chú số đo'),
        (
          en: 'The revised points use the morning gauge.',
          vi: 'Các điểm đã sửa dùng số liệu buổi sáng.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Margin test', vi: 'Vết thử ở lề'),
        (
          en: 'The marks were made with graphite.',
          vi: 'Các dấu được vẽ bằng than chì.',
        ),
        [
          (field: 2, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Delivery tray', vi: 'Khay giao'),
        (
          en: 'The redraw was collected from the map drawer.',
          vi: 'Bản vẽ lại được lấy từ ngăn bản đồ.',
        ),
        [
          (field: 3, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'The observatory mount', vi: 'Giá đỡ ở đài quan sát'),
    (
      en: 'Someone realigned the hand-cranked sky model before the demonstration. The instructor needs to confirm the adjustment with that worker.',
      vi: 'Có người chỉnh lại mô hình bầu trời quay tay trước buổi trình diễn. Giảng viên cần xác nhận thay đổi với người đã chỉnh.',
    ),
    ['Quân', 'Ada', 'Sol', 'Nia', 'Binh'],
    [
      CaseField(
        (en: 'Station', vi: 'Trạm'),
        [(en: 'Dome', vi: 'Mái vòm'), (en: 'Yard', vi: 'Sân')],
        [0, 0, 0, 0, 1],
      ),
      CaseField(
        (en: 'Hex key', vi: 'Khóa lục giác'),
        [(en: 'Short', vi: 'Ngắn'), (en: 'Long', vi: 'Dài')],
        [1, 0, 0, 0, 0],
      ),
      CaseField(
        (en: 'Mark', vi: 'Vạch'),
        [(en: 'White', vi: 'Trắng'), (en: 'Orange', vi: 'Cam')],
        [0, 0, 1, 0, 0],
      ),
      CaseField(
        (en: 'Checklist', vi: 'Bảng kiểm'),
        [(en: 'Printed', vi: 'Bản in'), (en: 'Digital', vi: 'Bản điện tử')],
        [0, 1, 1, 0, 0],
      ),
      CaseField(
        (en: 'Lens cover', vi: 'Nắp kính'),
        [(en: 'Velvet', vi: 'Nhung'), (en: 'Canvas', vi: 'Vải bố')],
        [0, 0, 0, 1, 0],
      ),
      CaseField(
        (en: 'Bell', vi: 'Chuông'),
        [(en: 'Single', vi: 'Một tiếng'), (en: 'Double', vi: 'Hai tiếng')],
        [0, 0, 1, 0, 0],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Floor log', vi: 'Sổ khu vực'),
        (
          en: 'The mount was adjusted inside the dome.',
          vi: 'Giá đỡ được chỉnh bên trong mái vòm.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Tool check', vi: 'Đối chiếu dụng cụ'),
        (
          en: 'The worker used the short hex key.',
          vi: 'Người chỉnh dùng khóa lục giác ngắn.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Witness pair', vi: 'Hai lời ghi nhận'),
        (
          en: 'The worker used the white mark or the printed checklist.',
          vi: 'Người chỉnh dùng vạch trắng hoặc bảng kiểm in.',
        ),
        [
          (field: 2, values: [0]),
          (field: 3, values: [0]),
        ],
        any: true,
      ),
      CaseEvidence(
        (en: 'Cover and bell', vi: 'Nắp và chuông'),
        (
          en: 'The cover was velvet, and the handoff used a single bell.',
          vi: 'Nắp làm bằng nhung và lần bàn giao dùng một tiếng chuông.',
        ),
        [
          (field: 4, values: [0]),
          (field: 5, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Cover sample', vi: 'Mẫu nắp'),
        (en: 'The cover’s fabric is velvet.', vi: 'Vải của nắp là nhung.'),
        [
          (field: 4, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'Puppet theatre cue', vi: 'Dấu hiệu ở rạp rối'),
    (
      en: 'A new cue raises the paper moon in the final scene. The crew wants to find the person who rehearsed it and confirm the timing.',
      vi: 'Có hiệu lệnh mới đưa mặt trăng giấy lên ở cảnh cuối. Đoàn muốn tìm người đã tập hiệu lệnh để xác nhận thời điểm.',
    ),
    ['An', 'Milo', 'Sena', 'Tariq', 'Vy'],
    [
      CaseField(
        (en: 'Script', vi: 'Kịch bản'),
        [(en: 'Green copy', vi: 'Bản xanh lá'), (en: 'Red copy', vi: 'Bản đỏ')],
        [0, 0, 0, 1, 0],
      ),
      CaseField(
        (en: 'Entry', vi: 'Lối vào'),
        [
          (en: 'Curtain left', vi: 'Trái rèm'),
          (en: 'Curtain right', vi: 'Phải rèm'),
        ],
        [0, 1, 0, 0, 0],
      ),
      CaseField(
        (en: 'Signal', vi: 'Hiệu lệnh'),
        [(en: 'Finger snap', vi: 'Búng tay'), (en: 'Wood tap', vi: 'Gõ gỗ')],
        [1, 0, 0, 0, 0],
      ),
      CaseField(
        (en: 'Cord', vi: 'Dây'),
        [(en: 'Silver', vi: 'Bạc'), (en: 'Gold', vi: 'Vàng')],
        [1, 0, 1, 0, 0],
      ),
      CaseField(
        (en: 'Moon material', vi: 'Chất liệu trăng'),
        [
          (en: 'Rice paper', vi: 'Giấy dó'),
          (en: 'Tracing paper', vi: 'Giấy can'),
        ],
        [0, 0, 0, 1, 1],
      ),
      CaseField(
        (en: 'Desk key', vi: 'Chìa bàn'),
        [(en: 'Round', vi: 'Tròn'), (en: 'Square', vi: 'Vuông')],
        [0, 0, 0, 0, 1],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Script tab', vi: 'Nhãn tập kịch bản'),
        (
          en: 'The cue is written in the green copy.',
          vi: 'Hiệu lệnh được ghi ở bản xanh lá.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Stage watcher', vi: 'Người coi sân khấu'),
        (
          en: 'The rehearsing operator entered at curtain left.',
          vi: 'Người tập đi vào từ bên trái rèm.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Sound or cord', vi: 'Âm hoặc dây'),
        (
          en: 'The cue used a finger snap or a silver cord.',
          vi: 'Hiệu lệnh dùng tiếng búng tay hoặc dây bạc.',
        ),
        [
          (field: 2, values: [0]),
          (field: 3, values: [0]),
        ],
        any: true,
      ),
      CaseEvidence(
        (en: 'Materials and key', vi: 'Chất liệu và chìa'),
        (
          en: 'The moon was rice paper, and the desk key was round.',
          vi: 'Mặt trăng làm bằng giấy dó và chìa bàn có đầu tròn.',
        ),
        [
          (field: 4, values: [0]),
          (field: 5, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Key receipt', vi: 'Phiếu nhận chìa'),
        (
          en: 'The key checked out for this rehearsal was round.',
          vi: 'Chìa lấy cho buổi tập này có đầu tròn.',
        ),
        [
          (field: 5, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'The ribbon gallery', vi: 'Gian trưng bày dải ruy băng'),
    (
      en: 'A woven ribbon was rotated to show a different edge. The gallery must identify the installer who measured the new angle.',
      vi: 'Một dải ruy băng dệt được xoay để trưng bày cạnh khác. Nhóm phụ trách cần tìm người lắp đặt đã đo góc mới.',
    ),
    ['My', 'Evan', 'Kaya', 'Noah', 'Hà'],
    [
      CaseField(
        (en: 'Frame', vi: 'Khung'),
        [(en: 'Walnut', vi: 'Gỗ óc chó'), (en: 'Birch', vi: 'Gỗ bạch dương')],
        [1, 0, 0, 0, 0],
      ),
      CaseField(
        (en: 'Angle', vi: 'Góc'),
        [(en: '30 degrees', vi: '30 độ'), (en: '45 degrees', vi: '45 độ')],
        [0, 1, 0, 0, 0],
      ),
      CaseField(
        (en: 'Tool', vi: 'Dụng cụ'),
        [
          (en: 'Protractor', vi: 'Thước đo góc'),
          (en: 'Square rule', vi: 'Ê ke'),
        ],
        [0, 0, 0, 1, 0],
      ),
      CaseField(
        (en: 'Record tag', vi: 'Thẻ ghi'),
        [(en: 'Cloth', vi: 'Vải'), (en: 'Card', vi: 'Bìa')],
        [0, 0, 1, 1, 0],
      ),
      CaseField(
        (en: 'Lamp', vi: 'Đèn'),
        [(en: 'Low', vi: 'Thấp'), (en: 'High', vi: 'Cao')],
        [0, 0, 0, 0, 1],
      ),
      CaseField(
        (en: 'Fastener', vi: 'Chốt'),
        [(en: 'Pin', vi: 'Ghim'), (en: 'Clip', vi: 'Kẹp')],
        [1, 0, 0, 0, 0],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Frame record', vi: 'Hồ sơ khung'),
        (
          en: 'The installer worked on a walnut frame.',
          vi: 'Người lắp đặt làm việc trên khung gỗ óc chó.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Angle mark', vi: 'Dấu góc'),
        (en: 'The final angle was 30 degrees.', vi: 'Góc cuối cùng là 30 độ.'),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Tools or tag', vi: 'Dụng cụ hoặc thẻ'),
        (
          en: 'The installer used a protractor or logged the work on cloth.',
          vi: 'Người lắp đặt dùng thước đo góc hoặc ghi công việc trên thẻ vải.',
        ),
        [
          (field: 2, values: [0]),
          (field: 3, values: [0]),
        ],
        any: true,
      ),
      CaseEvidence(
        (en: 'Photo details', vi: 'Chi tiết ảnh'),
        (
          en: 'The photo shows the low lamp and a pin fastener.',
          vi: 'Ảnh cho thấy đèn thấp và chốt ghim.',
        ),
        [
          (field: 4, values: [0]),
          (field: 5, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Fastener drawer', vi: 'Ngăn chốt'),
        (
          en: 'The matching fastener was filed with the pins.',
          vi: 'Chốt phù hợp được cất cùng loại ghim.',
        ),
        [
          (field: 5, values: [0]),
        ],
      ),
    ],
  ),
  DetectiveCase(
    (en: 'The music box trial', vi: 'Lần thử hộp nhạc'),
    (
      en: 'A music box plays a slower tune after a workshop trial. The curator wants the technician who logged the new tempo.',
      vi: 'Hộp nhạc chơi chậm hơn sau lần thử ở xưởng. Người phụ trách muốn tìm kỹ thuật viên đã ghi nhịp mới.',
    ),
    ['Luan', 'Isla', 'Thi', 'Rami', 'Kit'],
    [
      CaseField(
        (en: 'Test room', vi: 'Phòng thử'),
        [
          (en: 'Quiet room', vi: 'Phòng yên'),
          (en: 'Main hall', vi: 'Sảnh chính'),
        ],
        [0, 0, 1, 0, 0],
      ),
      CaseField(
        (en: 'Tempo', vi: 'Nhịp'),
        [
          (en: '72 bpm', vi: '72 nhịp/phút'),
          (en: '84 bpm', vi: '84 nhịp/phút'),
        ],
        [1, 0, 0, 0, 0],
      ),
      CaseField(
        (en: 'Oil', vi: 'Dầu'),
        [(en: 'Light', vi: 'Loãng'), (en: 'Medium', vi: 'Vừa')],
        [0, 0, 0, 0, 1],
      ),
      CaseField(
        (en: 'Timing card', vi: 'Thẻ bấm giờ'),
        [(en: 'Striped', vi: 'Sọc'), (en: 'Plain', vi: 'Trơn')],
        [0, 0, 1, 1, 1],
      ),
      CaseField(
        (en: 'Lid rest', vi: 'Giá kê nắp'),
        [(en: 'Wood', vi: 'Gỗ'), (en: 'Rubber', vi: 'Cao su')],
        [0, 0, 0, 1, 0],
      ),
      CaseField(
        (en: 'Meter', vi: 'Máy đo'),
        [(en: 'Analog', vi: 'Kim'), (en: 'Digital', vi: 'Điện tử')],
        [0, 0, 0, 1, 0],
      ),
    ],
    [
      CaseEvidence(
        (en: 'Room booking', vi: 'Sổ phòng'),
        (
          en: 'The trial happened in the quiet room.',
          vi: 'Lần thử diễn ra trong phòng yên.',
        ),
        [
          (field: 0, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Tempo sheet', vi: 'Phiếu nhịp'),
        (
          en: 'The logged tempo was 72 bpm.',
          vi: 'Nhịp đã ghi là 72 nhịp/phút.',
        ),
        [
          (field: 1, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Oil or card', vi: 'Dầu hoặc thẻ'),
        (
          en: 'The trial used light oil or a striped timing card.',
          vi: 'Lần thử dùng dầu loãng hoặc thẻ bấm giờ sọc.',
        ),
        [
          (field: 2, values: [0]),
          (field: 3, values: [0]),
        ],
        any: true,
      ),
      CaseEvidence(
        (en: 'Work photo', vi: 'Ảnh làm việc'),
        (
          en: 'The lid rested on wood and the meter was analog.',
          vi: 'Nắp được kê trên gỗ và máy đo dùng kim.',
        ),
        [
          (field: 4, values: [0]),
          (field: 5, values: [0]),
        ],
      ),
      CaseEvidence(
        (en: 'Meter return', vi: 'Sổ trả máy đo'),
        (
          en: 'An analog meter was returned after the trial.',
          vi: 'Máy đo kim được trả lại sau lần thử.',
        ),
        [
          (field: 5, values: [0]),
        ],
      ),
    ],
  ),
];
