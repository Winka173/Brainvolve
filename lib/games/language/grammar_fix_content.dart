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
''';
