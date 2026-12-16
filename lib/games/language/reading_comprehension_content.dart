// Authored passages for Reading Comprehension. Each block is a passage line,
// then question lines "question | answer | three distractors | evidence".
// Answers are inferred, not copied: the evidence is an exact phrase from the
// passage that supports the answer. Both lists still need independent
// native-speaker review before production.

const englishInferences = '''
# Nam put on his coat, picked up his umbrella and looked at the dark clouds outside the window.
What weather does Nam expect? | rain | sunshine, a heat wave, clear skies | dark clouds
Is Nam about to go out? | yes | no, he is going to sleep, he has just come home | put on his coat
# The shop's lights were off, the door was locked, and a sign on the glass said "Back at two".
Is the shop open right now? | no | yes, only for members, it never closes | the door was locked
When will the owner probably return? | at two o'clock | tomorrow, next week, in the morning | Back at two
# Linh yawned again, rubbed her eyes and closed her book halfway through the chapter.
How does Linh feel? | tired | excited, angry, hungry | yawned again
Did Linh finish the chapter? | no | yes, twice, she skipped it | halfway through the chapter
# The plates were empty, the candles had burned down, and the guests were putting on their shoes by the door.
What part of the party is it? | the end | the start, the middle, before anyone arrived | putting on their shoes
Did the guests eat? | yes | no, only the host, nobody came | The plates were empty
# Every seat on the train was taken, and many passengers stood holding the rails.
How busy is the train? | very crowded | almost empty, closed, half full | Every seat on the train was taken
Where are some passengers standing? | on the train | at home, in a café, on the platform outside | passengers stood holding the rails
# Hoa watered the plants, but the soil was still dry the next morning because of the strong sun.
Why was the soil dry? | the strong sun | too much rain, the cold wind, a broken pot | because of the strong sun
What had Hoa done? | watered the plants | painted the fence, cut the grass, picked flowers | watered the plants
# Minh's shoes were muddy, his hair was wet, and he left his dripping umbrella by the door.
What was the weather like outside? | rainy | sunny, snowy, very dry | dripping umbrella
Had Minh just come inside? | yes | no, he was leaving, he never went out | left his dripping umbrella by the door
# The cake had no candles left, the plates were stacked in the sink, and balloons were tied to every chair.
What event had just happened? | a party | a test, a funeral, a race | balloons were tied to every chair
Had people eaten the cake? | yes | no, only one person, nobody came | plates were stacked in the sink
# Lan yawned, rubbed her eyes and turned off the lamp beside her bed.
What is Lan about to do? | go to sleep | go to school, cook dinner, go for a run | turned off the lamp
How does Lan feel? | tired | excited, angry, hungry | yawned
# The football pitch was covered in puddles, and the referee pointed at the dark sky and shook his head.
Will the match go ahead? | no | yes, only the first half, it already finished | shook his head
Why might the match stop? | the weather is bad | a player is hurt, the ball is lost, the crowd left | covered in puddles
# Minh's mother smiled when she saw the clean kitchen and the plates stacked neatly by the sink.
Who probably cleaned the kitchen? | Minh | a cleaner, the neighbour, nobody | clean kitchen
Is his mother pleased? | yes | no, she is angry, she did not notice | smiled
# The dog stood by the front door with its lead in its mouth, wagging its tail.
What does the dog want? | to go for a walk | to sleep, to eat, to have a bath | its lead in its mouth
Is the dog happy? | yes | no, it is scared, it is sick | wagging its tail
# Tuan put on his gloves, wrapped a thick scarf round his neck and stepped out into the snow.
What season is it? | winter | summer, spring, autumn | into the snow
Is it cold outside? | yes | no, it is mild, it is very hot | thick scarf
# The cinema was silent except for the sound of popcorn, and every eye was on the screen.
Has the film started? | yes | no, it has ended, it was cancelled | every eye was on the screen
Are people enjoying the film? | yes | no, they are bored, they are leaving | every eye
# Grandma's suitcase was packed and waiting by the door, and she kept checking her ticket.
Is Grandma going on a trip? | yes | no, she just came back, she is moving house | suitcase was packed
Is she worried about missing it? | yes | no, she is calm, she forgot the ticket | kept checking her ticket
# The candles were lit, the table was covered with presents, and everyone started singing.
What is happening? | a birthday party | a wedding, a school lesson, a funeral | presents
Are people happy? | yes | no, they are sad, they are bored | started singing
''';

