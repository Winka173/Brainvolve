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
# Linh planted tomatoes in April. By July the plants were taller than her little brother, and she picked a full basket every Saturday.
When did Linh plant the tomatoes? | in April | in July, in May, in winter
How often did she pick a basket? | every Saturday | every day, once a month, every Monday
# The school bus is yellow and carries forty children. It leaves the depot at seven and reaches the school at half past seven.
How many children does the bus carry? | forty | fourteen, fifty, thirty
When does the bus reach the school? | at half past seven | at seven, at eight, at nine
# Grandpa Minh keeps bees at the end of his garden. In autumn he collects the honey and gives a jar to each neighbour.
Where does Grandpa Minh keep bees? | at the end of his garden | on the roof, in the kitchen, by the river
What does he give each neighbour? | a jar of honey | a basket of eggs, a bunch of flowers, a loaf of bread
# The museum's new dinosaur skeleton is twelve metres long. It was found in a desert and took two years to put together.
How long is the skeleton? | twelve metres | two metres, twenty metres, seven metres
Where was the skeleton found? | in a desert | in a forest, under the sea, on a mountain
# Every Friday the family has pizza for dinner. Dad makes the dough, Mai adds the cheese and Tuan chooses the toppings.
Who makes the dough? | Dad | Mai, Tuan, Mum
When does the family have pizza? | every Friday | every Sunday, on birthdays, every Monday
# The ferry crosses the bay four times a day. The first trip is at eight in the morning and the last one is at six in the evening.
How many times a day does the ferry cross? | four times | twice, six times, once
When is the last trip? | at six in the evening | at eight in the morning, at noon, at midnight
# Hoa found a lost kitten in the rain. She dried it with a towel, gave it some milk and named it Pepper.
What did Hoa name the kitten? | Pepper | Salt, Snow, Pumpkin
What did she dry the kitten with? | a towel | a hairdryer, a blanket, her scarf
# The town's clock tower was built in 1902. Its bell rings every hour, and on New Year's Eve it rings twelve times at midnight.
When was the clock tower built? | in 1902 | in 1920, in 2002, in 1802
How often does the bell ring? | every hour | every minute, twice a day, once a week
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
# Linh trồng cà chua vào tháng tư. Đến tháng bảy, cây đã cao hơn em trai của Linh, và thứ bảy nào cô cũng hái được một rổ đầy.
Linh trồng cà chua vào lúc nào? | tháng tư | tháng bảy, tháng năm, mùa đông
Bao lâu Linh hái một rổ? | mỗi thứ bảy | mỗi ngày, mỗi tháng một lần, mỗi thứ hai
# Chiếc xe buýt trường màu vàng chở bốn mươi học sinh. Xe rời bến lúc bảy giờ và tới trường lúc bảy giờ rưỡi.
Xe buýt chở bao nhiêu học sinh? | bốn mươi | mười bốn, năm mươi, ba mươi
Xe tới trường lúc mấy giờ? | bảy giờ rưỡi | bảy giờ, tám giờ, chín giờ
# Ông Minh nuôi ong ở cuối vườn. Mùa thu, ông lấy mật và biếu mỗi nhà hàng xóm một hũ.
Ông Minh nuôi ong ở đâu? | cuối vườn | trên mái nhà, trong bếp, bên bờ sông
Ông biếu mỗi nhà hàng xóm thứ gì? | một hũ mật | một rổ trứng, một bó hoa, một ổ bánh mì
# Bộ xương khủng long mới của bảo tàng dài mười hai mét. Nó được tìm thấy ở sa mạc và mất hai năm mới lắp xong.
Bộ xương dài bao nhiêu? | mười hai mét | hai mét, hai mươi mét, bảy mét
Bộ xương được tìm thấy ở đâu? | sa mạc | rừng rậm, đáy biển, trên núi
# Tối thứ sáu nào cả nhà cũng ăn pizza. Bố nhào bột, Mai rắc phô mai còn Tuấn chọn nhân.
Ai nhào bột? | bố | Mai, Tuấn, mẹ
Cả nhà ăn pizza khi nào? | tối thứ sáu | chủ nhật, ngày sinh nhật, thứ hai
# Chuyến phà qua vịnh bốn lần mỗi ngày. Chuyến đầu lúc tám giờ sáng và chuyến cuối lúc sáu giờ chiều.
Phà qua vịnh mấy lần mỗi ngày? | bốn lần | hai lần, sáu lần, một lần
Chuyến cuối lúc mấy giờ? | sáu giờ chiều | tám giờ sáng, giữa trưa, nửa đêm
# Hoa nhặt được một chú mèo con bị lạc dưới mưa. Cô lau khô nó bằng khăn, cho nó uống sữa và đặt tên là Tiêu.
Hoa đặt tên mèo con là gì? | Tiêu | Muối, Tuyết, Bí Ngô
Hoa lau khô mèo con bằng gì? | khăn | máy sấy, chăn, khăn quàng
# Tháp đồng hồ của thị trấn được xây năm 1902. Chuông tháp đổ mỗi giờ, và đêm giao thừa thì đổ mười hai tiếng lúc nửa đêm.
Tháp đồng hồ được xây năm nào? | năm 1902 | năm 1920, năm 2002, năm 1802
Chuông đổ bao lâu một lần? | mỗi giờ | mỗi phút, hai lần một ngày, mỗi tuần một lần
''';
