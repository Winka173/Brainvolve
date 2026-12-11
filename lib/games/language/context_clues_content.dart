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
''';
