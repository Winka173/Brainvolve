# Account and privacy texts for the release with the cloud account

True for a build made with `brainvolve.cloud.json` (see `docs/CLOUD_BACKEND.md`).
Publish together with that build, not before. Owner approval needed; the 30 days for
deletion requests by email are approved (2026-12-22).

What the app does: signing in is optional (Settings > Cloud account). Signed in,
it uploads a backup when the app leaves the screen, at most every ten minutes,
or on "Back up now", and sends finished scores (game, level, share of the
maximum, time). Kids-mode sessions send no scores; they are part of the backup.
After a game it shows "Better than about X% of players" once at least 20 other
players have a score. There is no leaderboard, no names of other players and no
public profile.

## Website (winka-studio, `src/content/brainvolve.ts`)

### Question "Do I need an account or internet?"
EN: No. Every game works offline without an account, and your progress is saved
on your device. On Android, iPhone and iPad you can sign in with Google, or with
Apple on iPhone and iPad, to back up your progress, restore it on another device
and see how your scores compare with other players. Downloads, updates, store
purchases, signing in and cloud backup need internet.

VI: Không. Mọi trò đều chơi offline được khi không có tài khoản, và tiến độ được
lưu trên máy của bạn. Trên Android, iPhone và iPad, bạn có thể đăng nhập bằng
Google, hoặc bằng Apple trên iPhone và iPad, để sao lưu tiến độ, khôi phục trên
máy khác và xem điểm của mình so với người chơi khác. Tải app, cập nhật, mua
hàng, đăng nhập và sao lưu lên cloud cần có mạng.

### Privacy page
Replace "Data kept locally":

EN: Brainvolve stores settings, language, accessibility choices, play results,
saved rounds, favorites, training plans, streaks and progression on your device.
You can use all of it without an account.

VI: Brainvolve lưu cài đặt, ngôn ngữ, lựa chọn hỗ trợ tiếp cận, kết quả chơi,
vòng đang lưu, mục yêu thích, kế hoạch luyện tập, chuỗi ngày và tiến độ trên máy
của bạn. Bạn dùng được tất cả mà không cần tài khoản.

Add "Optional cloud account":

EN: On Android, iPhone and iPad you can sign in with Google or, on iPhone and
iPad, with Apple. We then receive your email address (Apple can give us a relay
address instead) and an account identifier; Google also sends your name and the
address of your profile picture. While you are signed in, the
app stores a backup of your progress and the scores of your finished games: the
game, the level, the share of the maximum score and the time. Scores of games
played in kids mode are not sent separately, but those games are part of your
backup. We use the scores only to tell players roughly what share of other
players they beat; nobody sees your name, your email address or your individual
scores. We do not sell this data and do not use it for advertising.

The data is stored by Supabase in Singapore, which processes it for Winka
Studio. It is encrypted on the way to the server. It is kept until you delete
your account. Signing out stops uploads and keeps the backup.

VI: Trên Android, iPhone và iPad, bạn có thể đăng nhập bằng Google hoặc, trên
iPhone và iPad, bằng Apple. Khi đó chúng tôi nhận địa chỉ email của bạn (Apple có
thể đưa địa chỉ chuyển tiếp thay thế) và mã định danh tài khoản; Google còn
gửi tên và địa chỉ ảnh đại diện. Trong lúc bạn đăng nhập, app
lưu một bản sao lưu tiến độ và điểm của các trò đã chơi xong: trò nào, cấp nào,
tỉ lệ so với điểm tối đa và thời điểm chơi. Điểm của các lượt chơi trong chế độ
trẻ em không được gửi riêng, nhưng các lượt đó nằm trong bản sao lưu. Chúng tôi
chỉ dùng điểm để cho người chơi biết mình hơn khoảng bao nhiêu phần trăm người
chơi khác; không ai thấy tên, email hay từng điểm số của bạn. Chúng tôi không bán
dữ liệu này và không dùng cho quảng cáo.

