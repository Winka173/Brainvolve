// Authored analogies for Verbal Analogy. Each line is
// "A : B :: C : ? | the one answer | three distractors". The relation
// between A and B applies to exactly one choice. Both lists still need
// independent native-speaker review before production.

const englishAnalogies = '''
hot : cold :: up : ? | down | over, high, sky
bird : nest :: bee : ? | hive | flower, honey, wing
hand : glove :: foot : ? | sock | toe, leg, floor
puppy : dog :: kitten : ? | cat | milk, mouse, toy
pen : write :: knife : ? | cut | fork, sharp, kitchen
day : night :: summer : ? | winter | sun, holiday, beach
teacher : school :: doctor : ? | hospital | medicine, nurse, patient
eye : see :: ear : ? | hear | head, sound, ring
fish : water :: bird : ? | air | feather, worm, tree
book : read :: song : ? | sing | radio, note, loud
small : tiny :: big : ? | huge | short, light, round
cow : milk :: hen : ? | egg | farm, corn, feather
glove : hand :: hat : ? | head | foot, scarf, coat
pilot : plane :: captain : ? | ship | road, crew, wing
ice : cold :: fire : ? | hot | wet, blue, slow
seed : tree :: egg : ? | bird | shell, nest, yolk
page : book :: brick : ? | wall | clay, house plan, cement
brush : paint :: pen : ? | ink | paper, desk, letter
doctor : patient :: teacher : ? | student | school, lesson, chalk
spoon : soup :: fork : ? | salad | knife, plate, napkin
fish : swim :: bird : ? | fly | nest, worm, tree
big : small :: tall : ? | short | wide, high, giant
bread : baker :: house : ? | builder | brick, roof, family
winter : cold :: summer : ? | hot | beach, rain, june
cup : drink :: plate : ? | eat | knife, wash, round
foot : shoe :: head : ? | hat | hair, neck, face
dog : bark :: cat : ? | meow | milk, fur, tail
morning : breakfast :: evening : ? | dinner | moon, sleep, lunch
car : road :: boat : ? | water | sail, fish, port
paint : brush :: write : ? | pen | paper, letter, word
happy : sad :: early : ? | late | soon, first, morning
glove : hand :: sock : ? | foot | shoe, wool, knee
bee : honey :: cow : ? | milk | grass, farm, bell
key : lock :: ticket : ? | train | money, seat, paper
rain : umbrella :: sun : ? | sunglasses | cloud, beach, hot
''';

const vietnameseAnalogies = '''
nóng : lạnh :: lên : ? | xuống | trên, cao, bầu trời
chim : tổ :: ong : ? | tổ ong | bông hoa, mật ong, cánh
tay : găng tay :: chân : ? | tất | ngón chân, đùi, sàn nhà
cún con : chó :: mèo con : ? | mèo | sữa, chuột, đồ chơi
bút : viết :: dao : ? | cắt | nĩa, sắc, nhà bếp
ngày : đêm :: mùa hè : ? | mùa đông | mặt trời, kỳ nghỉ, bãi biển
giáo viên : trường học :: bác sĩ : ? | bệnh viện | thuốc, y tá, bệnh nhân
mắt : nhìn :: tai : ? | nghe | đầu, âm thanh, chuông
cá : nước :: chim : ? | bầu trời | lông vũ, con sâu, cái cây
sách : đọc :: bài hát : ? | hát | đài, nốt nhạc, to
nhỏ : tí hon :: lớn : ? | khổng lồ | ngắn, nhẹ, tròn
bò : sữa :: gà mái : ? | trứng | trang trại, ngô, lông
găng tay : bàn tay :: mũ : ? | đầu | chân, khăn, áo
phi công : máy bay :: thuyền trưởng : ? | tàu thủy | con đường, thủy thủ, cánh
nước đá : lạnh :: lửa : ? | nóng | ướt, xanh, chậm
hạt giống : cây :: quả trứng : ? | con chim | vỏ, tổ, lòng đỏ
trang : sách :: viên gạch : ? | bức tường | đất sét, bản vẽ, xi măng
cọ vẽ : sơn :: bút : ? | mực | giấy, bàn, lá thư
bác sĩ : bệnh nhân :: giáo viên : ? | học sinh | trường, bài học, phấn
thìa : canh :: đũa : ? | cơm | dao, đĩa, khăn ăn
bò : sữa :: gà : ? | trứng | lông, trang trại, ngô
cá : bơi :: chim : ? | bay | tổ, sâu, cây
to : nhỏ :: cao : ? | thấp | rộng, xa, khổng lồ
bánh mì : thợ làm bánh :: ngôi nhà : ? | thợ xây | gạch, mái, gia đình
mùa đông : lạnh :: mùa hè : ? | nóng | biển, mưa, tháng sáu
cốc : uống :: đĩa : ? | ăn | dao, rửa, tròn
chân : giày :: đầu : ? | mũ | tóc, cổ, mặt
chó : sủa :: mèo : ? | kêu meo | sữa, lông, đuôi
buổi sáng : bữa sáng :: buổi tối : ? | bữa tối | trăng, ngủ, bữa trưa
ô tô : đường :: thuyền : ? | sông nước | buồm, cá, bến
vẽ : cọ :: viết : ? | bút | giấy, thư, chữ
hạt : cây :: trứng : ? | gà con | vỏ, tổ, lòng đỏ
vui : buồn :: sớm : ? | muộn | ngay, đầu tiên, buổi sáng
găng tay : bàn tay :: tất : ? | bàn chân | giày, len, đầu gối
ong : mật :: bò : ? | sữa | cỏ, trại, chuông
chìa khóa : ổ khóa :: vé : ? | tàu | tiền, ghế, giấy
mưa : ô :: nắng : ? | kính râm | mây, biển, nóng
''';
