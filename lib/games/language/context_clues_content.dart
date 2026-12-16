// Authored items for Context Clues. Each line is
// "sentence and a question about one word | meaning | three wrong meanings".
// The sentence itself makes the meaning clear, and wrong meanings never
// contain commas. Both lists still need independent native-speaker review
// before production.

const englishClues = '''
The arid desert had not seen rain for three years. What does "arid" mean? | very dry | very wet, very cold, very crowded
After the long hike, the famished boys ate everything on the table. What does "famished" mean? | very hungry | very sleepy, very rich, very quiet
The room was so dim that we could hardly read our books. What does "dim" mean? | not bright | very large, too noisy, very warm
She was elated when she heard she had won first prize. What does "elated" mean? | very happy | very angry, very bored, very afraid
The fragile glass broke as soon as it touched the floor. What does "fragile" mean? | easily broken | very heavy, brightly coloured, very old
He spoke so rapidly that nobody could follow him. What does "rapidly" mean? | very fast | very softly, very rudely, very clearly
The ancient temple was built more than two thousand years ago. What does "ancient" mean? | very old | very tall, very modern, very small
The puppy was timid and hid behind the sofa whenever guests arrived. What does "timid" mean? | shy and easily frightened | loud and playful, hungry and thirsty, tired and sick
The vast field stretched further than we could see. What does "vast" mean? | very large | very green, very flat, very muddy
Because the soup was bland, Dad added salt and pepper. What does "bland" mean? | without much taste | too hot, too thick, very sweet
The weary travellers fell asleep the moment they sat down. What does "weary" mean? | very tired | very lost, very cheerful, very late
The path was so narrow that only one person could pass at a time. What does "narrow" mean? | not wide | not long, not safe, not clean
The cautious driver slowed down long before every bend. What does "cautious" mean? | careful | careless, sleepy, angry
The soup was so scalding that nobody could taste it for minutes. What does "scalding" mean? | very hot | very cold, very salty, very thin
After the storm, the river was murky and we could not see the stones. What does "murky" mean? | dark and unclear | very fast, very clean, very shallow
The generous neighbour shared her apples with the whole street. What does "generous" mean? | happy to give | very old, very rich, very quiet
He was so drowsy after lunch that he nodded off at his desk. What does "drowsy" mean? | sleepy | hungry, nervous, excited
The tiny kitten was so frail that it could barely stand. What does "frail" mean? | weak | noisy, fluffy, playful
The cheerful music made everyone smile and tap their feet. What does "cheerful" mean? | happy | slow, loud, strange
The hikers reached the summit and could see the whole valley below. What does "summit" mean? | top of a mountain | river bank, forest path, cave
The ancient castle had stood on the hill for over a thousand years. What does "ancient" mean? | very old | very new, very tall, very small
The timid kitten hid under the bed whenever visitors came. What does "timid" mean? | shy and easily scared | very loud, very hungry, very playful
The soup was so bland that we added salt and pepper. What does "bland" mean? | without much taste | too spicy, too hot, very thick
The vast field stretched as far as the eye could see. What does "vast" mean? | very large | very muddy, very narrow, very green
He was so drowsy after lunch that he fell asleep at his desk. What does "drowsy" mean? | sleepy | angry, cheerful, hungry
The path was so narrow that only one person could walk on it at a time. What does "narrow" mean? | not wide | very long, very steep, very busy
Her generous uncle gave every child in the street a present. What does "generous" mean? | happy to give | very strict, very old, often late
The puppy was filthy after rolling in the mud all afternoon. What does "filthy" mean? | very dirty | very tired, very wet, very small
The weary travellers sat down as soon as they reached the inn. What does "weary" mean? | very tired | very rich, very lost, very noisy
The baby's giggle was contagious, and soon everyone was laughing. What does "contagious" mean? | spreading to others | very quiet, very short, hard to hear
The old bridge was unstable, so nobody was allowed to cross it. What does "unstable" mean? | likely to fall or move | freshly painted, very wide, very popular
Our neighbour is so punctual that he is never a minute late. What does "punctual" mean? | on time | very tall, very friendly, very quick
The noise from the drill was unbearable, so we closed every window. What does "unbearable" mean? | too much to stand | very pleasant, very soft, very short
The plants wilted because nobody watered them during the holiday. What does "wilted" mean? | drooped and became weak | grew taller, changed colour, bloomed
The detective examined the scene to find clues. What does "examined" mean? | looked at carefully | cleaned quickly, left quietly, drew a map
The children were jubilant when the snow day was announced. What does "jubilant" mean? | full of joy | very worried, very cold, very bored
The ice on the lake was too thin to walk on safely. What does "thin" mean? | not thick | very smooth, very blue, very old
She was reluctant to jump into the cold pool and stood at the edge for ages. What does "reluctant" mean? | not wanting to | very eager, very proud, very fast
The lemonade was so tart that it made him pull a face. What does "tart" mean? | sharp and sour | very sweet, very cold, very fizzy
The storm left the garden in chaos, with branches and leaves everywhere. What does "chaos" mean? | complete disorder | perfect order, bright colour, total silence
''';

