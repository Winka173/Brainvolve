// Authored Four Groups puzzles. English and Vietnamese content awaits
// independent native-speaker review (AUD-020). Each puzzle has four groups
// of four words; no word appears twice in a puzzle.

typedef FourGroup = ({String name, List<String> words});
typedef FourGroupsPuzzleContent = List<FourGroup>;

/// Reads compact puzzles: one group per line as "Name: a, b, c, d", puzzles
/// separated by blank lines.
List<FourGroupsPuzzleContent> parseFourGroups(String text) => [
  if (text.trim().isNotEmpty)
    for (final block in text.trim().split(RegExp(r'\n\s*\n')))
      [
        for (final line in block.trim().split('\n'))
          (
            name: line.substring(0, line.indexOf(':')).trim(),
            words: [
              for (final w in line.substring(line.indexOf(':') + 1).split(','))
                w.trim(),
            ],
          ),
      ],
];

const fourGroupsEnglish = <FourGroupsPuzzleContent>[
  [
    (name: 'Fruits', words: ['apple', 'mango', 'pear', 'plum']),
    (name: 'Colours', words: ['red', 'blue', 'green', 'yellow']),
    (name: 'Planets', words: ['mars', 'venus', 'earth', 'saturn']),
    (name: 'Weather', words: ['rain', 'snow', 'wind', 'fog']),
  ],
  [
    (name: 'Kitchen tools', words: ['spoon', 'whisk', 'ladle', 'grater']),
    (name: 'Trees', words: ['oak', 'pine', 'birch', 'maple']),
    (name: 'Shapes', words: ['circle', 'square', 'triangle', 'oval']),
    (name: 'Insects', words: ['ant', 'bee', 'moth', 'beetle']),
  ],
  [
    (name: 'Music instruments', words: ['piano', 'violin', 'drum', 'flute']),
    (name: 'Body parts', words: ['knee', 'elbow', 'ankle', 'wrist']),
    (name: 'Sports', words: ['tennis', 'rugby', 'golf', 'hockey']),
    (name: 'Furniture', words: ['sofa', 'desk', 'shelf', 'stool']),
  ],
  [
    (name: 'Birds', words: ['robin', 'eagle', 'owl', 'swan']),
    (name: 'Metals', words: ['iron', 'copper', 'silver', 'tin']),
    (name: 'Clothes', words: ['shirt', 'scarf', 'jacket', 'sock']),
    (name: 'Vegetables', words: ['carrot', 'onion', 'leek', 'pea']),
  ],
  [
    (name: 'Ocean animals', words: ['whale', 'shark', 'squid', 'crab']),
    (name: 'Emotions', words: ['joy', 'fear', 'anger', 'pride']),
    (name: 'Vehicles', words: ['bus', 'van', 'tram', 'truck']),
    (name: 'Drinks', words: ['tea', 'coffee', 'juice', 'milk']),
  ],
  [
    (name: 'Seasons', words: ['spring', 'summer', 'autumn', 'winter']),
    (name: 'Gems', words: ['ruby', 'pearl', 'jade', 'opal']),
    (name: 'Tools', words: ['hammer', 'saw', 'drill', 'wrench']),
    (name: 'Desserts', words: ['cake', 'pie', 'tart', 'pudding']),
  ],
  [
    (name: 'Farm animals', words: ['cow', 'goat', 'sheep', 'pig']),
    (name: 'Card games', words: ['poker', 'bridge', 'snap', 'rummy']),
    (name: 'Rooms', words: ['kitchen', 'attic', 'hall', 'cellar']),
    (name: 'Spices', words: ['pepper', 'ginger', 'cumin', 'clove']),
  ],
  [
    (name: 'Things in the sky', words: ['cloud', 'star', 'moon', 'comet']),
    (name: 'Jobs', words: ['nurse', 'pilot', 'baker', 'judge']),
    (name: 'Flowers', words: ['rose', 'tulip', 'lily', 'daisy']),
    (name: 'Dances', words: ['tango', 'waltz', 'salsa', 'polka']),
  ],
  [
    (name: 'Ways to move fast', words: ['dash', 'sprint', 'race', 'bolt']),
    (name: 'Breakfast foods', words: ['toast', 'cereal', 'bacon', 'egg']),
    (name: 'Writing tools', words: ['pen', 'pencil', 'marker', 'chalk']),
    (name: 'Big cats', words: ['lion', 'tiger', 'puma', 'leopard']),
  ],
  [
    (name: 'Keyboard keys', words: ['shift', 'enter', 'space', 'tab']),
    (name: 'Mountains words', words: ['peak', 'ridge', 'summit', 'slope']),
    (name: 'Baby animals', words: ['puppy', 'kitten', 'calf', 'foal']),
    (name: 'Coins and money', words: ['penny', 'dime', 'cent', 'euro']),
  ],
];

