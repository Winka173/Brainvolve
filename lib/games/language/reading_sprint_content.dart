// Authored passages for Reading Sprint. Each block is a short passage line,
// then one or more question lines "question | answer | three distractors".
// Every answer is stated directly in its passage, and no distractor is.
// Both lists still need independent native-speaker review before production.

const englishPassages = '''
# Mai walks her dog every morning before school. Today it rained, so she took an umbrella and a towel for the dog.
What did Mai take because of the rain? | an umbrella | a bicycle, a sandwich, a ball
When does Mai walk her dog? | every morning | every evening, on weekends, at noon
# The village library opens at ten and closes at six. On Sundays it is closed, but the reading garden stays open.
What stays open on Sundays? | the reading garden | the library, the café, the museum
When does the library close? | at six | at ten, at noon, at nine
# Tom planted beans in April. By June the plants were taller than him, and in July he picked his first beans.
When did Tom pick his first beans? | in July | in April, in June, in May
What did Tom plant? | beans | tomatoes, carrots, apples
# The red bus leaves the station every twenty minutes. The blue bus only runs in the morning.
Which bus runs only in the morning? | the blue bus | the red bus, the green bus, the night bus
How often does the red bus leave? | every twenty minutes | every hour, every five minutes, twice a day
# Lan baked a cake for her grandfather's birthday. She used lemons from his garden and decorated it with mint.
Whose birthday was it? | her grandfather's | her mother's, her teacher's, her friend's
What did Lan decorate the cake with? | mint | chocolate, cherries, candles
# The museum has a new room about the sea. Visitors can touch a whale bone and listen to recordings of dolphins.
What can visitors touch? | a whale bone | a dolphin, a shark tooth, a boat
What is the new room about? | the sea | the moon, old cars, music
# Grandpa repairs old radios in his garage. On Fridays he sells the fixed ones at the market near the bridge.
Where does Grandpa repair radios? | in his garage | in the kitchen, at school, in the park
When does he sell the radios? | on Fridays | on Mondays, every morning, in winter
# The school trip went to a farm with forty cows. The children fed the calves and tasted fresh cheese.
How many cows were on the farm? | forty | four, fourteen, four hundred
What did the children taste? | fresh cheese | apple juice, warm bread, honey
''';

const vietnamesePassages = '''
# Mai dắt chó đi dạo mỗi sáng trước giờ học. Hôm nay trời mưa nên cô mang theo ô và một chiếc khăn cho chú chó.
Mai mang theo gì vì trời mưa? | ô | xe đạp, bánh mì, quả bóng
Mai dắt chó đi dạo khi nào? | mỗi sáng | mỗi tối, cuối tuần, buổi trưa
# Thư viện làng mở cửa lúc mười giờ và đóng cửa lúc sáu giờ. Chủ nhật thư viện nghỉ, nhưng khu vườn đọc sách vẫn mở.
Nơi nào vẫn mở vào chủ nhật? | khu vườn đọc sách | thư viện, quán cà phê, bảo tàng
Thư viện đóng cửa lúc mấy giờ? | sáu giờ | mười giờ, mười hai giờ, chín giờ
# Tâm trồng đậu vào tháng tư. Đến tháng sáu cây đã cao hơn cậu, và tháng bảy cậu hái mẻ đậu đầu tiên.
Tâm hái mẻ đậu đầu tiên vào tháng nào? | tháng bảy | tháng tư, tháng sáu, tháng năm
Tâm đã trồng gì? | đậu | cà chua, cà rốt, táo
# Xe buýt đỏ rời bến hai mươi phút một chuyến. Xe buýt xanh chỉ chạy vào buổi sáng.
Xe nào chỉ chạy vào buổi sáng? | xe buýt xanh | xe buýt đỏ, xe buýt vàng, xe buýt đêm
Bao lâu xe buýt đỏ rời bến một chuyến? | hai mươi phút | một giờ, năm phút, hai lần mỗi ngày
# Lan nướng bánh mừng sinh nhật ông. Cô dùng chanh hái trong vườn của ông và trang trí bánh bằng lá bạc hà.
Đó là sinh nhật của ai? | ông của Lan | mẹ của Lan, cô giáo, bạn của Lan
Lan trang trí bánh bằng gì? | lá bạc hà | sô-cô-la, quả anh đào, nến
# Bảo tàng có một phòng mới về biển. Khách tham quan có thể chạm vào xương cá voi và nghe tiếng cá heo được ghi âm.
Khách có thể chạm vào gì? | xương cá voi | cá heo, răng cá mập, con thuyền
Phòng mới nói về điều gì? | biển | mặt trăng, xe cổ, âm nhạc
# Ông nội sửa đài cũ trong nhà kho. Mỗi thứ sáu ông mang những chiếc đã sửa ra chợ gần cầu để bán.
Ông nội sửa đài ở đâu? | trong nhà kho | trong bếp, ở trường, ngoài công viên
Ông bán đài vào khi nào? | mỗi thứ sáu | mỗi thứ hai, mỗi sáng, mùa đông
# Chuyến dã ngoại của trường đến một trang trại có bốn mươi con bò. Các em cho bê con ăn và nếm phô mai tươi.
Trang trại có bao nhiêu con bò? | bốn mươi | bốn, mười bốn, bốn trăm
Các em đã nếm món gì? | phô mai tươi | nước táo, bánh mì nóng, mật ong
''';
