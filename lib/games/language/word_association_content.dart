// Authored relation facts for Word Association. A line starting with "@"
// names a relation and how it reads; each following line is "word | answer"
// for that relation. Within a relation every word and answer appears once,
// and no word is related to another line's answer in the same way. Both
// lists still need independent native-speaker review before production.

const englishAssociations = '''
@young: is the young of
puppy | dog
kitten | cat
calf | cow
foal | horse
chick | hen
lamb | sheep
duckling | duck
piglet | pig
tadpole | frog
@home: lives in a
bee | hive
spider | web
horse | stable
dog | kennel
rabbit | burrow
bird | nest
@use: is used to
scissors | cut
pen | write
broom | sweep
key | unlock
ladder | climb
needle | sew
oven | bake
@source: is made from
bread | flour
cheese | milk
paper | wood
glass | sand
candle | wax
sweater | wool
tofu | soybeans
wine | grapes
@work: works in a
doctor | hospital
teacher | school
chef | kitchen
farmer | field
librarian | library
judge | courtroom
pilot | cockpit
''';

const vietnameseAssociations = '''
@young: là con non của
cún con | chó
mèo con | mèo
bê | bò
ngựa con | ngựa
gà con | gà mái
cừu non | cừu
vịt con | vịt
lợn con | lợn
nòng nọc | ếch
@home: sống trong
ong | tổ ong
nhện | mạng nhện
ngựa | chuồng ngựa
thỏ | hang
chim | tổ chim
cá | ao
@use: dùng để
kéo | cắt
bút | viết
chổi | quét
chìa khóa | mở khóa
thang | leo
kim | khâu
lò nướng | nướng bánh
@source: được làm từ
bánh mì | bột mì
phô mai | sữa
giấy | gỗ
thủy tinh | cát
nến | sáp
áo len | len
đậu phụ | đậu nành
rượu vang | nho
@work: làm việc ở
bác sĩ | bệnh viện
giáo viên | trường học
đầu bếp | nhà bếp
nông dân | cánh đồng
thủ thư | thư viện
thẩm phán | tòa án
phi công | buồng lái
''';