const fourGroupsVietnamese = <FourGroupsPuzzleContent>[
  [
    (name: 'Trái cây', words: ['xoài', 'chuối', 'cam', 'ổi']),
    (name: 'Màu sắc', words: ['đỏ', 'xanh', 'vàng', 'tím']),
    (name: 'Thời tiết', words: ['mưa', 'nắng', 'gió', 'sương']),
    (name: 'Con vật nuôi', words: ['chó', 'mèo', 'gà', 'vịt']),
  ],
  [
    (name: 'Đồ dùng nhà bếp', words: ['nồi', 'chảo', 'muỗng', 'đũa']),
    (name: 'Loài cây', words: ['tre', 'thông', 'bàng', 'phượng']),
    (name: 'Hình khối', words: ['tròn', 'vuông', 'tam giác', 'bầu dục']),
    (name: 'Côn trùng', words: ['kiến', 'ong', 'bướm', 'chuồn chuồn']),
  ],
  [
    (name: 'Nhạc cụ', words: ['đàn bầu', 'sáo', 'trống', 'đàn tranh']),
    (name: 'Bộ phận cơ thể', words: ['đầu gối', 'khuỷu tay', 'cổ chân', 'vai']),
    (name: 'Môn thể thao', words: ['bóng đá', 'cầu lông', 'bơi', 'cờ vua']),
    (name: 'Đồ nội thất', words: ['ghế', 'bàn', 'tủ', 'giường']),
  ],
  [
    (name: 'Loài chim', words: ['sẻ', 'cò', 'đại bàng', 'cú']),
    (name: 'Kim loại', words: ['sắt', 'đồng', 'bạc', 'nhôm']),
    (name: 'Quần áo', words: ['áo dài', 'khăn', 'quần', 'nón']),
    (name: 'Rau củ', words: ['cà rốt', 'hành', 'bắp cải', 'khoai']),
  ],
  [
    (name: 'Sinh vật biển', words: ['cá voi', 'cá mập', 'mực', 'cua']),
    (name: 'Cảm xúc', words: ['vui', 'buồn', 'giận', 'sợ']),
    (name: 'Phương tiện', words: ['xe buýt', 'xe máy', 'tàu hỏa', 'thuyền']),
    (name: 'Đồ uống', words: ['trà', 'cà phê', 'nước mía', 'sữa']),
  ],
  [
    (name: 'Mùa trong năm', words: ['xuân', 'hạ', 'thu', 'đông']),
    (name: 'Đá quý', words: ['ngọc', 'kim cương', 'hồng ngọc', 'mã não']),
    (name: 'Dụng cụ', words: ['búa', 'cưa', 'kìm', 'tua vít']),
    (name: 'Món tráng miệng', words: ['chè', 'bánh flan', 'kem', 'sữa chua']),
  ],
  [
    (name: 'Gia súc', words: ['trâu', 'bò', 'dê', 'lợn']),
    (name: 'Món ăn Việt', words: ['phở', 'bún chả', 'bánh mì', 'gỏi cuốn']),
    (name: 'Phòng trong nhà', words: ['bếp', 'phòng khách', 'gác', 'sân']),
    (name: 'Gia vị', words: ['tiêu', 'gừng', 'nghệ', 'sả']),
  ],
  [
    (name: 'Trên bầu trời', words: ['mây', 'sao', 'trăng', 'cầu vồng']),
    (name: 'Nghề nghiệp', words: ['y tá', 'phi công', 'thợ bánh', 'thẩm phán']),
    (name: 'Loài hoa', words: ['hoa hồng', 'hoa sen', 'hoa mai', 'hoa đào']),
    (name: 'Điệu nhảy', words: ['tango', 'valse', 'salsa', 'rumba']),
  ],
  [
    (name: 'Thành phố Việt Nam', words: ['Huế', 'Đà Lạt', 'Hội An', 'Vinh']),
    (name: 'Đồ ăn sáng', words: ['xôi', 'cháo', 'bánh cuốn', 'trứng']),
    (name: 'Đồ dùng học tập', words: ['bút', 'thước', 'tẩy', 'phấn']),
    (name: 'Họ nhà mèo lớn', words: ['sư tử', 'hổ', 'báo', 'linh miêu']),
  ],
  [
    (name: 'Phím trên bàn phím', words: ['Shift', 'Enter', 'Tab', 'Esc']),
    (name: 'Địa hình', words: ['núi', 'đồi', 'thung lũng', 'cao nguyên']),
    (name: 'Con non', words: ['nghé', 'bê', 'gà con', 'chó con']),
    (name: 'Tiền tệ', words: ['đồng', 'đô la', 'yên', 'euro']),
  ],
];
