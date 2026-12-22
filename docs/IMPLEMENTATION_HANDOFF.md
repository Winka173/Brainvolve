# Bàn giao triển khai Brainvolve

**Chụp trạng thái ngày 17/12/2026 (Asia/Saigon).** Repo là Brainvolve, tên hiển thị trong ứng dụng là Cognivia. Nhánh **main** được đẩy lên `git@github.com:Winka173/Brainvolve.git`. Nguồn yêu cầu là [đặc tả Cognivia](../COGNIVIA_MASTER_PROMPT.md), nhất là §09–11, §18–23. Quy ước cho agent nằm ở [AGENTS.md](../AGENTS.md). [Báo cáo audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json) · [Lệnh tái hiện QA](NEXT_ACTIONS.md)

## Trạng thái đã đối chiếu

| Phạm vi | Trạng thái |
| --- | --- |
| Catalog trong manifest | **185 cơ chế chơi** (155 theo đặc tả + 30 trò mở rộng ghi trong `docs/CATALOG_EXPANSION.md`): **25 trò miễn phí** (Word Grid và Nonogram thay Anagram và Odd One Out) và **160 trò premium**. Còn **0 cơ chế chưa có trong mã**. |
| Bộ kiểm thử | **1076 test pass** trong full suite ngày 17/12/2026 (sau đợt đa ngôn ngữ round 7); `flutter analyze` không còn lỗi. |
| Phát hành | **No-go, 0 trò đạt nghiệm thu production.** Cơ chế chơi, trạng thái quyền truy cập và nghiệm thu production là ba số riêng trong manifest. |
| Phần đã có đủ cơ chế theo họ | Memory 20/20, Logic 20/20, Attention 15/15, Mathematics 20/20, Spatial 15/15, Processing Speed 10/10, Pattern 15/15, Problem Solving 15/15, Multitasking 10/10. Language 15/15. |