Dữ liệu được Supabase lưu tại Singapore và xử lý thay cho Winka Studio. Dữ liệu
được mã hóa trên đường truyền tới máy chủ, và được giữ cho đến khi bạn xóa tài
khoản. Đăng xuất sẽ dừng tải lên và vẫn giữ bản sao lưu.

In "Sharing and external actions" replace the last sentence:

EN: Playing does not require an advertising account or a sign-in.

VI: Chơi game không cần tài khoản quảng cáo hay đăng nhập.

In "Retention and deletion" add:

EN: Uninstalling the app does not delete a cloud account; use Delete account in
the app or the data-deletion page.

VI: Gỡ app không xóa tài khoản cloud; hãy dùng Xóa tài khoản trong app hoặc xem
trang xóa dữ liệu.

In "Scope and contact" the page must no longer call itself a draft.

### Data-deletion page
Replace the last sentence of "Local progress" with "You can play without an
account." / "Bạn có thể chơi mà không cần tài khoản."

Add first, "Delete your cloud account":

EN: Open Brainvolve, then Settings > Cloud account > Delete account, and sign in
once more with Google or Apple to confirm. This removes the account, the cloud
backup and all submitted scores at once. If the app then says that one step is
left at Apple, open Settings on your iPhone or iPad, tap your name, then Sign in
with Apple, and delete Brainvolve there. Progress on your device stays. Without
the app, write to apps.winka.studio@gmail.com from the address of the account
with the subject "Delete Brainvolve account"; we delete it within 30 days.

VI: Mở Brainvolve, vào Cài đặt > Tài khoản cloud > Xóa tài khoản, rồi đăng nhập
lại một lần bằng Google hoặc Apple để xác nhận. Tài khoản, bản sao lưu trên cloud
và mọi điểm đã gửi bị xóa ngay. Nếu app báo còn một bước ở phía Apple, hãy mở Cài
đặt trên iPhone hoặc iPad, chạm vào tên của bạn, chọn Đăng nhập bằng Apple rồi
xóa Brainvolve ở đó. Tiến độ trên máy vẫn còn. Nếu không còn app, hãy
gửi email tới apps.winka.studio@gmail.com từ địa chỉ của tài khoản, tiêu đề
"Delete Brainvolve account"; chúng tôi xóa trong vòng 30 ngày.

## Google Play > Data safety
- Collects data: yes. Shares data: no (Supabase is a service provider).
- Encrypted in transit: yes. Deletion can be requested: yes,
  `https://winka.top/en/apps/brainvolve/data-deletion/`.
- All of it optional for the user, processed not only ephemerally:

| Type | Purpose |
|---|---|
| Personal info > Email address | Account management |
| Personal info > Name | Account management |
| Personal info > User IDs | App functionality, account management |
| App activity > Other actions (play history, scores) | App functionality |

- App access: everything can be used without signing in; no test account.
- Account creation: OAuth. Account deletion: in the app and at the address above.

## App Store > App Privacy
Linked to the user, purpose App Functionality, tracking No: Contact Info > Email
Address and Name; Identifiers > User ID; User Content > Gameplay Content.

## App Review notes (add to the notes for the build)
Sign-in is optional. All free games, daily training, statistics and file backup
work without an account.

Settings > Cloud account: Continue with Apple or Continue with Google. Any
account works. Apple uses the system sheet; Google's page opens inside the app
and returns by itself. Signed in,
the same screen has Back up now, Restore from cloud (asks first, merges and
keeps local sessions), Sign out and Delete account. Deleting asks for the Apple
or Google sign-in once more, then a final confirmation, and removes the account
and all server data at once. For an Apple account it also revokes the Sign in
with Apple token (true only when the function secrets are set, see
`docs/CLOUD_BACKEND.md`; leave this sentence out otherwise).

After a finished game a signed-in player may see "Better than about X% of
players". It appears only when at least 20 other players have a score for that
game, so a new game may not show it during review.
