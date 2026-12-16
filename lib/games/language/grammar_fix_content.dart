// Authored items for Grammar Fix. Each line is
// "sentence with one error | corrected sentence | three wrong fixes".
// Wrong fixes stay ungrammatical or change the meaning. Both lists still
// need independent native-speaker review before production.

const englishGrammar = '''
She go to school every day. | She goes to school every day. | She going to school every day., She gone to school every day., She goed to school every day.
They was late for the bus. | They were late for the bus. | They is late for the bus., They be late for the bus., They was being late for the bus.
I have two cat at home. | I have two cats at home. | I have two cates at home., I have two a cat at home., I has two cat at home.
He don't like coffee. | He doesn't like coffee. | He not like coffee., He doesn't likes coffee., He don't likes coffee.
We goed to the park yesterday. | We went to the park yesterday. | We go to the park yesterday., We gone to the park yesterday., We going to the park yesterday.
This is the more tall building in town. | This is the tallest building in town. | This is the most tall building in town., This is the tallerest building in town., This is the more taller building in town.
She can sings very well. | She can sing very well. | She cans sing very well., She can singing very well., She can to sing very well.
There is many books on the shelf. | There are many books on the shelf. | There is much books on the shelf., There be many books on the shelf., There are many book on the shelf.
I am agree with you. | I agree with you. | I am agreeing with you always., I agrees with you., I am agreed with you.
He arrived at Monday. | He arrived on Monday. | He arrived in Monday., He arrived at the Monday., He arrive on Monday.
My sister is more older than me. | My sister is older than me. | My sister is more old than me., My sister is oldest than me., My sister is elder than me than.
Did you saw the film? | Did you see the film? | Did you seen the film?, Do you saw the film?, Did you seeing the film?
She have a new bicycle. | She has a new bicycle. | She haves a new bicycle., She having a new bicycle., She is have a new bicycle.
We was happy with the result. | We were happy with the result. | We is happy with the result., We be happy with the result., We was being happy with the result.
He runned to the station. | He ran to the station. | He run to the station yesterday morning., He runs to the station yesterday., He running to the station.
There are a cat in the garden. | There is a cat in the garden. | There be a cat in the garden., There are cat in the garden., There a cat is in the garden.
I seen that film last week. | I saw that film last week. | I see that film last week., I seeing that film last week., I sawed that film last week.
They plays football on Sundays. | They play football on Sundays. | They playing football on Sundays., They is play football on Sundays., They played football on next Sunday.
This is more easy than I thought. | This is easier than I thought. | This is more easier than I thought., This is easiest than I thought., This is easy than I thought.
She didn't went to school. | She didn't go to school. | She didn't goes to school., She don't went to school., She not went to school.
My sister have a red bike. | My sister has a red bike. | My sister having a red bike., My sister haves a red bike., My sister were a red bike.
There is three apples on the table. | There are three apples on the table. | There be three apples on the table., There is three apple on the table., There am three apples on the table.
He can swims very fast. | He can swim very fast. | He can swimming very fast., He cans swim very fast., He can to swim very fast.
I am more taller than my brother. | I am taller than my brother. | I am most taller than my brother., I am tallest than my brother., I am more tall than my brother.
She didn't went to the party. | She didn't go to the party. | She didn't goes to the party., She don't went to the party., She didn't going to the party.
The childs are playing outside. | The children are playing outside. | The childrens are playing outside., The childs is playing outside., The child are playing outside.
We was happy to see you. | We were happy to see you. | We is happy to see you., We be happy to see you., We was being happy to see you.
Does she likes ice cream? | Does she like ice cream? | Do she likes ice cream?, Does she liking ice cream?, Is she likes ice cream?
I have saw that film twice. | I have seen that film twice. | I have see that film twice., I has seen that film twice., I have seeing that film twice.
He is good in football. | He is good at football. | He is good on football., He are good at football., He is well at football.
They are waiting since ten o'clock. | They have been waiting since ten o'clock. | They are been waiting since ten o'clock., They waiting since ten o'clock., They have waiting since ten o'clock.
I bought a new shoes yesterday. | I bought new shoes yesterday. | I bought a new shoe yesterdays., I buyed new shoes yesterday., I bought an new shoes yesterday.
She is the most kind person I know. | She is the kindest person I know. | She is the more kind person I know., She is the kinder person I know., She is the kindest persons I know.
We will stay home if it will rain. | We will stay home if it rains. | We will stay home if it raining., We will stay home if it rain., We stays home if it rains.
Me and Tom went to the shop. | Tom and I went to the shop. | Tom and me goes to the shop., I and Tom went to the shop., Tom and myself went to the shop.
The dog wagged it's tail. | The dog wagged its tail. | The dog wagged its' tail., The dog wagged it tail., The dog wag its tail.
There are less people here today. | There are fewer people here today. | There are lesser people here today., There is fewer people here today., There are few people here todays.
He runned all the way home. | He ran all the way home. | He run all the way home., He runs all the way home yesterday., He rans all the way home.
She has lived here for 2010. | She has lived here since 2010. | She has lived here from 2010., She lived here since 2010 years., She has live here since 2010.
''';

