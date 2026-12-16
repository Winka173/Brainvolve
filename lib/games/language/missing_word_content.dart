// Authored gap sentences for Missing Word. Each line is
// "sentence with ___ | answer | three distractors separated by commas".
// Distractors are chosen so that they clearly do not fit the context or the
// grammar. Both lists still need independent native-speaker review.

const englishGaps = '''
I put the milk back in the ___ to keep it cold. | fridge | oven, wardrobe, garden
She wore a warm ___ because it was snowing. | coat | sandal, spoon, ladder
We need a ___ to cut this paper. | pair of scissors | bucket, pillow, kettle
The baby is tired, so she is going to ___. | sleep | swim, drive, cook
He opened his ___ to protect himself from the rain. | umbrella | wallet, notebook, toaster
Please turn off the ___ when you leave the room. | lights | rain, carpet, homework
The plane landed safely at the ___. | airport | library, bakery, kitchen
I brush my ___ twice a day. | teeth | shoes, windows, books
The library lends ___ to its members. | books | bricks, cars, horses
Fish breathe through their ___. | gills | wheels, feathers, pockets
We bought fresh vegetables at the ___. | market | dentist, stadium, prison
The firefighters put out the ___ quickly. | fire | moon, music, ocean
She paid for the ticket with her ___. | card | fork, cloud, sock
It is dark, so please switch on the ___. | lamp | freezer, sink, broom
My phone battery is low, so I need to ___ it. | charge | paint, plant, wash
The children built a ___ out of snow. | snowman | volcano, bonfire, sandwich
He drinks a cup of ___ every morning. | coffee | sand, glue, soap
The students raised their ___ to ask questions. | hands | roofs, tickets, chairs
Bees make ___ from flowers. | honey | glass, cheese, bread
We use a ___ to see the stars more clearly. | telescope | microwave, hammer, broom
We brushed our ___ before going to bed. | teeth | shoes, windows, plates
The ___ barked at the postman. | dog | lamp, river, cloud
I need a ___ to open this locked door. | key | spoon, pillow, carrot
She drank a glass of cold ___ after running. | water | sand, paper, wool
Put the letter in an ___ before you post it. | envelope | oven, orange, elbow
He wrote the answer with a ___. | pencil | pillow, potato, puddle
The ___ was full of stars last night. | sky | soup, shoe, sofa
We bought fresh bread from the ___. | bakery | garage, library, dentist
Please wipe your feet on the ___. | mat | moon, map, milk
The farmer milks the ___ every morning. | cows | clouds, chairs, candles
I wear ___ to see the board clearly. | glasses | gloves, gates, grapes
The ice cream melted in the hot ___. | sun | snow, shade, freezer
She hung her coat on the ___ by the door. | hook | hole, hill, hat
Turn the ___ to hear the music louder. | volume up | lights out, oven off, page over
They planted seeds in the ___. | garden | bathtub, bookcase, bus
The ___ sings sweetly in the tree. | bird | brick, bottle, bucket
Wash your hands with soap and ___. | water | jam, flour, sand
He caught the ___ to get to work on time. | bus | ball, bell, bowl
The ___ told us to open our books. | teacher | tractor, toaster, tiger
We use an ___ to keep dry when it rains. | umbrella | onion, oven, owl
''';

const vietnameseGaps = '''
Tôi cất sữa vào ___ để giữ lạnh. | tủ lạnh | lò nướng, tủ quần áo, vườn
Cô ấy mặc ___ ấm vì trời có tuyết. | áo khoác | dép lê, cái thìa, cái thang
Chúng ta cần một cái ___ để cắt tờ giấy này. | kéo | xô, gối, ấm đun nước
Em bé mệt rồi nên sắp đi ___. | ngủ | bơi, lái xe, nấu ăn
Anh ấy mở ___ để che mưa. | ô | ví, vở, máy nướng bánh
Hãy tắt ___ khi ra khỏi phòng. | đèn | mưa, thảm, bài tập
Máy bay hạ cánh an toàn xuống ___. | sân bay | thư viện, tiệm bánh, nhà bếp
Tôi đánh ___ hai lần mỗi ngày. | răng | giày, cửa sổ, sách
Thư viện cho bạn đọc mượn ___. | sách | gạch, ô tô, ngựa
Cá thở bằng ___. | mang | bánh xe, lông vũ, túi áo
Chúng tôi mua rau tươi ở ___. | chợ | phòng khám nha khoa, sân vận động, nhà tù
Lính cứu hỏa nhanh chóng dập tắt ___. | đám cháy | mặt trăng, bản nhạc, đại dương
Cô ấy trả tiền vé bằng ___. | thẻ | cái nĩa, đám mây, chiếc tất
Trời tối rồi, hãy bật ___ lên. | đèn bàn | tủ đông, bồn rửa, cái chổi
Điện thoại sắp hết pin nên tôi cần ___. | sạc pin | sơn tường, trồng cây, giặt đồ
Bọn trẻ đắp một ___ bằng tuyết. | người tuyết | núi lửa, đống lửa, bánh mì kẹp
Mỗi sáng anh ấy uống một tách ___. | cà phê | cát, keo dán, xà phòng
Học sinh giơ ___ để đặt câu hỏi. | tay | mái nhà, vé xe, cái ghế
Ong làm ra ___ từ hoa. | mật | thủy tinh, phô mai, bánh mì
Chúng ta dùng ___ để nhìn các vì sao rõ hơn. | kính thiên văn | lò vi sóng, búa, chổi
Chúng tôi đánh ___ trước khi đi ngủ. | răng | giày, cửa sổ, đĩa
Con ___ sủa vang khi người đưa thư tới. | chó | đèn, sông, mây
Tôi cần ___ để mở cánh cửa bị khóa này. | chìa khóa | cái thìa, cái gối, củ cà rốt
Chạy xong, cô ấy uống một cốc ___ mát. | nước | cát, giấy, len
Hãy cho lá thư vào ___ trước khi gửi. | phong bì | lò nướng, quả cam, khuỷu tay
Cậu ấy viết câu trả lời bằng ___. | bút chì | gối, khoai tây, vũng nước
Đêm qua bầu trời đầy ___. | sao | canh, giày, ghế
Chúng tôi mua bánh mì nóng ở ___. | tiệm bánh | gara, thư viện, phòng khám răng
Bác nông dân vắt sữa ___ mỗi sáng. | bò | mây, ghế, nến
Tôi đeo ___ để nhìn rõ bảng. | kính | găng tay, cổng, nho
Kem tan chảy dưới ___ nóng. | nắng | tuyết, bóng râm, tủ đá
Cô ấy treo áo khoác lên ___ cạnh cửa. | móc | lỗ, đồi, mũ
Họ gieo hạt trong ___. | vườn | bồn tắm, tủ sách, xe buýt
Chú ___ hót líu lo trên cành cây. | chim | gạch, chai, xô
Rửa tay bằng xà phòng và ___. | nước | mứt, bột, cát
Anh ấy bắt ___ để đi làm cho kịp giờ. | xe buýt | quả bóng, cái chuông, cái bát
Cô ___ bảo chúng tôi mở sách ra. | giáo | máy cày, lò nướng, hổ
Trời mưa nên ta dùng ___ để khỏi ướt. | ô | hành, lò, cú
Mẹ nấu cơm bằng ___ điện. | nồi cơm | quạt, tủ lạnh, máy giặt
Bé tưới ___ cho cây mỗi chiều. | nước | dầu, sữa, cát
''';
