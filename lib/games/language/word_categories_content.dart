// Authored items for Word Categories. Each line is
// "category | the one member | three words clearly outside it".
// Ambiguous words are avoided. Both lists still need independent
// native-speaker review before production.

const englishCategories = '''
a fruit | apple | carrot, chair, river
an animal | rabbit | pencil, cloud, bread
a colour | purple | table, winter, shoe
a vehicle | bicycle | lemon, mountain, song
a piece of clothing | jacket | spoon, forest, number
a musical instrument | violin | hammer, island, cheese
a body part | elbow | window, planet, sugar
a kind of weather | thunder | cupboard, tiger, letter
a drink | juice | brick, mirror, candle
a room in a house | kitchen | onion, ocean, sparrow
a tool | wrench | daisy, cousin, breakfast
a shape | triangle | butter, village, dolphin
a vegetable | cabbage | piano, ladder, cloud
a planet | Mars | river, carrot, pencil
a bird | sparrow | salmon, tulip, bucket
a flower | tulip | hammer, eagle, kettle
a piece of furniture | wardrobe | lemon, thunder, violin
a sport | tennis | spoon, garden, honey
a job | baker | carpet, orange, storm
a fish | salmon | parrot, lamp, ribbon
a room | kitchen | parrot, hammer, apple
a month | October | candle, salmon, ruler
an insect | beetle | onion, saucer, mountain
a weather word | drizzle | spoon, castle, carrot
a metal | copper | penguin, lettuce, blanket
a season | autumn | basket, giraffe, pencil
a kitchen item | saucepan | donkey, comet, sweater
a feeling | joy | brick, kettle, apple
a kind of tool | hammer | peach, owl, cloud
a kind of drink | lemonade | pebble, jacket, beetle
a kind of job | dentist | cherry, pillow, river
a kind of flower | daisy | wrench, lizard, brick
''';

const vietnameseCategories = '''
một loại quả | quả táo | củ cà rốt, cái ghế, dòng sông
một con vật | con thỏ | cây bút chì, đám mây, ổ bánh mì
một màu sắc | màu tím | cái bàn, mùa đông, đôi giày
một phương tiện đi lại | xe đạp | quả chanh, ngọn núi, bài hát
một loại quần áo | áo khoác | cái thìa, khu rừng, con số
một nhạc cụ | đàn vi-ô-lông | cái búa, hòn đảo, miếng phô mai
một bộ phận cơ thể | khuỷu tay | cửa sổ, hành tinh, đường cát
một hiện tượng thời tiết | sấm sét | cái tủ, con hổ, lá thư
một loại đồ uống | nước ép | viên gạch, cái gương, cây nến
một căn phòng trong nhà | nhà bếp | củ hành, đại dương, chim sẻ
một dụng cụ | cờ lê | hoa cúc, người anh họ, bữa sáng
một hình học | hình tam giác | bơ, ngôi làng, cá heo
một loại rau | bắp cải | đàn piano, cái thang, đám mây
một hành tinh | sao Hỏa | dòng sông, củ cà rốt, cây bút chì
một loài chim | chim sẻ | cá hồi, hoa tulip, cái xô
một loài hoa | hoa sen | cái búa, đại bàng, ấm đun nước
một món đồ nội thất | tủ quần áo | quả chanh, sấm sét, đàn vi-ô-lông
một môn thể thao | quần vợt | cái thìa, khu vườn, mật ong
một nghề | thợ làm bánh | tấm thảm, quả cam, cơn bão
một loài cá | cá hồi | con vẹt, cái đèn, dải ruy băng
một đồ uống | nước chanh | hòn sỏi, áo khoác, con bọ
một hình | hình tam giác | bơ, chó con, cơn mưa
một căn phòng | nhà bếp | con vẹt, cái búa, quả táo
một tháng | tháng mười | cây nến, cá hồi, thước kẻ
một loài côn trùng | bọ cánh cứng | củ hành, cái đĩa, ngọn núi
một đồ nội thất | tủ quần áo | dưa hấu, chim sẻ, sấm sét
một kim loại | đồng | chim cánh cụt, rau diếp, cái chăn
một mùa | mùa thu | cái giỏ, hươu cao cổ, bút chì
một đồ dùng nhà bếp | cái nồi | con lừa, sao chổi, áo len
một cảm xúc | niềm vui | viên gạch, ấm nước, quả táo
thuộc nhóm dụng cụ | cái búa | quả đào, con cú, đám mây
thuộc nhóm nghề | nha sĩ | quả anh đào, cái gối, dòng sông
thuộc nhóm loài hoa | hoa cúc | cờ lê, thằn lằn, viên gạch
thuộc nhóm hiện tượng thời tiết | mưa phùn | cái thìa, lâu đài, cà rốt
thuộc nhóm loài cá | cá thu | hoa tulip, cái thang, cái đệm
''';
