typedef StoryAnswerText = ({
  String english,
  String vietnamese,
  String answerEnglish,
  String answerVietnamese,
  List<String> alternativesEnglish,
  List<String> alternativesVietnamese,
});

typedef StoryPassage = ({
  String titleEnglish,
  String titleVietnamese,
  String shortEnglish,
  String shortVietnamese,
  String detailEnglish,
  String detailVietnamese,
  String extraEnglish,
  String extraVietnamese,
  List<StoryAnswerText> questions,
});

/// Original fictional passages and observable facts. Each successive paragraph
/// introduces a separate question for the higher tiers.
const storyPassages = <StoryPassage>[
  (
    titleEnglish: 'An early delivery',
    titleVietnamese: 'Chuyến giao hàng sớm',
    shortEnglish:
        'At sunrise, Mai carried a basket of pears to the ferry. She wrapped the handle in a blue ribbon so it would be easy to spot.',
    shortVietnamese:
        'Lúc mặt trời mọc, Mai mang một giỏ lê ra bến phà. Cô buộc một dải ruy băng xanh lam vào quai giỏ để dễ nhận ra.',
    detailEnglish:
        'The ferryman asked her to leave the basket beside a wooden bench while he untied the boat.',
    detailVietnamese:
        'Người lái phà bảo cô đặt giỏ cạnh một chiếc ghế gỗ trong lúc ông tháo dây buộc phà.',
    extraEnglish:
        'Before boarding, Mai bought a cup of tea from the stall by the gate.',
    extraVietnamese:
        'Trước khi lên phà, Mai mua một tách trà ở quầy cạnh cổng.',
    questions: [
      (
        english: 'What fruit was in the basket?',
        vietnamese: 'Trong giỏ có quả gì?',
        answerEnglish: 'pears',
        answerVietnamese: 'lê',
        alternativesEnglish: ['apples', 'plums', 'peaches'],
        alternativesVietnamese: ['táo', 'mận', 'đào'],
      ),
      (
        english: 'Where did Mai leave the basket?',
        vietnamese: 'Mai đặt giỏ cạnh vật gì?',
        answerEnglish: 'a wooden bench',
        answerVietnamese: 'một chiếc ghế gỗ',
        alternativesEnglish: ['a stone step', 'a lamp post', 'a ticket desk'],
        alternativesVietnamese: ['một bậc đá', 'một cột đèn', 'một quầy vé'],
      ),
      (
        english: 'What did Mai buy before boarding?',
        vietnamese: 'Mai mua gì trước khi lên phà?',
        answerEnglish: 'a cup of tea',
        answerVietnamese: 'một tách trà',
        alternativesEnglish: [
          'a cup of coffee',
          'a bowl of soup',
          'a bottle of juice',
        ],
        alternativesVietnamese: [
          'một tách cà phê',
          'một bát súp',
          'một chai nước ép',
        ],
      ),
    ],
  ),
  (
    titleEnglish: 'The reading room',
    titleVietnamese: 'Phòng đọc sách',
    shortEnglish:
        'Noah returned an atlas to the library on Tuesday. He placed it on the desk by the entrance.',
    shortVietnamese:
        'Noah trả một cuốn tập bản đồ cho thư viện vào thứ Ba. Cậu đặt sách trên bàn gần lối vào.',
    detailEnglish:
        'A librarian asked Noah to water the fern before the reading group arrived.',
    detailVietnamese:
        'Cô thủ thư nhờ Noah tưới cây dương xỉ trước khi nhóm đọc sách tới.',
    extraEnglish:
        'The group met in Room Four because the large room was being painted.',
    extraVietnamese: 'Nhóm gặp nhau ở phòng số bốn vì phòng lớn đang được sơn.',
    questions: [
      (
        english: 'Which day did Noah return the book?',
        vietnamese: 'Noah trả sách vào ngày nào?',
        answerEnglish: 'Tuesday',
        answerVietnamese: 'thứ Ba',
        alternativesEnglish: ['Monday', 'Wednesday', 'Friday'],
        alternativesVietnamese: ['thứ Hai', 'thứ Tư', 'thứ Sáu'],
      ),
      (
        english: 'Which plant did Noah water?',
        vietnamese: 'Noah tưới cây gì?',
        answerEnglish: 'the fern',
        answerVietnamese: 'cây dương xỉ',
        alternativesEnglish: ['the orchid', 'the cactus', 'the rose'],
        alternativesVietnamese: ['cây lan', 'cây xương rồng', 'cây hoa hồng'],
      ),
      (
        english: 'Where did the group meet?',
        vietnamese: 'Nhóm gặp nhau ở phòng nào?',
        answerEnglish: 'Room Four',
        answerVietnamese: 'phòng số bốn',
        alternativesEnglish: ['Room Two', 'Room Three', 'Room Five'],
        alternativesVietnamese: ['phòng số hai', 'phòng số ba', 'phòng số năm'],
      ),
    ],
  ),
  (
    titleEnglish: 'A kite at the park',
    titleVietnamese: 'Con diều trong công viên',
    shortEnglish:
        'An flew a kite near the pond. A strong gust pulled its tail into the branches of a willow tree.',
    shortVietnamese:
        'An thả diều gần hồ. Một cơn gió mạnh kéo đuôi diều mắc vào cành cây liễu.',
    detailEnglish:
        'An asked Linh for help. Linh brought a long bamboo pole from the tool shed.',
    detailVietnamese:
        'An nhờ Linh giúp. Linh mang một cây sào tre dài từ nhà kho ra.',
    extraEnglish:
        'Once the tail came free, An wound the string around a cardboard tube.',
    extraVietnamese:
        'Khi gỡ được đuôi diều, An cuộn dây quanh một ống bìa cứng.',
    questions: [
      (
        english: 'What kind of tree caught the tail?',
        vietnamese: 'Đuôi diều mắc vào cây gì?',
        answerEnglish: 'a willow tree',
        answerVietnamese: 'cây liễu',
        alternativesEnglish: ['a pine tree', 'an oak tree', 'a palm tree'],
        alternativesVietnamese: ['cây thông', 'cây sồi', 'cây cọ'],
      ),
      (
        english: 'What did Linh bring?',
        vietnamese: 'Linh mang vật gì ra?',
        answerEnglish: 'a long bamboo pole',
        answerVietnamese: 'một cây sào tre dài',
        alternativesEnglish: ['a short ladder', 'a rope', 'a fishing net'],
        alternativesVietnamese: [
          'một chiếc thang ngắn',
          'một sợi dây thừng',
          'một cái vợt',
        ],
      ),
      (
        english: 'What did An wind the string around?',
        vietnamese: 'An cuộn dây quanh vật gì?',
        answerEnglish: 'a cardboard tube',
        answerVietnamese: 'một ống bìa cứng',
        alternativesEnglish: ['a wooden handle', 'a metal ring', 'a glass jar'],
        alternativesVietnamese: [
          'một cán gỗ',
          'một vòng kim loại',
          'một lọ thủy tinh',
        ],
      ),
    ],
  ),
  (
    titleEnglish: 'Rain on the roof',
    titleVietnamese: 'Mưa trên mái nhà',
    shortEnglish:
        'When rain began, Alex moved the garden cushions into the hall. One cushion had a yellow stripe.',
    shortVietnamese:
        'Khi trời bắt đầu mưa, Alex mang những chiếc đệm ngoài vườn vào hành lang. Một chiếc đệm có sọc vàng.',
    detailEnglish:
        'The neighbor left a spare umbrella in a basket beside the porch.',
    detailVietnamese:
        'Người hàng xóm để một chiếc ô dự phòng trong giỏ cạnh hiên nhà.',
    extraEnglish:
        'The rain stopped just before six, when Alex opened the back door again.',
    extraVietnamese: 'Mưa tạnh ngay trước sáu giờ, lúc Alex mở lại cửa sau.',
    questions: [
      (
        english: 'What color was the stripe?',
        vietnamese: 'Sọc trên đệm có màu gì?',
        answerEnglish: 'yellow',
        answerVietnamese: 'vàng',
        alternativesEnglish: ['blue', 'green', 'red'],
        alternativesVietnamese: ['xanh lam', 'xanh lá', 'đỏ'],
      ),
      (
        english: 'What did the neighbor leave?',
        vietnamese: 'Người hàng xóm để lại vật gì?',
        answerEnglish: 'a spare umbrella',
        answerVietnamese: 'một chiếc ô dự phòng',
        alternativesEnglish: [
          'a folded towel',
          'a watering can',
          'a pair of boots',
        ],
        alternativesVietnamese: [
          'một chiếc khăn gấp',
          'một bình tưới cây',
          'một đôi ủng',
        ],
      ),
      (
        english: 'When did the rain stop?',
        vietnamese: 'Mưa tạnh lúc nào?',
        answerEnglish: 'just before six',
        answerVietnamese: 'ngay trước sáu giờ',
        alternativesEnglish: [
          'just before four',
          'just after five',
          'just after seven',
        ],
        alternativesVietnamese: [
          'ngay trước bốn giờ',
          'ngay sau năm giờ',
          'ngay sau bảy giờ',
        ],
      ),
    ],
  ),
  (
    titleEnglish: 'The chalk sign',
    titleVietnamese: 'Tấm bảng viết phấn',
    shortEnglish:
        'Bảo drew a moon on the sign outside the café. The sign stood beside the bicycle rack.',
    shortVietnamese:
        'Bảo vẽ một mặt trăng lên tấm bảng ngoài quán cà phê. Tấm bảng đặt cạnh giá để xe đạp.',
    detailEnglish:
        'A customer asked for lemonade and waited at the short table.',
    detailVietnamese:
        'Một vị khách gọi nước chanh và ngồi chờ ở chiếc bàn thấp.',
    extraEnglish: 'Before closing, Bảo wiped the sign with a damp cloth.',
    extraVietnamese: 'Trước khi đóng cửa, Bảo lau bảng bằng một chiếc khăn ẩm.',
    questions: [
      (
        english: 'What did Bảo draw?',
        vietnamese: 'Bảo vẽ hình gì?',
        answerEnglish: 'a moon',
        answerVietnamese: 'một mặt trăng',
        alternativesEnglish: ['a star', 'a mountain', 'a fish'],
        alternativesVietnamese: ['một ngôi sao', 'một ngọn núi', 'một con cá'],
      ),
      (
        english: 'Which drink did the customer order?',
        vietnamese: 'Vị khách gọi đồ uống gì?',
        answerEnglish: 'lemonade',
        answerVietnamese: 'nước chanh',
        alternativesEnglish: ['iced tea', 'apple juice', 'milk'],
        alternativesVietnamese: ['trà đá', 'nước táo', 'sữa'],
      ),
      (
        english: 'What did Bảo use to wipe the sign?',
        vietnamese: 'Bảo dùng gì để lau bảng?',
        answerEnglish: 'a damp cloth',
        answerVietnamese: 'một chiếc khăn ẩm',
        alternativesEnglish: [
          'a paper napkin',
          'a dry brush',
          'a kitchen sponge',
        ],
        alternativesVietnamese: [
          'một tờ khăn giấy',
          'một chiếc bàn chải khô',
          'một miếng bọt biển',
        ],
      ),
    ],
  ),
  (
    titleEnglish: 'Upstairs studio',
    titleVietnamese: 'Xưởng vẽ trên gác',
    shortEnglish:
        'Ellis set up an easel by the east window. The morning light fell across a bowl of lemons.',
    shortVietnamese:
        'Ellis dựng giá vẽ cạnh cửa sổ phía đông. Ánh sáng buổi sáng chiếu lên một bát chanh vàng.',
    detailEnglish:
        'Before painting, Ellis sharpened a pencil and opened a gray notebook.',
    detailVietnamese:
        'Trước khi vẽ, Ellis gọt bút chì rồi mở một cuốn sổ màu xám.',
    extraEnglish:
        'At the end of the session, the painting went onto the top shelf to dry.',
    extraVietnamese: 'Cuối buổi, bức tranh được đặt lên kệ trên cùng cho khô.',
    questions: [
      (
        english: 'Which direction did the window face?',
        vietnamese: 'Cửa sổ quay về hướng nào?',
        answerEnglish: 'east',
        answerVietnamese: 'phía đông',
        alternativesEnglish: ['north', 'west', 'south'],
        alternativesVietnamese: ['phía bắc', 'phía tây', 'phía nam'],
      ),
      (
        english: 'What color was the notebook?',
        vietnamese: 'Cuốn sổ có màu gì?',
        answerEnglish: 'gray',
        answerVietnamese: 'xám',
        alternativesEnglish: ['green', 'white', 'brown'],
        alternativesVietnamese: ['xanh lá', 'trắng', 'nâu'],
      ),
      (
        english: 'Where did the painting dry?',
        vietnamese: 'Bức tranh được đặt ở đâu cho khô?',
        answerEnglish: 'the top shelf',
        answerVietnamese: 'kệ trên cùng',
        alternativesEnglish: [
          'the bottom shelf',
          'the hallway',
          'the workbench',
        ],
        alternativesVietnamese: ['kệ dưới cùng', 'hành lang', 'bàn làm việc'],
      ),
    ],
  ),
];