const vietnameseGrammar = '''
Tôi đã đang ăn cơm. | Tôi đang ăn cơm. | Tôi đã đang đang ăn cơm., Tôi đang đã ăn cơm., Tôi sẽ đã ăn cơm.
Cô ấy rất là đẹp lắm. | Cô ấy rất đẹp. | Cô ấy rất là lắm đẹp., Cô ấy lắm rất đẹp., Cô ấy đẹp rất lắm.
Những con mèo này rất dễ thương lắm. | Những con mèo này rất dễ thương. | Những con mèo này rất lắm dễ thương., Những con mèo này dễ thương rất lắm., Những con mèo này lắm rất dễ thương.
Tuy trời mưa nhưng mà chúng tôi vẫn đi. | Tuy trời mưa nhưng chúng tôi vẫn đi. | Tuy trời mưa vì chúng tôi vẫn đi., Tuy trời mưa nên chúng tôi vẫn đi., Tuy trời mưa và mà chúng tôi vẫn đi.
Vì trời lạnh cho nên vì thế tôi mặc áo ấm. | Vì trời lạnh nên tôi mặc áo ấm. | Vì trời lạnh nhưng tôi mặc áo ấm., Vì trời lạnh tuy tôi mặc áo ấm., Vì trời lạnh mà nhưng tôi mặc áo ấm.
Anh ấy sẽ đã đến vào ngày mai. | Anh ấy sẽ đến vào ngày mai. | Anh ấy đã đến vào ngày mai., Anh ấy đang đã đến vào ngày mai., Anh ấy sẽ đang đã đến vào ngày mai.
Tôi có một cái con chó. | Tôi có một con chó. | Tôi có một cái chó con con., Tôi có cái một con chó., Tôi có một chiếc con chó.
Các bạn học sinh đều đều chăm chỉ. | Các bạn học sinh đều chăm chỉ. | Các bạn học sinh chăm chỉ đều đều đều., Các đều bạn học sinh chăm chỉ., Các bạn đều học sinh đều chăm chỉ.
Quyển sách này của tôi là. | Quyển sách này là của tôi. | Quyển sách là này của tôi., Này quyển sách của là tôi., Quyển là sách này của tôi.
Em ấy học giỏi nhất hơn lớp. | Em ấy học giỏi nhất lớp. | Em ấy học hơn giỏi nhất lớp., Em ấy học giỏi hơn nhất lớp., Em ấy nhất học giỏi lớp.
Hôm qua tôi sẽ đi chợ. | Hôm qua tôi đã đi chợ. | Hôm qua tôi sẽ đang đi chợ., Hôm qua tôi đi sẽ chợ., Hôm qua sẽ tôi đi chợ.
Mẹ tôi nấu ăn rất ngon lắm lắm. | Mẹ tôi nấu ăn rất ngon. | Mẹ tôi nấu ăn lắm rất ngon., Mẹ tôi rất nấu ăn ngon lắm lắm., Mẹ tôi nấu lắm ăn rất ngon.
Tôi rất thích lắm món này. | Tôi rất thích món này. | Tôi lắm rất thích món này., Tôi thích rất lắm món này., Tôi rất lắm thích món này.
Ngày mai tôi đã đi học. | Ngày mai tôi sẽ đi học. | Ngày mai tôi đã đang đi học., Ngày mai đã tôi đi học., Ngày mai tôi đi đã học.
Cái bút này của bạn là. | Cái bút này là của bạn. | Cái là bút này của bạn., Này cái bút của là bạn., Cái bút là này của bạn.
Bởi vì trời mưa nhưng tôi ở nhà. | Bởi vì trời mưa nên tôi ở nhà. | Bởi vì trời mưa tuy tôi ở nhà., Bởi vì trời mưa và nhưng tôi ở nhà., Bởi vì trời mưa mặc dù tôi ở nhà.
Em gái tôi cao hơn nhất lớp. | Em gái tôi cao nhất lớp. | Em gái tôi hơn cao nhất lớp., Em gái tôi cao nhất hơn lớp., Em gái nhất tôi cao lớp.
Chúng tôi đang đã ăn tối. | Chúng tôi đang ăn tối. | Chúng tôi đã đang đang ăn tối., Chúng tôi đang sẽ ăn tối., Chúng tôi ăn đang tối.
Tôi có hai cái quyển sách. | Tôi có hai quyển sách. | Tôi có quyển hai cái sách., Tôi có hai sách quyển cái., Tôi hai có quyển sách.
Mặc dù mệt cho nên cô ấy vẫn làm việc. | Mặc dù mệt nhưng cô ấy vẫn làm việc. | Mặc dù mệt vì cô ấy vẫn làm việc., Mặc dù mệt nên cô ấy vẫn làm việc., Mặc dù mệt và cô ấy vẫn làm việc.
Em đã sẽ làm bài tập. | Em sẽ làm bài tập. | Em sẽ đã làm bài tập., Em đã sẽ sẽ làm bài tập., Em đang sẽ làm bài tập.
Quyển sách này rất hay quá. | Quyển sách này rất hay. | Quyển sách này quá rất hay., Quyển sách này hay rất quá., Quyển sách này rất quá hay.
Các những bạn học sinh đang chơi. | Các bạn học sinh đang chơi. | Những các bạn học sinh đang chơi., Các những học sinh bạn đang chơi., Bạn các học sinh đang chơi.
Tôi thì rất là thích ăn kem lắm. | Tôi rất thích ăn kem. | Tôi thích rất ăn kem lắm., Tôi lắm thích ăn kem., Tôi thích kem ăn rất lắm.
Mẹ tôi đang đã nấu cơm. | Mẹ tôi đang nấu cơm. | Mẹ tôi đã đang đang nấu cơm., Mẹ tôi nấu đang cơm., Mẹ tôi sẽ đang đã nấu cơm.
Ngày mai chúng tôi đã đi biển. | Ngày mai chúng tôi sẽ đi biển. | Ngày mai chúng tôi đã sẽ đi biển., Ngày mai đã chúng tôi đi biển., Ngày mai chúng tôi đang đã đi biển.
Cái bàn này được làm bởi gỗ. | Cái bàn này được làm bằng gỗ. | Cái bàn này được làm với gỗ., Cái bàn này làm được bằng gỗ., Cái bàn này bởi gỗ được làm.
Anh ấy cao hơn so với tôi hơn. | Anh ấy cao hơn tôi. | Anh ấy hơn cao tôi., Anh ấy cao hơn hơn tôi., Anh ấy cao so hơn tôi.
Tuy trời mưa nhưng mà nên chúng tôi vẫn đi. | Tuy trời mưa nhưng chúng tôi vẫn đi. | Tuy trời mưa nên chúng tôi vẫn đi., Vì trời mưa nhưng chúng tôi vẫn đi., Tuy trời mưa mà nên chúng tôi vẫn đi.
Vì trời lạnh nhưng em mặc áo ấm. | Vì trời lạnh nên em mặc áo ấm. | Vì trời lạnh mà nhưng em mặc áo ấm., Tuy trời lạnh nên em mặc áo ấm., Vì trời lạnh nhưng nên em mặc áo ấm.
Bạn ấy là một người rất tốt bụng lắm. | Bạn ấy là một người rất tốt bụng. | Bạn ấy là người một rất tốt bụng., Bạn ấy là một rất người tốt bụng., Bạn ấy lắm là người tốt bụng.
Chúng em cùng nhau cùng làm bài. | Chúng em cùng nhau làm bài. | Chúng em nhau cùng làm bài., Chúng em cùng cùng nhau nhau làm bài., Cùng chúng em nhau làm bài.
Con mèo đó nó rất lười biếng. | Con mèo đó rất lười biếng. | Con mèo nó đó rất lười biếng., Nó con mèo đó rất lười biếng., Con mèo đó rất nó lười biếng.
Em được bị điểm kém môn toán. | Em bị điểm kém môn toán. | Em được điểm kém bị môn toán., Em bị được điểm kém môn toán., Bị em điểm kém môn toán.
Cô giáo khen em vì em học bài chăm chỉ lắm rất. | Cô giáo khen em vì em học bài rất chăm chỉ. | Cô giáo khen em vì em học bài lắm rất chăm chỉ., Cô giáo khen em vì em rất học bài chăm chỉ lắm., Cô giáo khen em vì rất em học bài chăm chỉ.
Bố đi làm về muộn bởi vì do tắc đường. | Bố đi làm về muộn vì tắc đường. | Bố đi làm về muộn do bởi vì tắc đường., Bố đi làm về muộn vì do do tắc đường., Bố đi làm về do muộn vì tắc đường.
Trong lớp em có ba mươi học sinh các bạn. | Lớp em có ba mươi bạn học sinh. | Trong lớp em các có ba mươi học sinh., Lớp em có ba mươi các học sinh bạn., Lớp em các bạn có ba mươi học sinh.
Chiếc áo này đẹp nhất hơn chiếc kia. | Chiếc áo này đẹp hơn chiếc kia. | Chiếc áo này nhất đẹp hơn chiếc kia., Chiếc áo này hơn đẹp nhất chiếc kia., Chiếc áo này đẹp hơn nhất chiếc kia.
Em rất thích đọc sách và em cũng thích đọc sách. | Em rất thích đọc sách. | Em rất thích đọc sách và cũng em thích., Em rất thích và đọc sách cũng thích., Em rất thích đọc sách và em cũng đọc sách thích.
''';