const vietnameseClues = '''
Vùng đất khô cằn ấy đã ba năm không có mưa. "Khô cằn" nghĩa là gì? | rất khô và thiếu nước | rất ẩm ướt, rất lạnh, rất đông đúc
Sau chuyến leo núi dài, bọn trẻ đói meo nên ăn hết mọi thứ trên bàn. "Đói meo" nghĩa là gì? | rất đói | rất buồn ngủ, rất giàu, rất im lặng
Căn phòng tối om đến mức chúng tôi không đọc được sách. "Tối om" nghĩa là gì? | rất tối | rất rộng, rất ồn, rất ấm
Cô ấy mừng rỡ khi biết mình đoạt giải nhất. "Mừng rỡ" nghĩa là gì? | rất vui | rất tức giận, rất chán, rất sợ
Chiếc cốc mỏng manh vỡ ngay khi chạm sàn. "Mỏng manh" nghĩa là gì? | dễ vỡ | rất nặng, nhiều màu, rất cũ
Anh ấy nói liến thoắng đến mức không ai theo kịp. "Liến thoắng" nghĩa là gì? | nói rất nhanh | nói rất nhỏ, nói thô lỗ, nói rõ ràng
Ngôi đền cổ kính được xây hơn hai nghìn năm trước. "Cổ kính" nghĩa là gì? | cũ và lâu đời | rất cao, rất hiện đại, rất nhỏ
Chú chó nhút nhát trốn sau ghế mỗi khi có khách đến. "Nhút nhát" nghĩa là gì? | rụt rè và dễ sợ | ồn ào, ham chơi, đói khát
Cánh đồng bao la trải dài đến tận chân trời. "Bao la" nghĩa là gì? | rất rộng lớn | rất xanh, rất phẳng, rất lầy lội
Vì món canh nhạt nhẽo nên bố cho thêm muối và tiêu. "Nhạt nhẽo" nghĩa là gì? | ít vị | quá cay, quá đặc, rất ngọt
Những người lữ khách mệt lả ngủ thiếp đi ngay khi vừa ngồi xuống. "Mệt lả" nghĩa là gì? | rất mệt | rất lạc đường, rất vui vẻ, rất muộn
Con đường hẹp đến mức mỗi lần chỉ một người đi qua được. "Hẹp" nghĩa là gì? | không rộng | không dài, không an toàn, không sạch
Người lái xe thận trọng giảm tốc từ xa trước mỗi khúc cua. "Thận trọng" nghĩa là gì? | cẩn thận | cẩu thả, buồn ngủ, tức giận
Bát canh nóng bỏng đến mức không ai húp nổi trong mấy phút. "Nóng bỏng" nghĩa là gì? | rất nóng | rất lạnh, rất mặn, rất loãng
Sau cơn bão, nước sông đục ngầu đến mức không thấy đá dưới đáy. "Đục ngầu" nghĩa là gì? | rất đục | rất nhanh, rất trong, rất cạn
Bà hàng xóm hào phóng chia táo cho cả phố. "Hào phóng" nghĩa là gì? | sẵn lòng cho | rất già, rất giàu, rất im lặng
Ăn trưa xong anh ấy lơ mơ đến mức ngủ gục trên bàn. "Lơ mơ" nghĩa là gì? | buồn ngủ | đói bụng, lo lắng, phấn khích
Chú mèo con yếu ớt đến mức gần như không đứng nổi. "Yếu ớt" nghĩa là gì? | yếu | ồn ào, mềm mượt, ham chơi
Bản nhạc rộn ràng khiến ai cũng mỉm cười và nhịp chân. "Rộn ràng" nghĩa là gì? | vui tươi | chậm rãi, ầm ĩ, kỳ lạ
Đoàn leo núi lên tới đỉnh và nhìn thấy cả thung lũng bên dưới. "Đỉnh" nghĩa là gì? | chỗ cao nhất của núi | bờ sông, lối mòn trong rừng, hang động
Tòa lâu đài cổ kính đã đứng trên đồi hơn một nghìn năm. "Cổ kính" nghĩa là gì? | rất cũ và lâu đời | rất mới, rất cao, rất nhỏ
Chú mèo con nhút nhát trốn dưới gầm giường mỗi khi có khách. "Nhút nhát" nghĩa là gì? | hay sợ và ngại ngùng | rất ồn ào, rất đói, rất nghịch
Bát canh nhạt thếch nên chúng tôi phải nêm thêm muối. "Nhạt thếch" nghĩa là gì? | rất nhạt, thiếu vị | quá cay, quá nóng, rất đặc
Cánh đồng bao la trải dài tới tận chân trời. "Bao la" nghĩa là gì? | rất rộng lớn | rất lầy lội, rất hẹp, rất xanh
Ăn trưa xong anh ấy buồn ngủ díp mắt và ngủ gục trên bàn. "Díp mắt" nghĩa là gì? | mắt muốn nhắm lại vì buồn ngủ | rất tức giận, rất vui, rất đói
Con đường chật hẹp đến mức mỗi lần chỉ một người đi được. "Chật hẹp" nghĩa là gì? | không rộng | rất dài, rất dốc, rất đông
Người chú hào phóng tặng quà cho mọi đứa trẻ trong xóm. "Hào phóng" nghĩa là gì? | sẵn lòng cho người khác | rất nghiêm khắc, rất già, hay đến muộn
Chú chó lấm lem sau cả buổi chiều lăn lộn trong bùn. "Lấm lem" nghĩa là gì? | dính bẩn khắp người | rất mệt, rất ướt, rất nhỏ
Những người đi đường mệt lả ngồi phịch xuống ngay khi tới quán trọ. "Mệt lả" nghĩa là gì? | rất mệt, không còn sức | rất giàu, bị lạc, rất ồn
Cây cầu cũ đã lung lay nên không ai được đi qua. "Lung lay" nghĩa là gì? | không vững, dễ đổ | mới sơn, rất rộng, rất nổi tiếng
Bác hàng xóm rất đúng giờ, chưa bao giờ trễ một phút. "Đúng giờ" nghĩa là gì? | không đến muộn | rất cao, rất thân thiện, rất nhanh
Tiếng khoan inh tai đến mức cả nhà phải đóng hết cửa sổ. "Inh tai" nghĩa là gì? | ồn đến chói tai | rất êm, rất nhỏ, rất ngắn
Cây héo rũ vì cả kỳ nghỉ không ai tưới nước. "Héo rũ" nghĩa là gì? | khô và rủ xuống | cao lên, đổi màu, nở hoa
Thám tử xem xét kỹ lưỡng hiện trường để tìm manh mối. "Kỹ lưỡng" nghĩa là gì? | cẩn thận, chi tiết | vội vàng, qua loa, lặng lẽ
Bọn trẻ reo hò mừng rỡ khi biết được nghỉ học vì tuyết. "Mừng rỡ" nghĩa là gì? | rất vui mừng | rất lo lắng, rất lạnh, rất chán
Cô bé chần chừ mãi bên mép hồ bơi vì nước quá lạnh. "Chần chừ" nghĩa là gì? | ngần ngại, chưa muốn làm | rất hăng hái, rất tự hào, rất nhanh
Cốc nước chanh chua lè khiến cậu nhăn cả mặt. "Chua lè" nghĩa là gì? | rất chua | rất ngọt, rất lạnh, có ga
Sau cơn bão, khu vườn ngổn ngang cành cây và lá rụng. "Ngổn ngang" nghĩa là gì? | bừa bộn, lộn xộn | gọn gàng, rực rỡ, im lặng
Căn bếp sáng choang sau khi mẹ thay bóng đèn mới. "Sáng choang" nghĩa là gì? | rất sáng | rất tối, rất bẩn, rất chật
Ông lão chậm rãi bước từng bước lên cầu thang. "Chậm rãi" nghĩa là gì? | thong thả, không vội | rất nhanh, rất vội, rất mạnh
''';