const vietnameseInferences = '''
# Nam mặc áo khoác, cầm ô và nhìn những đám mây đen ngoài cửa sổ.
Nam nghĩ thời tiết sẽ thế nào? | mưa | nắng đẹp, nóng gay gắt, trời quang | mây đen
Nam có sắp ra ngoài không? | có | không, cậu sắp đi ngủ, cậu vừa về nhà | mặc áo khoác
# Đèn cửa hàng đã tắt, cửa bị khóa, và tấm biển trên kính ghi "Hai giờ quay lại".
Cửa hàng có đang mở không? | không | có, chỉ mở cho hội viên, không bao giờ đóng | cửa bị khóa
Chủ cửa hàng có lẽ sẽ quay lại khi nào? | lúc hai giờ | ngày mai, tuần sau, buổi sáng | Hai giờ quay lại
# Linh lại ngáp, dụi mắt và gấp sách lại khi chương mới đọc được một nửa.
Linh đang cảm thấy thế nào? | mệt | phấn khích, tức giận, đói | lại ngáp
Linh có đọc xong chương không? | không | có, hai lần, cô bỏ qua chương đó | một nửa
# Đĩa đã trống, nến đã cháy hết, và khách đang mang giày ở cửa.
Bữa tiệc đang ở giai đoạn nào? | lúc kết thúc | lúc bắt đầu, giữa tiệc, trước khi khách đến | khách đang mang giày
Khách đã ăn chưa? | rồi | chưa, chỉ chủ nhà ăn, không ai đến | Đĩa đã trống
# Mọi ghế trên tàu đều có người ngồi, và nhiều hành khách phải đứng vịn tay cầm.
Tàu đông đến mức nào? | rất đông | gần như trống, đã đóng cửa, khá vắng | Mọi ghế trên tàu đều có người ngồi
Một số hành khách đứng ở đâu? | trên tàu | ở nhà, trong quán cà phê, ngoài sân ga | đứng vịn tay cầm
# Hoa đã tưới cây, nhưng sáng hôm sau đất vẫn khô vì nắng quá gắt.
Vì sao đất vẫn khô? | vì nắng gắt | vì mưa nhiều, vì gió lạnh, vì chậu vỡ | vì nắng quá gắt
Hoa đã làm gì? | tưới cây | sơn hàng rào, cắt cỏ, hái hoa | tưới cây
# Giày của Minh dính bùn, tóc ướt sũng, và cậu để chiếc ô còn nhỏ nước cạnh cửa.
Thời tiết bên ngoài thế nào? | trời mưa | trời nắng, có tuyết, rất khô | chiếc ô còn nhỏ nước
Minh vừa từ ngoài vào phải không? | đúng vậy | không, cậu đang đi ra, cậu chưa hề ra ngoài | để chiếc ô còn nhỏ nước cạnh cửa
# Bánh kem không còn nến, đĩa xếp chồng trong bồn rửa, và bóng bay buộc ở mọi chiếc ghế.
Vừa có sự kiện gì? | một bữa tiệc | một bài kiểm tra, một đám tang, một cuộc đua | bóng bay buộc ở mọi chiếc ghế
Mọi người đã ăn bánh chưa? | rồi | chưa, chỉ một người ăn, không ai đến | đĩa xếp chồng trong bồn rửa
# Lan ngáp dài, dụi mắt rồi tắt chiếc đèn cạnh giường.
Lan sắp làm gì? | đi ngủ | đi học, nấu cơm, chạy bộ | tắt chiếc đèn
Lan đang cảm thấy thế nào? | buồn ngủ | háo hức, tức giận, đói bụng | ngáp dài
# Sân bóng đầy vũng nước, trọng tài chỉ lên bầu trời u ám rồi lắc đầu.
Trận đấu có diễn ra không? | không | có, chỉ hiệp một, đã kết thúc rồi | lắc đầu
Vì sao trận đấu có thể bị hoãn? | thời tiết xấu | cầu thủ bị thương, mất bóng, khán giả về hết | đầy vũng nước
# Mẹ Minh mỉm cười khi thấy căn bếp sạch sẽ và chồng bát xếp gọn bên bồn rửa.
Ai có lẽ đã dọn bếp? | Minh | người giúp việc, hàng xóm, không ai cả | căn bếp sạch sẽ
Mẹ có hài lòng không? | có | không, mẹ đang giận, mẹ không để ý | mỉm cười
# Chú chó đứng cạnh cửa, ngậm sợi dây dắt trong miệng và vẫy đuôi rối rít.
Chú chó muốn gì? | đi dạo | đi ngủ, được ăn, được tắm | ngậm sợi dây dắt
Chú chó có vui không? | có | không, nó đang sợ, nó bị ốm | vẫy đuôi
# Tuấn đeo găng tay, quấn khăn len dày quanh cổ rồi bước ra ngoài trời tuyết.
Đang là mùa nào? | mùa đông | mùa hè, mùa xuân, mùa thu | trời tuyết
Bên ngoài có lạnh không? | có | không, trời ấm, trời rất nóng | khăn len dày
# Rạp chiếu phim im phăng phắc, chỉ có tiếng nhai bỏng ngô, mọi ánh mắt đều hướng lên màn hình.
Phim đã bắt đầu chưa? | rồi | chưa, phim đã hết, phim bị hủy | hướng lên màn hình
Khán giả có thích phim không? | có | không, họ đang chán, họ đang ra về | mọi ánh mắt
# Va li của bà đã xếp xong đặt cạnh cửa, và bà cứ xem đi xem lại tấm vé.
Bà sắp đi xa phải không? | phải | không, bà vừa về, bà đang chuyển nhà | Va li của bà đã xếp xong
Bà có lo bị lỡ chuyến không? | có | không, bà rất bình tĩnh, bà quên vé rồi | xem đi xem lại tấm vé
# Nến đã thắp, bàn đầy quà và mọi người bắt đầu cất tiếng hát.
Chuyện gì đang diễn ra? | tiệc sinh nhật | đám cưới, giờ học, buổi họp | bàn đầy quà
Mọi người có vui không? | có | không, họ đang buồn, họ đang chán | cất tiếng hát
''';
