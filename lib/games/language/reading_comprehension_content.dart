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
''';