Agent nhận việc chạy `git status --short --branch` và `git log -1 --oneline` trước khi sửa. LAN15 Context Clues đã được chốt: manifest `implemented_locked`, bằng chứng PNG trong `docs/audit-evidence/`, mục trong registry, audit, QA report, checklist và whitelist backup Android. [Audit LAN15](PRODUCTION_AUDIT.md#context-clues-verification)

Round 6 (16/12/2026, nội dung): từ điển EN ~2.100 / VI ~800 từ (`lexicon_en.dart`, `lexicon_vi.dart`), Bốn nhóm 101/100 đề, Câu gọn 50 câu, +~20 mục mỗi ngôn ngữ cho LAN06-07 và LAN10-15, +8 đoạn văn cho LAN08-09, tiếng trống cho Gõ trống, Chiếu hết hai nước (mức Advanced của LOG29), câu đố của tuần (trò miễn phí), đoạn mô tả kỹ năng, thành tựu thử 10/50/100/185 trò, Dot 14 câu + lời chào ngày lễ, trang web tĩnh và bộ ảnh store cho 185 trò. Toàn bộ nội dung chữ mới chờ người bản ngữ duyệt (AUD-020). Các khóa chuỗi mới chưa có bản dịch de/es/fr/pt/pt_BR (đang hiện tiếng Anh).

Round 7 (17/12/2026, đa ngôn ngữ):
- **Giao diện 24 ngôn ngữ:** en, vi, de, es, fr, it, nl, pl, pt, pt_BR, ru, uk, tr, id, ms, fil, th, ja, ko, zh, zh_Hant, ar, ur, hi, bn (3.827–3.870/3.870 chuỗi; chuỗi lệch placeholder/ICU rơi về tiếng Anh). Máy dùng ngôn ngữ chưa dịch thì vào tiếng Anh (`resolveAppLocale`). Schema 17 cho phép lưu mọi `AppLanguage`.
- **Nội dung 23 ngôn ngữ** cho 26 trò chữ và Detective Logic: `content/<code>/*.txt` → `tools/content/build_dart.py` → `lib/content/generated/`, đọc qua `lib/content/content_index.dart`. Phần lớn có 370 đề Bốn nhóm, ~110 câu mỗi trò chọn đáp án, 32 đoạn văn, truyện, danh sách từ 3.000 từ thông dụng + từ điển kiểm tra (FrequencyWords/JMdict, CC BY-SA 4.0). EN/VI Bốn nhóm 365 đề. Còn thiếu ít: Đọc nhanh hi 24/30, ru 20/30; Bốn nhóm th 341, ur 360.
- **Công cụ:** `tools/content/` (make_jobs, run_jobs.sh chạy Codex, collect.py kiểm tra định dạng/trùng, trim_jobs, bump_versions, review.py), `tools/l10n/ui_jobs.py` (chia việc dịch, kiểm tra placeholder/ICU khi ghép).
- **Phông:** Noto Sans Thai/Arabic/Devanagari/Bengali và bản cắt JP/KR/TC (`tools/asset_pipeline/subset_cjk.py`; chạy lại khi thêm chữ CJK). Bản web không còn request ra ngoài (đã kiểm ja, ko, zh-TW, ar, th, hi).
- Toàn bộ nội dung và bản dịch mới là bản nháp (Codex hoặc soạn tay), **chờ người bản ngữ duyệt (AUD-020)**. APK release ~146 MB.

## Catalog tiếp theo · 0 cơ chế cần triển khai

**Open.** Tiếp tục **chấp nhận sản phẩm**: đủ 155 trò và đủ 16 chế độ chơi đã chạy (ma trận tương thích ở MODE_MATRIX.md). Cần người bản ngữ duyệt nội dung Language (AUD-020), chế độ cho trò premium khi có mua hàng, QA trên thiết bị thật, sao lưu nhiều tệp (AUD-004) và quyền truy cập có chữ ký. PAT04 đã có gõ lại nhịp có dung sai và phát âm thanh; chưa kiểm thời gian gõ thật trên thiết bị. Mười trò mẫu đã dùng chung thông báo lưu trữ và màn tạm dừng (AUD-037); phần thiết lập và màn kết quả vẫn riêng từng trò. Giao diện mới (tháng 12/2026): theme chàm, font Be Vietnam Pro, màu theo kỹ năng, 165 ảnh Flat Candy do Codex tạo (chờ duyệt bản quyền), trang chủ Hôm nay, thư viện dạng lưới, thanh chơi theo màu kỹ năng. Premium đã có trong code: mua, khôi phục, cache 7 ngày offline, mở 130 trò; chủ sản phẩm cần tạo 2 gói `brainvolve_premium_monthly` và `brainvolve_premium_yearly` trên Play Console và App Store Connect rồi thử sandbox. Với các trò sau, lấy cơ chế và yêu cầu xác minh từng dòng từ §10. Danh sách dưới đây khớp hiệu giữa 155 ID trong đặc tả và 155 ID trong manifest. (path read) [Danh mục bắt buộc](../COGNIVIA_MASTER_PROMPT.md#10-complete-game-catalog--155-required-games)

| Họ | Số còn lại | Trò |
| --- | ---: | --- |
| Spatial | 0 | — |
| Processing Speed | 0 | — |
| Language | 0 | — |
| Problem Solving | 0 | — |
| Pattern | 0 | — |
| Multitasking | 0 | — |

Khi triển khai từng trò, dùng luật Dart thuần và có phiên bản cho seed và điểm. Giữ tương thích checkpoint cũ, diễn giải đúng kết quả từ thao tác người chơi, dùng bộ giải độc lập và kiểm tra dữ liệu sinh theo ngưỡng §11. Xác minh trên màn hình thực, gồm Practice, restore giữa lượt, Review và Result, bàn phím hoặc chạm phù hợp cơ chế, EN/VI, cỡ chữ 200% và chế độ giảm chuyển động khi có animation. Chỉ cập nhật manifest và số lượng sau khi có bằng chứng. [Game framework](GAME_FRAMEWORK.md) · [Quy tắc tính điểm](SCORING_MODEL.md) · [Ma trận accessibility](ACCESSIBILITY_MATRIX.md)

## Công việc ngoài catalog theo mức ưu tiên

1. **Open. P0 · AUD-004.** Đây là `nextTask` của audit, độc lập với `nextCatalogTask`. Triển khai bộ file backup tiến trình có giới hạn từng phần, kiểm tra đủ phần và tính nhất quán trước khi restore toàn bộ trong một giao dịch. Dùng fixture 10.001 phiên và phủ cả assessment, phiên đang chơi, Mind Garden và progression. CSV/JSON History nhiều phần đã có bằng chứng riêng dưới AUD-044. (target state checked) [AUD-004](PRODUCTION_AUDIT.md#aud-004) · [Lưu trữ](STORAGE_AND_MIGRATIONS.md)
2. **Open. P0 · AUD-002/003.** Hoàn tất catalog và ma trận chế độ tương thích theo `09. Lấp các luồng Daily/Quick/Deep Training, Skill Focus, Free Play, Endless, Zen, Time Attack, Daily/Weekly Challenge, Brain Marathon, Personal Best, Assessment, Campaign, Practice và Local Duel theo phạm vi đặc tả. Hoàn thành nghiệm thu `23 cho 10 reference games. Thêm ngân hàng fallback, CLI replay/batch và kiểm tra khả năng giải, độ khó và điểm cho các generator còn thiếu. (path read) [Nghiệm thu reference](REFERENCE_ACCEPTANCE.md) · [Content pipeline](CONTENT_PIPELINE.md)
3. **Open. P0 · AUD-005.** Hoàn thiện subscription, xác minh quyền premium và các trạng thái giá, pending, mua, khôi phục, hoàn tiền, grace, hết hạn. Cần cấu hình sản phẩm thật, môi trường sandbox và gói ký phù hợp cho Google Play và StoreKit. Hiện Android có bằng chứng probe kết nối riêng. (path read) [Subscription policy](SUBSCRIPTION_POLICY.md)
4. **Open. P0 · AUD-006.** Hoàn thiện CI, gói ký, trình cài đặt Windows, ma trận browser/WebView và QA release. Cần macOS/Xcode, thông tin ký do chủ dự án cung cấp và thiết bị iOS/Android vật lý. Xác minh quyền thông báo, lựa chọn tệp, StoreKit, TalkBack/VoiceOver, bàn phím, offline, audio và thời gian phản hồi. Đo p95 frame, cold start, bộ nhớ, pin, nhiệt, kích cỡ tải/cài đặt và giữ bằng chứng theo từng nền tảng. (path read) [Checklist phát hành](RELEASE_CHECKLIST.md)
5. **Open. P1/P2.** Hoàn thiện adaptation và hiệu chỉnh độ khó, onboarding, Train/Insights, mastery, campaign và nội dung Mind Garden. Mở rộng các bộ từ và tổ chức review độc lập EN/VI. Mở rộng phản hồi âm thanh và chuyển động, kiểm tra bản quyền và provenance của asset mới. Xác minh màn hình iOS, giao diện tương phản cao, 200% text và các luồng có dữ liệu cũ trên thiết bị mục tiêu. (path read) [Audit và ưu tiên](PRODUCTION_AUDIT.md) · [Adaptive difficulty](ADAPTIVE_DIFFICULTY.md) · [Mind Garden](GARDEN_ECONOMY.md) · [Manifest asset](../assets/manifest.json)
