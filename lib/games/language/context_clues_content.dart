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
''';
